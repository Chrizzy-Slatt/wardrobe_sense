import { Module } from '@nestjs/common';

import { AuthModule } from './auth/auth.module.js';
import { AppConfigModule } from './config/config.module.js';
import { DatabaseModule } from './database/database.module.js';
import { HealthModule } from './health/health.module.js';
import { OutfitsModule } from './outfits/outfits.module.js';
import { RecommendationsModule } from './recommendations/recommendations.module.js';
import { RedisModule } from './redis/redis.module.js';
import { StorageModule } from './storage/storage.module.js';
import { UsersModule } from './users/users.module.js';
import { WardrobeModule } from './wardrobe/wardrobe.module.js';
import { AiModule } from './ai/ai.module.js';
import { CatalogModule } from './catalog/catalog.module.js';
import { WishlistModule } from './wishlist/wishlist.module.js';

@Module({
  imports: [
    AppConfigModule,
    AuthModule,
    DatabaseModule,
    RedisModule,
    HealthModule,
    RecommendationsModule,
    OutfitsModule,
    StorageModule,
    UsersModule,
    WardrobeModule,
    AiModule,
    CatalogModule,
    WishlistModule,
  ],
})
export class AppModule {}