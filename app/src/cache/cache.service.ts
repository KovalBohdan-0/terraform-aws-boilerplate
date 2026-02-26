import { Injectable, Logger } from '@nestjs/common';
import Redis from 'ioredis';

@Injectable()
export class CacheService {
  private readonly logger = new Logger(CacheService.name);
  private redis: Redis;

  constructor() {
    this.redis = new Redis({
      host: process.env.REDIS_HOST,
      port: Number(process.env.REDIS_PORT || 6379),
      retryStrategy: (times) => {
        const delay = Math.min(times * 50, 2000);
        return delay;
      },
    });
  }

  async checkConnection(): Promise<{
    status: string;
    message: string;
    timestamp: string;
  }> {
    try {
      const pong = await this.redis.ping();
      if (pong === 'PONG') {
        this.logger.log('✅ Redis connection OK');
        return {
          status: 'ok',
          message: `Redis @ ${process.env.REDIS_HOST}:${process.env.REDIS_PORT}`,
          timestamp: new Date().toISOString(),
        };
      } else {
        throw new Error('Unexpected Redis response');
      }
    } catch (error) {
      const errorMessage = error instanceof Error ? error.message : String(error);
      this.logger.error('❌ Redis connection failed:', errorMessage);
      return {
        status: 'error',
        message: errorMessage,
        timestamp: new Date().toISOString(),
      };
    }
  }
}
