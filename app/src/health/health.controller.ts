import { Controller, Get } from '@nestjs/common';
import { DatabaseService } from '../database/database.service';
import { CacheService } from '../cache/cache.service';

@Controller('health')
export class HealthController {
  constructor(
    private readonly database: DatabaseService,
    private readonly cache: CacheService,
  ) {}

  @Get()
  async check() {
    const db = await this.database.checkConnection();
    const redis = await this.cache.checkConnection();

    const isHealthy = db.status === 'ok' && redis.status === 'ok';

    return {
      status: isHealthy ? 'healthy' : 'unhealthy',
      timestamp: new Date().toISOString(),
      services: {
        database: db,
        cache: redis,
      },
    };
  }
}
