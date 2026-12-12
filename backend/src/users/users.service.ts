import {
  Injectable,
  NotFoundException,
  UnauthorizedException,
} from '@nestjs/common';

import {
  WardrobeOccasion,
  WardrobeStyle,
} from '../generated/prisma/client.js';
import { PrismaService } from '../database/prisma.service.js';
import type { UpdatePreferencesDto } from './dto/update-preferences.dto.js';

export interface UserProfileResult {
  firstName: string | null;
  lastName: string | null;
  displayName: string | null;
  avatarObjectKey: string | null;
  onboardingCompletedAt: Date | null;
}

export interface UserPreferencesResult {
  preferredStyles: WardrobeStyle[];
  preferredColors: string[];
  occasions: WardrobeOccasion[];
  updatedAt: Date | null;
}

@Injectable()
export class UsersService {
  constructor(
    private readonly prisma: PrismaService,
  ) {}

  async getProfile(
    userId: string,
  ): Promise<UserProfileResult> {
    const profile =
      await this.prisma.userProfile.findUnique({
        where: {
          userId,
        },
        select: {
          firstName: true,
          lastName: true,
          displayName: true,
          avatarObjectKey: true,
          onboardingCompletedAt: true,
        },
      });

    if (!profile) {
      throw new NotFoundException(
        'User profile not found.',
      );
    }

    return profile;
  }

  async updateProfile(
    userId: string,
    input: {
      firstName?: string;
      lastName?: string;
      displayName?: string;
    },
  ): Promise<UserProfileResult> {
    const data = {
      ...(input.firstName !== undefined
        ? {
            firstName:
              this.normalizeOptionalText(
                input.firstName,
              ),
          }
        : {}),
      ...(input.lastName !== undefined
        ? {
            lastName:
              this.normalizeOptionalText(
                input.lastName,
              ),
          }
        : {}),
      ...(input.displayName !== undefined
        ? {
            displayName:
              this.normalizeOptionalText(
                input.displayName,
              ),
          }
        : {}),
    };

    const profile =
      await this.prisma.userProfile.upsert({
        where: {
          userId,
        },
        create: {
          userId,
          ...data,
        },
        update: data,
        select: {
          firstName: true,
          lastName: true,
          displayName: true,
          avatarObjectKey: true,
          onboardingCompletedAt: true,
        },
      });

    return profile;
  }

  async completeOnboarding(
    userId: string,
  ): Promise<UserProfileResult> {
    const user =
      await this.prisma.user.findUnique({
        where: {
          id: userId,
        },
        select: {
          id: true,
          status: true,
        },
      });

    if (!user || user.status !== 'ACTIVE') {
      throw new UnauthorizedException(
        'User is no longer active.',
      );
    }

    const profile =
      await this.prisma.userProfile.upsert({
        where: {
          userId,
        },
        create: {
          userId,
          onboardingCompletedAt: new Date(),
        },
        update: {
          onboardingCompletedAt: new Date(),
        },
        select: {
          firstName: true,
          lastName: true,
          displayName: true,
          avatarObjectKey: true,
          onboardingCompletedAt: true,
        },
      });

    return profile;
  }

  async getPreferences(userId: string): Promise<UserPreferencesResult> {
    const preference = await this.prisma.userStylePreference.findUnique({
      where: { userId },
      select: {
        preferredStyles: true,
        preferredColors: true,
        occasions: true,
        updatedAt: true,
      },
    });

    if (!preference) {
      return {
        preferredStyles: [],
        preferredColors: [],
        occasions: [],
        updatedAt: null,
      };
    }

    return preference;
  }

  async updatePreferences(
    userId: string,
    dto: UpdatePreferencesDto,
  ): Promise<UserPreferencesResult> {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: {
        id: true,
        status: true,
      },
    });

    if (!user || user.status !== 'ACTIVE') {
      throw new UnauthorizedException('User is no longer active.');
    }

    const existing = await this.prisma.userStylePreference.findUnique({
      where: { userId },
      select: {
        preferredStyles: true,
        preferredColors: true,
        occasions: true,
      },
    });

    const preferredStyles =
      dto.preferredStyles !== undefined
        ? Array.from(new Set(dto.preferredStyles))
        : (existing?.preferredStyles ?? []);

    const preferredColors =
      dto.preferredColors !== undefined
        ? this.normalizeColorList(dto.preferredColors)
        : (existing?.preferredColors ?? []);

    const occasions =
      dto.occasions !== undefined
        ? Array.from(new Set(dto.occasions))
        : (existing?.occasions ?? []);

    const saved = await this.prisma.userStylePreference.upsert({
      where: { userId },
      create: {
        userId,
        preferredStyles,
        preferredColors,
        occasions,
      },
      update: {
        preferredStyles,
        preferredColors,
        occasions,
      },
      select: {
        preferredStyles: true,
        preferredColors: true,
        occasions: true,
        updatedAt: true,
      },
    });

    return saved;
  }

  private normalizeColorList(colors: string[]): string[] {
    const seen = new Set<string>();
    const result: string[] = [];

    for (const raw of colors) {
      const trimmed = raw.trim();
      if (!trimmed) continue;
      const lower = trimmed.toLowerCase();
      if (seen.has(lower)) continue;
      seen.add(lower);
      result.push(trimmed);
    }

    return result;
  }

  private normalizeOptionalText(
    value: string,
  ): string | null {
    const normalized = value.trim();

    return normalized.length > 0
      ? normalized
      : null;
  }
}