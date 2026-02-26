import { Module } from '@nestjs/common';
import { HealthController } from './health/health.controller';
import { DatabaseService } from './database/database.service';
import { CacheService } from './cache/cache.service';

@Module({
  imports: [],
  controllers: [HealthController],
  providers: [DatabaseService, CacheService],
})
export class AppModule {}
