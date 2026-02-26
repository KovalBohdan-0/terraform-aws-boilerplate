import { Injectable, Logger } from '@nestjs/common';
import { Client } from 'pg';

@Injectable()
export class DatabaseService {
  private readonly logger = new Logger(DatabaseService.name);

  async checkConnection(): Promise<{
    status: string;
    message: string;
    timestamp: string;
  }> {
    const client = new Client({
      host: process.env.DATABASE_HOST,
      port: Number(process.env.DATABASE_PORT || 5432),
      user: process.env.DATABASE_USER,
      password: process.env.DATABASE_PASSWORD,
      database: process.env.DATABASE_NAME,
      // AWS RDS requires SSL connections
      ssl: {
        rejectUnauthorized: false,
      } as any,
    });

    try {
      await client.connect();
      const result = await client.query('SELECT NOW() as current_time');
      const timestamp = result.rows[0].current_time;
      await client.end();

      this.logger.log('✅ Database connection OK');
      return {
        status: 'ok',
        message: `PostgreSQL @ ${process.env.DATABASE_HOST}:${process.env.DATABASE_PORT}`,
        timestamp,
      };
    } catch (error) {
      const errorMessage = error instanceof Error ? error.message : String(error);
      this.logger.error('❌ Database connection failed:', errorMessage);
      return {
        status: 'error',
        message: errorMessage,
        timestamp: new Date().toISOString(),
      };
    } finally {
      try {
        await client.end();
      } catch {
        // Ignore errors on client end
      }
    }
  }
}
