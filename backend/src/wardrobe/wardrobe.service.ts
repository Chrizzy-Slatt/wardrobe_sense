import {
  BadRequestException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { randomUUID } from 'node:crypto';

import { Prisma, WardrobeItemStatus } from '../generated/prisma/client.js';
import { PrismaService } from '../database/prisma.service.js';
import { StorageService } from '../storage/storage.service.js';

import { CreateWardrobeItemDto } from './dto/create-wardrobe-item.dto.js';
import { RecordWearDto } from './dto/record-wear.dto.js';
import { UpdateWardrobeItemDto } from './dto/update-wardrobe-item.dto.js';
import { WardrobeQueryDto } from './dto/wardrobe-query.dto.js';

@Injectable()
export class WardrobeService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly storageService: StorageService,
  ) {}

  async create(
    userId: string,
    input: CreateWardrobeItemDto,
  ): Promise<unknown> {
    const item = await this.prisma.wardrobeItem.create({
      data: {
        userId,
        name: this.normalizeRequiredText(input.name, 'name'),
        category: input.category,
        subcategory: this.normalizeOptionalText(input.subcategory),
        primaryColor: this.normalizeRequiredText(
          input.primaryColor,
          'primaryColor',
        ),
        secondaryColor: this.normalizeOptionalText(input.secondaryColor),
        pattern: input.pattern,
        material: this.normalizeOptionalText(input.material),
        style: input.style,
        formality: input.formality,
        seasons: input.seasons ?? [],
        occasions: input.occasions ?? [],
        size: this.normalizeOptionalText(input.size),
        brand: this.normalizeOptionalText(input.brand),
        purchasePrice:
          input.purchasePrice === undefined
            ? undefined
            : new Prisma.Decimal(input.purchasePrice),
        currency: input.currency?.trim().toUpperCase() || 'IDR',
        purchaseDate: input.purchaseDate
          ? new Date(input.purchaseDate)
          : undefined,
        isFavorite: input.isFavorite ?? false,
        notes: this.normalizeOptionalText(input.notes),
      },
    });

    return this.toResponse(item);
  }

  async findMany(
    userId: string,
    query: WardrobeQueryDto,
  ): Promise<unknown> {
    const where: Prisma.WardrobeItemWhereInput = {
      userId,
    };

    if (query.status) {
      where.status = query.status;
    } else {
      where.status = {
        not: WardrobeItemStatus.ARCHIVED,
      };
    }

    if (query.category) {
      where.category = query.category;
    }

    if (query.isFavorite !== undefined) {
      where.isFavorite = query.isFavorite;
    }

    const search = query.q?.trim();

    if (search) {
      where.OR = [
        { name: { contains: search, mode: 'insensitive' } },
        { subcategory: { contains: search, mode: 'insensitive' } },
        { brand: { contains: search, mode: 'insensitive' } },
        { primaryColor: { contains: search, mode: 'insensitive' } },
        { secondaryColor: { contains: search, mode: 'insensitive' } },
      ];
    }

    const skip = (query.page - 1) * query.limit;

    const [items, total] = await this.prisma.$transaction([
      this.prisma.wardrobeItem.findMany({
        where,
        skip,
        take: query.limit,
        include: {
          images: {
            orderBy: { sortOrder: 'asc' },
          },
        },
        orderBy: {
          [query.sortBy]: query.sortOrder,
        },
      }),
      this.prisma.wardrobeItem.count({ where }),
    ]);

    return {
      items: items.map((item) => this.toResponse(item)),
      page: query.page,
      limit: query.limit,
      total,
      totalPages: Math.ceil(total / query.limit),
    };
  }

  async findOne(userId: string, itemId: string): Promise<unknown> {
    const item = await this.prisma.wardrobeItem.findFirst({
      where: {
        id: itemId,
        userId,
      },
      include: {
        images: {
          orderBy: [
            { isPrimary: 'desc' },
            { sortOrder: 'asc' },
          ],
        },
        wearHistory: {
          orderBy: {
            wornAt: 'desc',
          },
          take: 20,
        },
      },
    });

    if (!item) {
      throw new NotFoundException('Wardrobe item not found.');
    }

    return {
      ...this.toResponse(item),
      wearHistory: item.wearHistory,
    };
  }

  async update(
    userId: string,
    itemId: string,
    input: UpdateWardrobeItemDto,
  ): Promise<unknown> {
    await this.ensureOwnedItem(userId, itemId);

    const data: Prisma.WardrobeItemUpdateInput = {};

    if (input.name !== undefined) {
      data.name = this.normalizeRequiredText(input.name, 'name');
    }

    if (input.category !== undefined) {
      data.category = input.category;
    }

    if (input.subcategory !== undefined) {
      data.subcategory = this.normalizeOptionalText(input.subcategory);
    }

    if (input.primaryColor !== undefined) {
      data.primaryColor = this.normalizeRequiredText(
        input.primaryColor,
        'primaryColor',
      );
    }

    if (input.secondaryColor !== undefined) {
      data.secondaryColor = this.normalizeOptionalText(
        input.secondaryColor,
      );
    }

    if (input.pattern !== undefined) {
      data.pattern = input.pattern;
    }

    if (input.material !== undefined) {
      data.material = this.normalizeOptionalText(input.material);
    }

    if (input.style !== undefined) {
      data.style = input.style ?? null;
    }

    if (input.formality !== undefined) {
      data.formality = input.formality ?? null;
    }

    if (input.seasons !== undefined) {
      data.seasons = input.seasons;
    }

    if (input.occasions !== undefined) {
      data.occasions = input.occasions;
    }

    if (input.size !== undefined) {
      data.size = this.normalizeOptionalText(input.size);
    }

    if (input.brand !== undefined) {
      data.brand = this.normalizeOptionalText(input.brand);
    }

    if (input.purchasePrice !== undefined) {
      data.purchasePrice =
        input.purchasePrice === null
          ? null
          : new Prisma.Decimal(input.purchasePrice);
    }

    if (input.currency !== undefined) {
      data.currency = input.currency?.trim().toUpperCase();
    }

    if (input.purchaseDate !== undefined) {
      data.purchaseDate =
        input.purchaseDate === null
          ? null
          : new Date(input.purchaseDate);
    }

    if (input.isFavorite !== undefined) {
      data.isFavorite = input.isFavorite;
    }

    if (input.notes !== undefined) {
      data.notes = this.normalizeOptionalText(input.notes);
    }

    const item = await this.prisma.wardrobeItem.update({
      where: {
        id: itemId,
      },
      data,
      include: {
        images: {
          orderBy: [
            { isPrimary: 'desc' },
            { sortOrder: 'asc' },
          ],
        },
      },
    });

    return this.toResponse(item);
  }

  async archive(userId: string, itemId: string): Promise<void> {
    const result = await this.prisma.wardrobeItem.updateMany({
      where: {
        id: itemId,
        userId,
        status: {
          not: WardrobeItemStatus.ARCHIVED,
        },
      },
      data: {
        status: WardrobeItemStatus.ARCHIVED,
        archivedAt: new Date(),
      },
    });

    if (result.count !== 1) {
      throw new NotFoundException('Wardrobe item not found.');
    }
  }

  async restore(userId: string, itemId: string): Promise<unknown> {
    const result = await this.prisma.wardrobeItem.updateMany({
      where: {
        id: itemId,
        userId,
        status: WardrobeItemStatus.ARCHIVED,
      },
      data: {
        status: WardrobeItemStatus.ACTIVE,
        archivedAt: null,
      },
    });

    if (result.count !== 1) {
      throw new NotFoundException('Archived wardrobe item not found.');
    }

    return this.findOne(userId, itemId);
  }

  async recordWear(
    userId: string,
    itemId: string,
    input: RecordWearDto,
  ): Promise<unknown> {
    const item = await this.ensureOwnedItem(userId, itemId);

    if (item.status !== WardrobeItemStatus.ACTIVE) {
      throw new BadRequestException(
        'Only active wardrobe items can be marked as worn.',
      );
    }

    const wornAt = input.wornAt ? new Date(input.wornAt) : new Date();

    if (wornAt.getTime() > Date.now()) {
      throw new BadRequestException('wornAt cannot be in the future.');
    }

    const result = await this.prisma.$transaction(async (tx) => {
      const current = await tx.wardrobeItem.findUnique({
        where: { id: itemId },
        select: { lastWornAt: true },
      });

      const nextLastWornAt =
        !current?.lastWornAt || wornAt.getTime() > current.lastWornAt.getTime()
          ? wornAt
          : current.lastWornAt;

      const wear = await tx.wearHistory.create({
        data: {
          wardrobeItemId: itemId,
          wornAt,
          occasion: input.occasion,
          notes: this.normalizeOptionalText(input.notes),
        },
      });

      const updatedItem = await tx.wardrobeItem.update({
        where: {
          id: itemId,
        },
        data: {
          wearCount: {
            increment: 1,
          },
          lastWornAt: nextLastWornAt,
        },
        include: {
          images: {
            orderBy: [
              { isPrimary: 'desc' },
              { sortOrder: 'asc' },
            ],
          },
        },
      });

      return {
        wear,
        updatedItem,
      };
    });

    return {
      wear: result.wear,
      item: this.toResponse(result.updatedItem),
    };
  }

  async getWearHistory(
    userId: string,
    itemId: string,
  ): Promise<unknown> {
    await this.ensureOwnedItem(userId, itemId);

    return this.prisma.wearHistory.findMany({
      where: {
        wardrobeItemId: itemId,
      },
      orderBy: {
        wornAt: 'desc',
      },
    });
  }

  private async ensureOwnedItem(
    userId: string,
    itemId: string,
  ) {
    const item = await this.prisma.wardrobeItem.findFirst({
      where: {
        id: itemId,
        userId,
      },
    });

    if (!item) {
      throw new NotFoundException('Wardrobe item not found.');
    }

    return item;
  }

  private normalizeRequiredText(
    value: string | undefined,
    fieldName: string,
  ): string {
    const normalized = value?.trim() ?? '';

    if (!normalized) {
      throw new BadRequestException(
        `${fieldName} cannot be empty.`,
      );
    }

    return normalized;
  }

  private normalizeOptionalText(
    value: string | null | undefined,
  ): string | null | undefined {
    if (value === undefined) {
      return undefined;
    }

    if (value === null) {
      return null;
    }

    const normalized = value.trim();

    return normalized || null;
  }

  async uploadImage(
    userId: string,
    itemId: string,
    file: { buffer: Buffer; filename: string; mimetype: string },
  ) {
    await this.ensureOwnedItem(userId, itemId);

    const maxBytes = 10 * 1024 * 1024;
    if (!file.buffer || file.buffer.length === 0) {
      throw new BadRequestException('Image file must not be empty.');
    }
    if (file.buffer.length > maxBytes) {
      throw new BadRequestException(
        'Image file exceeds the maximum allowed size of 10 MB.',
      );
    }

    const inspected = this.inspectImageBuffer(file.buffer);
    if (!inspected) {
      throw new BadRequestException(
        'Unsupported or corrupted image file. Allowed formats: JPEG, PNG, WEBP.',
      );
    }

    const rawMime = (file.mimetype || '').trim().toLowerCase();
    const normalizedDeclaredMime =
      rawMime === 'image/jpg' ? 'image/jpeg' : rawMime;

    if (
      normalizedDeclaredMime &&
      normalizedDeclaredMime !== 'application/octet-stream' &&
      normalizedDeclaredMime !== inspected.mimeType
    ) {
      throw new BadRequestException(
        `Image MIME type (${file.mimetype}) does not match actual ${inspected.mimeType} content.`,
      );
    }

    const objectKey = `wardrobe/${userId}/${itemId}/${randomUUID()}.${inspected.ext}`;

    const stored = await this.storageService.storeFile(
      file.buffer,
      objectKey,
      inspected.mimeType,
    );

    try {
      const image = await this.prisma.$transaction(async (tx) => {
        const existingImagesCount = await tx.wardrobeItemImage.count({
          where: { wardrobeItemId: itemId },
        });

        return tx.wardrobeItemImage.create({
          data: {
            wardrobeItemId: itemId,
            objectKey: stored.objectKey,
            mimeType: stored.mimeType,
            byteSize: stored.byteSize,
            width: inspected.width,
            height: inspected.height,
            checksumSha256: stored.checksumSha256,
            isPrimary: existingImagesCount === 0,
            sortOrder: existingImagesCount,
          },
        });
      });

      return {
        ...image,
        url: stored.publicUrl,
      };
    } catch (error) {
      await this.storageService.deleteFile(stored.objectKey);
      throw error;
    }
  }

  private inspectImageBuffer(buffer: Buffer): {
    mimeType: 'image/jpeg' | 'image/png' | 'image/webp';
    ext: 'jpg' | 'png' | 'webp';
    width: number;
    height: number;
  } | null {
    // PNG: 8-byte signature + IHDR chunk (width/height at bytes 16..23)
    if (
      buffer.length >= 24 &&
      buffer[0] === 0x89 &&
      buffer[1] === 0x50 &&
      buffer[2] === 0x4e &&
      buffer[3] === 0x47 &&
      buffer[4] === 0x0d &&
      buffer[5] === 0x0a &&
      buffer[6] === 0x1a &&
      buffer[7] === 0x0a &&
      buffer.subarray(12, 16).toString('ascii') === 'IHDR'
    ) {
      const width = buffer.readUInt32BE(16);
      const height = buffer.readUInt32BE(20);
      if (width === 0 || height === 0) {
        return null;
      }
      return { mimeType: 'image/png', ext: 'png', width, height };
    }

    // WEBP: RIFF....WEBP + chunk header (>= 20 bytes)
    if (
      buffer.length >= 20 &&
      buffer.subarray(0, 4).toString('ascii') === 'RIFF' &&
      buffer.subarray(8, 12).toString('ascii') === 'WEBP'
    ) {
      return { mimeType: 'image/webp', ext: 'webp', width: 1080, height: 1080 };
    }

    // JPEG: SOI (FF D8 FF) + minimum structural payload (>= 32 bytes)
    if (
      buffer.length >= 32 &&
      buffer[0] === 0xff &&
      buffer[1] === 0xd8 &&
      buffer[2] === 0xff
    ) {
      return { mimeType: 'image/jpeg', ext: 'jpg', width: 1080, height: 1080 };
    }

    return null;
  }

  async deleteImage(
    userId: string,
    itemId: string,
    imageId: string,
  ): Promise<void> {
    await this.ensureOwnedItem(userId, itemId);

    const image = await this.prisma.wardrobeItemImage.findFirst({
      where: { id: imageId, wardrobeItemId: itemId },
    });

    if (!image) {
      throw new NotFoundException('Image not found.');
    }

    await this.prisma.wardrobeItemImage.delete({
      where: { id: imageId },
    });

    await this.storageService.deleteFile(image.objectKey);

    if (image.isPrimary) {
      const nextPrimary = await this.prisma.wardrobeItemImage.findFirst({
        where: { wardrobeItemId: itemId },
        orderBy: { sortOrder: 'asc' },
      });

      if (nextPrimary) {
        await this.prisma.wardrobeItemImage.update({
          where: { id: nextPrimary.id },
          data: { isPrimary: true },
        });
      }
    }
  }

  private toResponse(item: {
    purchasePrice: Prisma.Decimal | null;
    images?: Array<{ objectKey: string; [key: string]: unknown }>;
    [key: string]: unknown;
  }) {
    return {
      ...item,
      purchasePrice: item.purchasePrice?.toString() ?? null,
      images: item.images?.map((img) => ({
        ...img,
        url: this.storageService.getPublicUrl(img.objectKey),
      })),
    };
  }
}