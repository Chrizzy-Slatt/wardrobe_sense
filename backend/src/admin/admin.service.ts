import {
  BadRequestException,
  ConflictException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { randomUUID } from 'node:crypto';

import { validateImageBufferOrThrow } from '../common/utils/image-validation.js';
import { PrismaService } from '../database/prisma.service.js';
import { StorageService } from '../storage/storage.service.js';
import {
  OrderStatus,
  Prisma,
  ProductStatus,
} from '../generated/prisma/client.js';
import type {
  AdminCreateProductDto,
  AdminCreateVariantDto,
  AdminOrdersQueryDto,
  AdminProductsQueryDto,
  AdminUpdateProductDto,
  AdminUpdateVariantDto,
  AdminUsersQueryDto,
} from './dto/admin.dto.js';

const REVENUE_STATUSES: readonly OrderStatus[] = [
  OrderStatus.PAID,
  OrderStatus.PROCESSING,
  OrderStatus.PACKED,
  OrderStatus.SHIPPED,
  OrderStatus.DELIVERED,
];

const LOW_STOCK_THRESHOLD = 5;

@Injectable()
export class AdminService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly storageService: StorageService,
  ) {}

  async getSummary() {
    const [
      orders,
      totalUsers,
      variants,
    ] = await Promise.all([
      this.prisma.order.findMany({
        select: {
          id: true,
          orderNumber: true,
          status: true,
          totalAmount: true,
          currency: true,
          createdAt: true,
          user: {
            select: {
              email: true,
              profile: { select: { displayName: true } },
            },
          },
          shipment: {
            select: {
              status: true,
              trackingNumber: true,
              isSimulated: true,
            },
          },
        },
        orderBy: { createdAt: 'desc' },
      }),
      this.prisma.user.count(),
      this.prisma.productVariant.findMany({
        where: {
          isAvailable: true,
          product: { status: ProductStatus.PUBLISHED },
        },
        select: {
          id: true,
          sku: true,
          size: true,
          inventoryQuantity: true,
          reservedQuantity: true,
          product: {
            select: { id: true, name: true },
          },
        },
      }),
    ]);

    const ordersByStatus: Record<string, number> = {};
    let simulatedRevenue = 0;

    for (const order of orders) {
      ordersByStatus[order.status] = (ordersByStatus[order.status] ?? 0) + 1;
      if (REVENUE_STATUSES.includes(order.status)) {
        simulatedRevenue += Number(order.totalAmount);
      }
    }

    const lowStockVariants = variants
      .map((variant) => ({
        id: variant.id,
        productId: variant.product.id,
        productName: variant.product.name,
        sku: variant.sku,
        size: variant.size,
        availableStock: Math.max(
          0,
          variant.inventoryQuantity - variant.reservedQuantity,
        ),
        inventoryQuantity: variant.inventoryQuantity,
        reservedQuantity: variant.reservedQuantity,
      }))
      .filter((v) => v.availableStock <= LOW_STOCK_THRESHOLD)
      .sort((a, b) => a.availableStock - b.availableStock);

    const activeOrdersCount =
      (ordersByStatus[OrderStatus.PENDING_PAYMENT] ?? 0) +
      (ordersByStatus[OrderStatus.PAID] ?? 0) +
      (ordersByStatus[OrderStatus.PROCESSING] ?? 0) +
      (ordersByStatus[OrderStatus.PACKED] ?? 0) +
      (ordersByStatus[OrderStatus.SHIPPED] ?? 0);

    return {
      totalOrders: orders.length,
      activeOrdersCount,
      simulatedRevenue: Math.round(simulatedRevenue),
      currency: 'IDR',
      totalUsers,
      lowStockCount: lowStockVariants.length,
      ordersByStatus,
      lowStockVariants: lowStockVariants.slice(0, 8),
      recentOrders: orders.slice(0, 6).map((o) => ({
        id: o.id,
        orderNumber: o.orderNumber,
        status: o.status,
        totalAmount: Number(o.totalAmount),
        currency: o.currency,
        createdAt: o.createdAt,
        customerEmail: o.user.email,
        customerName: o.user.profile?.displayName ?? o.user.email,
        shipment: o.shipment,
      })),
    };
  }

  async listOrders(query: AdminOrdersQueryDto) {
    const trimmedQ = query.q?.trim();
    const where: Prisma.OrderWhereInput = {
      ...(query.status ? { status: query.status } : {}),
      ...(trimmedQ
        ? {
            OR: [
              { orderNumber: { contains: trimmedQ, mode: 'insensitive' } },
              { user: { email: { contains: trimmedQ, mode: 'insensitive' } } },
              {
                user: {
                  profile: {
                    displayName: { contains: trimmedQ, mode: 'insensitive' },
                  },
                },
              },
            ],
          }
        : {}),
    };

    const orders = await this.prisma.order.findMany({
      where,
      include: {
        user: {
          select: {
            id: true,
            email: true,
            profile: { select: { displayName: true } },
          },
        },
        items: { select: { quantity: true, productNameSnapshot: true } },
        shipment: true,
        payments: {
          orderBy: { attemptNumber: 'desc' },
          take: 1,
          select: { status: true, provider: true, paidAt: true },
        },
      },
      orderBy: { createdAt: 'desc' },
    });

    return orders.map((order) => ({
      id: order.id,
      orderNumber: order.orderNumber,
      status: order.status,
      currency: order.currency,
      totalAmount: Number(order.totalAmount),
      shippingProvider: order.shippingProvider,
      shippingService: order.shippingService,
      itemsCount: order.items.reduce((sum, i) => sum + i.quantity, 0),
      firstItemName: order.items[0]?.productNameSnapshot ?? 'Order',
      customerId: order.user.id,
      customerEmail: order.user.email,
      customerName: order.user.profile?.displayName ?? order.user.email,
      latestPayment: order.payments[0] ?? null,
      shipment: order.shipment,
      createdAt: order.createdAt,
    }));
  }

  async getOrderDetail(orderId: string) {
    const order = await this.prisma.order.findUnique({
      where: { id: orderId },
      include: {
        user: {
          select: {
            id: true,
            email: true,
            role: true,
            profile: { select: { displayName: true } },
          },
        },
        items: true,
        shipment: true,
        payments: {
          orderBy: { attemptNumber: 'desc' },
          select: {
            id: true,
            referenceId: true,
            provider: true,
            status: true,
            amount: true,
            currency: true,
            attemptNumber: true,
            paymentMethod: true,
            paidAt: true,
            createdAt: true,
          },
        },
      },
    });

    if (!order) {
      throw new NotFoundException(`Order not found: ${orderId}`);
    }

    return {
      ...order,
      subtotal: Number(order.subtotal),
      shippingFee: Number(order.shippingFee),
      discountAmount: Number(order.discountAmount),
      totalAmount: Number(order.totalAmount),
      items: order.items.map((item) => ({
        ...item,
        unitPrice: Number(item.unitPrice),
        subtotal: Number(item.subtotal),
      })),
      payments: order.payments.map((p) => ({
        ...p,
        amount: Number(p.amount),
      })),
    };
  }

  async listProducts(query: AdminProductsQueryDto) {
    const trimmedQ = query.q?.trim();
    const where: Prisma.ProductWhereInput = {
      ...(query.status ? { status: query.status } : {}),
      ...(trimmedQ
        ? {
            OR: [
              { name: { contains: trimmedQ, mode: 'insensitive' } },
              { slug: { contains: trimmedQ, mode: 'insensitive' } },
              { brand: { name: { contains: trimmedQ, mode: 'insensitive' } } },
            ],
          }
        : {}),
    };

    const products = await this.prisma.product.findMany({
      where,
      include: {
        brand: { select: { id: true, name: true } },
        category: { select: { id: true, name: true } },
        images: {
          orderBy: [{ isPrimary: 'desc' }, { sortOrder: 'asc' }],
        },
        variants: { orderBy: { createdAt: 'asc' } },
      },
      orderBy: { createdAt: 'desc' },
    });

    return products.map((product) => ({
      id: product.id,
      name: product.name,
      slug: product.slug,
      description: product.description,
      brandId: product.brandId,
      brandName: product.brand.name,
      categoryId: product.categoryId,
      categoryName: product.category.name,
      wardrobeCategory: product.wardrobeCategory,
      primaryColor: product.primaryColor,
      price: Number(product.price),
      currency: product.currency,
      status: product.status,
      primaryImageUrl: product.images[0]?.imageUrl ?? null,
      images: product.images.map((img) => ({
        id: img.id,
        imageUrl: img.imageUrl,
        isPrimary: img.isPrimary,
        sortOrder: img.sortOrder,
      })),
      variants: product.variants.map((v) => ({
        id: v.id,
        sku: v.sku,
        size: v.size,
        color: v.color,
        priceOverride: v.priceOverride !== null ? Number(v.priceOverride) : null,
        inventoryQuantity: v.inventoryQuantity,
        reservedQuantity: v.reservedQuantity,
        availableStock: Math.max(0, v.inventoryQuantity - v.reservedQuantity),
        isAvailable: v.isAvailable,
      })),
      createdAt: product.createdAt,
    }));
  }

  async createProduct(dto: AdminCreateProductDto) {
    const slug = (dto.slug?.trim() || this.slugify(dto.name)).toLowerCase();
    if (!slug) {
      throw new BadRequestException('Invalid product name for slug generation.');
    }

    const normalizedImageUrls = this.normalizeImageUrls(
      dto.imageUrls,
      dto.imageUrl,
    );

    try {
      const created = await this.prisma.product.create({
        data: {
          name: dto.name.trim(),
          slug,
          description: dto.description.trim(),
          brandId: dto.brandId,
          categoryId: dto.categoryId,
          wardrobeCategory: dto.wardrobeCategory,
          primaryColor: dto.primaryColor.trim(),
          price: new Prisma.Decimal(dto.price),
          status: dto.status ?? ProductStatus.DRAFT,
          publishedAt:
            (dto.status ?? ProductStatus.DRAFT) === ProductStatus.PUBLISHED
              ? new Date()
              : null,
          ...(normalizedImageUrls.length > 0
            ? {
                images: {
                  create: normalizedImageUrls.map((url, idx) => ({
                    imageUrl: url,
                    isPrimary: idx === 0,
                    sortOrder: idx,
                  })),
                },
              }
            : {}),
          ...(dto.initialSku?.trim()
            ? {
                variants: {
                  create: [
                    {
                      sku: dto.initialSku.trim().toUpperCase(),
                      size: dto.initialSize?.trim() || 'M',
                      color: dto.primaryColor.trim(),
                      inventoryQuantity: dto.initialStock ?? 0,
                      isAvailable: true,
                    },
                  ],
                },
              }
            : {}),
        },
        include: {
          brand: { select: { id: true, name: true } },
          category: { select: { id: true, name: true } },
          images: true,
          variants: true,
        },
      });
      return {
        ...created,
        price: Number(created.price),
      };
    } catch (error) {
      if (
        error instanceof Prisma.PrismaClientKnownRequestError &&
        error.code === 'P2002'
      ) {
        throw new ConflictException('A product with that slug or SKU already exists.');
      }
      throw error;
    }
  }

  async updateProduct(productId: string, dto: AdminUpdateProductDto) {
    const existing = await this.prisma.product.findUnique({
      where: { id: productId },
    });
    if (!existing) {
      throw new NotFoundException(`Product not found: ${productId}`);
    }

    const hasImageUrlsUpdate = dto.imageUrls !== undefined;
    const normalizedImageUrls = hasImageUrlsUpdate
      ? this.normalizeImageUrls(dto.imageUrls)
      : [];

    const updated = await this.prisma.product.update({
      where: { id: productId },
      data: {
        ...(dto.name !== undefined ? { name: dto.name.trim() } : {}),
        ...(dto.description !== undefined
          ? { description: dto.description.trim() }
          : {}),
        ...(dto.brandId !== undefined ? { brandId: dto.brandId } : {}),
        ...(dto.categoryId !== undefined ? { categoryId: dto.categoryId } : {}),
        ...(dto.wardrobeCategory !== undefined
          ? { wardrobeCategory: dto.wardrobeCategory }
          : {}),
        ...(dto.primaryColor !== undefined
          ? { primaryColor: dto.primaryColor.trim() }
          : {}),
        ...(dto.price !== undefined
          ? { price: new Prisma.Decimal(dto.price) }
          : {}),
        ...(dto.status !== undefined
          ? {
              status: dto.status,
              publishedAt:
                dto.status === ProductStatus.PUBLISHED && !existing.publishedAt
                  ? new Date()
                  : existing.publishedAt,
            }
          : {}),
        ...(hasImageUrlsUpdate
          ? {
              images: {
                deleteMany: {},
                ...(normalizedImageUrls.length > 0
                  ? {
                      create: normalizedImageUrls.map((url, idx) => ({
                        imageUrl: url,
                        isPrimary: idx === 0,
                        sortOrder: idx,
                      })),
                    }
                  : {}),
              },
            }
          : {}),
      },
      include: {
        images: { orderBy: [{ isPrimary: 'desc' }, { sortOrder: 'asc' }] },
      },
    });

    return {
      ...updated,
      price: Number(updated.price),
    };
  }

  async uploadProductImage(file: {
    buffer: Buffer;
    filename: string;
    mimetype: string;
  }) {
    const validated = validateImageBufferOrThrow(file.buffer, file.mimetype);
    const objectKey = `products/${randomUUID()}.${validated.ext}`;
    const stored = await this.storageService.storeFile(
      file.buffer,
      objectKey,
      validated.mimeType,
    );
    return {
      imageUrl: stored.publicUrl,
      objectKey: stored.objectKey,
    };
  }

  async createVariant(productId: string, dto: AdminCreateVariantDto) {
    const product = await this.prisma.product.findUnique({
      where: { id: productId },
    });
    if (!product) {
      throw new NotFoundException(`Product not found: ${productId}`);
    }

    const normalizedSize = dto.size.trim();
    const normalizedColor = dto.color?.trim() || null;
    const duplicate = await this.prisma.productVariant.findFirst({
      where: {
        productId,
        size: { equals: normalizedSize, mode: 'insensitive' },
        ...(normalizedColor
          ? { color: { equals: normalizedColor, mode: 'insensitive' } }
          : { color: null }),
      },
      select: { id: true, sku: true, size: true },
    });
    if (duplicate) {
      throw new ConflictException(
        `Size "${normalizedSize}"${normalizedColor ? ` (${normalizedColor})` : ''} already exists on this product (${duplicate.sku}).`,
      );
    }

    try {
      const created = await this.prisma.productVariant.create({
        data: {
          productId,
          sku: dto.sku.trim().toUpperCase(),
          size: normalizedSize,
          color: normalizedColor,
          priceOverride:
            dto.priceOverride !== undefined && dto.priceOverride !== null
              ? new Prisma.Decimal(dto.priceOverride)
              : null,
          inventoryQuantity: dto.inventoryQuantity,
          isAvailable: dto.isAvailable ?? true,
        },
      });
      return {
        ...created,
        priceOverride:
          created.priceOverride !== null ? Number(created.priceOverride) : null,
      };
    } catch (error) {
      if (
        error instanceof Prisma.PrismaClientKnownRequestError &&
        error.code === 'P2002'
      ) {
        throw new ConflictException(`SKU already exists: ${dto.sku}`);
      }
      throw error;
    }
  }

  async deleteVariant(productId: string, variantId: string) {
    const existing = await this.prisma.productVariant.findFirst({
      where: { id: variantId, productId },
      include: { _count: { select: { orderItems: true } } },
    });
    if (!existing) {
      throw new NotFoundException(`Variant not found: ${variantId}`);
    }
    if (existing.isAvailable) {
      throw new BadRequestException(
        'Disable the variant before deleting it.',
      );
    }
    if (existing.reservedQuantity > 0) {
      throw new ConflictException(
        'Cannot delete a variant with reserved stock.',
      );
    }
    if (existing._count.orderItems > 0) {
      throw new ConflictException(
        'Cannot delete a variant referenced by existing orders. Keep it disabled instead.',
      );
    }

    await this.prisma.productVariant.delete({ where: { id: variantId } });
    return { deleted: true, id: variantId };
  }

  async deleteProduct(productId: string) {
    const existing = await this.prisma.product.findUnique({
      where: { id: productId },
      include: {
        _count: { select: { orderItems: true } },
        variants: { select: { reservedQuantity: true } },
      },
    });
    if (!existing) {
      throw new NotFoundException(`Product not found: ${productId}`);
    }
    if (existing.status !== ProductStatus.ARCHIVED) {
      throw new BadRequestException(
        'Archive the product before deleting it.',
      );
    }
    if (existing.variants.some((v) => v.reservedQuantity > 0)) {
      throw new ConflictException(
        'Cannot delete a product with reserved inventory.',
      );
    }
    if (existing._count.orderItems > 0) {
      throw new ConflictException(
        'Cannot delete a product referenced by existing orders. Keep it archived instead.',
      );
    }

    await this.prisma.product.delete({ where: { id: productId } });
    return { deleted: true, id: productId };
  }

  async updateVariant(
    productId: string,
    variantId: string,
    dto: AdminUpdateVariantDto,
  ) {
    const existing = await this.prisma.productVariant.findFirst({
      where: { id: variantId, productId },
    });
    if (!existing) {
      throw new NotFoundException(`Variant not found: ${variantId}`);
    }

    const updated = await this.prisma.productVariant.update({
      where: { id: variantId },
      data: {
        ...(dto.priceOverride !== undefined
          ? {
              priceOverride:
                dto.priceOverride === null
                  ? null
                  : new Prisma.Decimal(dto.priceOverride),
            }
          : {}),
        ...(dto.inventoryQuantity !== undefined
          ? { inventoryQuantity: dto.inventoryQuantity }
          : {}),
        ...(dto.isAvailable !== undefined
          ? { isAvailable: dto.isAvailable }
          : {}),
      },
    });

    return {
      ...updated,
      priceOverride:
        updated.priceOverride !== null ? Number(updated.priceOverride) : null,
      availableStock: Math.max(
        0,
        updated.inventoryQuantity - updated.reservedQuantity,
      ),
    };
  }

  async listUsers(query: AdminUsersQueryDto) {
    const trimmedQ = query.q?.trim();
    const where: Prisma.UserWhereInput = {
      ...(query.role ? { role: query.role } : {}),
      ...(trimmedQ
        ? {
            OR: [
              { email: { contains: trimmedQ, mode: 'insensitive' } },
              {
                profile: {
                  displayName: { contains: trimmedQ, mode: 'insensitive' },
                },
              },
            ],
          }
        : {}),
    };

    const users = await this.prisma.user.findMany({
      where,
      select: {
        id: true,
        email: true,
        role: true,
        status: true,
        emailVerifiedAt: true,
        createdAt: true,
        profile: {
          select: {
            displayName: true,
            firstName: true,
            lastName: true,
            onboardingCompletedAt: true,
          },
        },
        _count: {
          select: {
            orders: true,
            wardrobeItems: true,
          },
        },
      },
      orderBy: { createdAt: 'desc' },
    });

    return users.map((u) => ({
      id: u.id,
      email: u.email,
      displayName: u.profile?.displayName ?? null,
      role: u.role,
      status: u.status,
      emailVerified: u.emailVerifiedAt !== null,
      onboardingCompleted: u.profile?.onboardingCompletedAt !== null,
      ordersCount: u._count.orders,
      wardrobeItemsCount: u._count.wardrobeItems,
      createdAt: u.createdAt,
    }));
  }

  private normalizeImageUrls(
    imageUrls?: string[],
    fallbackSingle?: string,
  ): string[] {
    const combined = [
      ...(Array.isArray(imageUrls) ? imageUrls : []),
      ...(fallbackSingle ? [fallbackSingle] : []),
    ];
    const seen = new Set<string>();
    const result: string[] = [];
    for (const raw of combined) {
      const trimmed = raw?.trim();
      if (!trimmed || seen.has(trimmed)) continue;
      seen.add(trimmed);
      result.push(trimmed);
    }
    return result.slice(0, 10);
  }

  private slugify(input: string): string {
    return input
      .trim()
      .toLowerCase()
      .replace(/[^a-z0-9]+/g, '-')
      .replace(/^-+|-+$/g, '');
  }
}
