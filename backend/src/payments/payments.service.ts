import {
  BadRequestException,
  ConflictException,
  Injectable,
  Logger,
  NotFoundException,
} from '@nestjs/common';
import * as crypto from 'node:crypto';

import { PrismaService } from '../database/prisma.service.js';
import { RedisService } from '../redis/redis.service.js';
import { OrderStatus, PaymentStatus } from '../generated/prisma/client.js';

import type { CreatePaymentDto } from './dto/create-payment.dto.js';
import {
  toPaymentResponse,
  type PaymentResponseDto,
} from './dto/payment-response.dto.js';
import type { RetryPaymentDto } from './dto/retry-payment.dto.js';
import {
  PaymentLifecycleService,
  type EventProcessingResult,
} from './payment-lifecycle.service.js';
import { PaymentRepository } from './payment.repository.js';
import {
  isActivePaymentStatus,
  isRetryablePaymentStatus,
} from './payment-transitions.js';
import type { PaymentCustomerInfo } from './providers/payment-provider.interface.js';
import { PaymentProviderRegistry } from './providers/payment-provider.registry.js';
import { XenditWebhookMapper } from './xendit-webhook.mapper.js';

const DEFAULT_ORDER_PAYMENT_TTL_MS = 24 * 60 * 60 * 1000;
const DEFAULT_SESSION_TTL_MS = 60 * 60 * 1000;

@Injectable()
export class PaymentsService {
  private readonly logger = new Logger(PaymentsService.name);

  constructor(
    private readonly prisma: PrismaService,
    private readonly redisService: RedisService,
    private readonly paymentRepo: PaymentRepository,
    private readonly lifecycleService: PaymentLifecycleService,
    private readonly providerRegistry: PaymentProviderRegistry,
    private readonly webhookMapper?: XenditWebhookMapper,
  ) {}

  async createPaymentForOrder(
    userId: string,
    orderId: string,
    dto: CreatePaymentDto,
  ): Promise<PaymentResponseDto> {
    return this.withOrderRedisLock(orderId, async () => {
      const now = new Date();
      await this.reconcileLazyExpirationsForOrder(orderId, userId, now);

      const adapter = this.providerRegistry.getAdapter();

      return this.prisma.$transaction(async (tx) => {
        await this.paymentRepo.lockOrderForUpdate(tx, orderId);

        const order = await this.paymentRepo.findOrderOwnedByUser(
          tx,
          orderId,
          userId,
        );

        if (!order) {
          throw new NotFoundException(`Order not found: ${orderId}`);
        }

        if (order.status === OrderStatus.PAID) {
          throw new ConflictException('Order has already been paid.');
        }

        if (order.status !== OrderStatus.PENDING_PAYMENT) {
          throw new BadRequestException(
            `Payments can only be created for PENDING_PAYMENT orders. Current status: ${order.status}`,
          );
        }

        if (dto.idempotencyKey) {
          const existingByKey = order.payments.find(
            (p) => p.idempotencyKey === dto.idempotencyKey,
          );
          if (existingByKey) {
            return toPaymentResponse({
              ...existingByKey,
              order: { orderNumber: order.orderNumber },
            });
          }
        }

        const alreadyPaid = order.payments.find(
          (p) => p.status === PaymentStatus.PAID,
        );
        if (alreadyPaid) {
          throw new ConflictException('Order already has a successful payment.');
        }

        const activePayment = order.payments.find(
          (p) =>
            isActivePaymentStatus(p.status) &&
            p.expiresAt.getTime() > now.getTime(),
        );
        if (activePayment) {
          return toPaymentResponse({
            ...activePayment,
            order: { orderNumber: order.orderNumber },
          });
        }

        const amount = Number(order.totalAmount);
        if (!Number.isFinite(amount) || amount <= 0) {
          throw new BadRequestException('Order total amount must be positive.');
        }

        const effectiveOrderExpiry =
          order.paymentExpiresAt ??
          new Date(order.createdAt.getTime() + DEFAULT_ORDER_PAYMENT_TTL_MS);

        if (!order.paymentExpiresAt) {
          await tx.order.update({
            where: { id: order.id },
            data: { paymentExpiresAt: effectiveOrderExpiry },
          });
        }

        const sessionExpiry = new Date(
          Math.min(
            now.getTime() + DEFAULT_SESSION_TTL_MS,
            effectiveOrderExpiry.getTime(),
          ),
        );

        const maxAttempt = order.payments.reduce(
          (max, p) => Math.max(max, p.attemptNumber),
          0,
        );
        const attemptNumber = maxAttempt + 1;
        const paymentId = crypto.randomUUID();
        const referenceId = this.generatePaymentReference(now);

        const session = await adapter.createSession({
          paymentId,
          orderId: order.id,
          orderNumber: order.orderNumber,
          referenceId,
          amount,
          currency: order.currency,
          attemptNumber,
          channelGroup: dto.channelGroup ?? 'ALL',
          expiresAt: sessionExpiry,
          idempotencyKey: dto.idempotencyKey,
          customer: this.extractCustomerInfo(order),
        });

        const created = await tx.payment.create({
          data: {
            id: paymentId,
            orderId: order.id,
            userId,
            provider: session.provider,
            referenceId,
            providerSessionId: session.providerSessionId,
            providerPaymentRef: session.providerPaymentRef,
            amount: order.totalAmount,
            currency: order.currency,
            status: session.status,
            attemptNumber,
            hostedUrl: session.hostedUrl,
            channelGroup: dto.channelGroup ?? 'ALL',
            paymentMethod: session.paymentMethod,
            idempotencyKey: dto.idempotencyKey ?? null,
            expiresAt: session.expiresAt,
          },
          include: {
            order: { select: { orderNumber: true } },
          },
        });

        return toPaymentResponse(created);
      });
    });
  }

  async listOrderPayments(
    userId: string,
    orderId: string,
  ): Promise<PaymentResponseDto[]> {
    const now = new Date();
    const order = await this.prisma.order.findFirst({
      where: { id: orderId, userId },
      select: { id: true },
    });

    if (!order) {
      throw new NotFoundException(`Order not found: ${orderId}`);
    }

    await this.reconcileLazyExpirationsForOrder(orderId, userId, now, false);

    const payments = await this.paymentRepo.findPaymentsForOrder(
      orderId,
      userId,
    );

    return payments.map(toPaymentResponse);
  }

  async getPaymentById(
    userId: string,
    paymentId: string,
  ): Promise<PaymentResponseDto> {
    const now = new Date();
    const existing = await this.paymentRepo.findPaymentByIdOwned(
      this.prisma,
      paymentId,
      userId,
    );

    if (!existing) {
      throw new NotFoundException(`Payment not found: ${paymentId}`);
    }

    await this.reconcileLazyExpirationsForOrder(
      existing.orderId,
      userId,
      now,
      false,
    );

    const refreshed = await this.paymentRepo.findPaymentByIdOwned(
      this.prisma,
      paymentId,
      userId,
    );

    if (!refreshed) {
      throw new NotFoundException(`Payment not found: ${paymentId}`);
    }

    return toPaymentResponse(refreshed);
  }

  async retryPayment(
    userId: string,
    paymentId: string,
    dto: RetryPaymentDto,
  ): Promise<PaymentResponseDto> {
    const ownedPayment = await this.paymentRepo.findPaymentByIdOwned(
      this.prisma,
      paymentId,
      userId,
    );

    if (!ownedPayment) {
      throw new NotFoundException(`Payment not found: ${paymentId}`);
    }

    return this.withOrderRedisLock(ownedPayment.orderId, async () => {
      const now = new Date();
      await this.reconcileLazyExpirationsForOrder(
        ownedPayment.orderId,
        userId,
        now,
      );

      const adapter = this.providerRegistry.getAdapter();

      return this.prisma.$transaction(async (tx) => {
        await this.paymentRepo.lockOrderForUpdate(tx, ownedPayment.orderId);

        const order = await this.paymentRepo.findOrderOwnedByUser(
          tx,
          ownedPayment.orderId,
          userId,
        );

        if (!order) {
          throw new NotFoundException(
            `Order not found: ${ownedPayment.orderId}`,
          );
        }

        if (order.status === OrderStatus.PAID) {
          throw new ConflictException('Order has already been paid.');
        }

        if (order.status !== OrderStatus.PENDING_PAYMENT) {
          throw new BadRequestException(
            `Cannot retry payment for order in status ${order.status}.`,
          );
        }

        const targetPayment = order.payments.find((p) => p.id === paymentId);
        if (!targetPayment) {
          throw new NotFoundException(`Payment not found: ${paymentId}`);
        }

        if (targetPayment.status === PaymentStatus.PAID) {
          throw new ConflictException('Payment is already PAID.');
        }

        if (dto.idempotencyKey) {
          const existingByKey = order.payments.find(
            (p) => p.idempotencyKey === dto.idempotencyKey,
          );
          if (existingByKey) {
            return toPaymentResponse({
              ...existingByKey,
              order: { orderNumber: order.orderNumber },
            });
          }
        }

        const activeSibling = order.payments.find(
          (p) =>
            isActivePaymentStatus(p.status) &&
            p.expiresAt.getTime() > now.getTime(),
        );
        if (activeSibling) {
          throw new ConflictException(
            `An active payment attempt (${activeSibling.referenceId}) already exists for this order.`,
          );
        }

        if (!isRetryablePaymentStatus(targetPayment.status)) {
          throw new BadRequestException(
            `Payment in status ${targetPayment.status} is not eligible for retry.`,
          );
        }

        const maxAttempt = order.payments.reduce(
          (max, p) => Math.max(max, p.attemptNumber),
          0,
        );
        const attemptNumber = maxAttempt + 1;
        const newPaymentId = crypto.randomUUID();
        const referenceId = this.generatePaymentReference(now);
        const effectiveOrderExpiry =
          order.paymentExpiresAt ??
          new Date(order.createdAt.getTime() + DEFAULT_ORDER_PAYMENT_TTL_MS);

        const sessionExpiry = new Date(
          Math.min(
            now.getTime() + DEFAULT_SESSION_TTL_MS,
            effectiveOrderExpiry.getTime(),
          ),
        );

        const session = await adapter.createSession({
          paymentId: newPaymentId,
          orderId: order.id,
          orderNumber: order.orderNumber,
          referenceId,
          amount: Number(order.totalAmount),
          currency: order.currency,
          attemptNumber,
          channelGroup:
            dto.channelGroup ??
            (targetPayment.channelGroup as CreatePaymentDto['channelGroup']) ??
            'ALL',
          expiresAt: sessionExpiry,
          idempotencyKey: dto.idempotencyKey,
          customer: this.extractCustomerInfo(order),
        });

        const created = await tx.payment.create({
          data: {
            id: newPaymentId,
            orderId: order.id,
            userId,
            provider: session.provider,
            referenceId,
            providerSessionId: session.providerSessionId,
            providerPaymentRef: session.providerPaymentRef,
            amount: order.totalAmount,
            currency: order.currency,
            status: session.status,
            attemptNumber,
            hostedUrl: session.hostedUrl,
            channelGroup: dto.channelGroup ?? targetPayment.channelGroup ?? 'ALL',
            paymentMethod: session.paymentMethod,
            idempotencyKey: dto.idempotencyKey ?? null,
            expiresAt: session.expiresAt,
          },
          include: {
            order: { select: { orderNumber: true } },
          },
        });

        return toPaymentResponse(created);
      });
    });
  }

  async reconcileExpiredOrders(now = new Date()): Promise<number> {
    const overdueOrders = await this.paymentRepo.findOverduePendingOrders(now);
    let expiredCount = 0;

    for (const order of overdueOrders) {
      const didExpire = await this.lifecycleService.expireOrderIfOverdue(
        order.id,
        now,
      );
      if (didExpire) {
        expiredCount += 1;
      }
    }

    return expiredCount;
  }

  async syncPaymentStatus(
    userId: string,
    paymentId: string,
  ): Promise<PaymentResponseDto> {
    const existing = await this.paymentRepo.findPaymentByIdOwned(
      this.prisma,
      paymentId,
      userId,
    );

    if (!existing) {
      throw new NotFoundException(`Payment not found: ${paymentId}`);
    }

    const now = new Date();
    await this.reconcileLazyExpirationsForOrder(
      existing.orderId,
      userId,
      now,
      false,
    );

    const current = await this.paymentRepo.findPaymentByIdOwned(
      this.prisma,
      paymentId,
      userId,
    );

    if (!current) {
      throw new NotFoundException(`Payment not found: ${paymentId}`);
    }

    if (!current.providerSessionId || current.status === PaymentStatus.PAID) {
      return toPaymentResponse(current);
    }

    const active = isActivePaymentStatus(current.status);
    if (!active && current.requiresReconciliation) {
      return toPaymentResponse(current);
    }

    const adapter = this.providerRegistry.getAdapter(current.provider);
    const providerStatus = await adapter.getSessionStatus(
      current.providerSessionId,
    );

    const shouldApplyEvent = active
      ? providerStatus.status !== current.status
      : providerStatus.status === PaymentStatus.PAID;

    if (shouldApplyEvent) {
      await this.lifecycleService.applyNormalizedEvent({
        provider: current.provider,
        providerEventRef: `sync_${current.providerSessionId}_${providerStatus.status}`,
        idempotencyKey: `SYNC:${current.provider}:${current.providerSessionId}:${providerStatus.status}`,
        eventType: `sync.payment.${providerStatus.status.toLowerCase()}`,
        providerSessionId: current.providerSessionId,
        providerPaymentRef: providerStatus.providerPaymentRef,
        referenceId: current.referenceId,
        status: providerStatus.status,
        amount: Number(current.amount),
        currency: current.currency,
        paymentMethod: providerStatus.paymentMethod,
        paidAt: providerStatus.paidAt,
        failureReason: providerStatus.failureReason,
        sanitizedMetadata: {
          source: 'active_sync',
          rawStatus: providerStatus.rawStatus,
        },
      });
    }

    const updated = await this.paymentRepo.findPaymentByIdOwned(
      this.prisma,
      paymentId,
      userId,
    );

    return toPaymentResponse(updated ?? current);
  }

  async handleXenditWebhook(
    rawPayload: unknown,
  ): Promise<{ received: true } & EventProcessingResult> {
    const mapper = this.webhookMapper ?? new XenditWebhookMapper();
    const normalizedEvent = mapper.normalize(rawPayload);
    const result =
      await this.lifecycleService.applyNormalizedEvent(normalizedEvent);

    return {
      received: true,
      ...result,
    };
  }

  private extractCustomerInfo(order: {
    userId: string;
    user?: {
      id: string;
      email: string;
      profile?: {
        firstName?: string | null;
        lastName?: string | null;
        displayName?: string | null;
      } | null;
    } | null;
  }): PaymentCustomerInfo | undefined {
    if (!order.user?.email) {
      return undefined;
    }
    const givenNames =
      order.user.profile?.firstName ??
      order.user.profile?.displayName ??
      'Wardrobe Sense';
    return {
      referenceId: `cust_${order.user.id}`,
      email: order.user.email,
      givenNames,
      surname: order.user.profile?.lastName ?? null,
    };
  }

  /**
   * Commits any overdue order expiration or overdue individual payment-attempt expiration
   * before transactional checks so state changes persist even if a subsequent validation throws.
   */
  private async reconcileLazyExpirationsForOrder(
    orderId: string,
    userId: string,
    now: Date,
    throwIfOrderExpired = true,
  ): Promise<void> {
    const order = await this.prisma.order.findFirst({
      where: { id: orderId, userId },
      include: { payments: true },
    });

    if (!order) {
      return;
    }

    if (
      order.status === OrderStatus.PENDING_PAYMENT &&
      order.paymentExpiresAt &&
      order.paymentExpiresAt.getTime() <= now.getTime()
    ) {
      await this.lifecycleService.expireOrderIfOverdue(order.id, now);
      if (throwIfOrderExpired) {
        throw new BadRequestException(
          'Order payment window has expired and reserved inventory has been released.',
        );
      }
      return;
    }

    const overdueAttempts = order.payments.filter(
      (p) =>
        isActivePaymentStatus(p.status) && p.expiresAt.getTime() <= now.getTime(),
    );

    if (overdueAttempts.length > 0) {
      await this.prisma.payment.updateMany({
        where: {
          id: { in: overdueAttempts.map((p) => p.id) },
          status: { in: [PaymentStatus.PENDING, PaymentStatus.PROCESSING] },
        },
        data: {
          status: PaymentStatus.EXPIRED,
          failureReason: 'Payment attempt expired',
        },
      });
    }
  }

  private generatePaymentReference(now: Date): string {
    const datePart = now.toISOString().slice(0, 10).replace(/-/g, '');
    const suffix = crypto.randomBytes(4).toString('hex').toUpperCase();
    return `WS-PAY-${datePart}-${suffix}`;
  }

  private async withOrderRedisLock<T>(
    orderId: string,
    fn: () => Promise<T>,
  ): Promise<T> {
    const lockKey = `lock:payment:order:${orderId}`;
    const lockToken = crypto.randomUUID();
    let acquired = false;

    try {
      const client = this.redisService.getClient();
      if (client.status === 'ready') {
        for (let attempt = 0; attempt < 4; attempt += 1) {
          const result = await client.set(lockKey, lockToken, 'PX', 10000, 'NX');
          if (result === 'OK') {
            acquired = true;
            break;
          }
          await new Promise((resolve) => setTimeout(resolve, 40));
        }
        if (!acquired) {
          throw new ConflictException(
            'Another payment operation is already in progress for this order. Please retry shortly.',
          );
        }
      }
    } catch (error) {
      if (error instanceof ConflictException) {
        throw error;
      }
      this.logger.debug(
        `Redis advisory lock skipped for order ${orderId}; falling back to PostgreSQL row lock.`,
      );
    }

    try {
      return await fn();
    } finally {
      if (acquired) {
        try {
          const client = this.redisService.getClient();
          const current = await client.get(lockKey);
          if (current === lockToken) {
            await client.del(lockKey);
          }
        } catch {
          // Lock has automatic 10s PX expiry
        }
      }
    }
  }
}
