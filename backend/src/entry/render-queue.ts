import { Logger } from '@nestjs/common';
import { DataSource, EntityManager, In } from 'typeorm';
import { RenderJobEntity } from '../database/entities';

type Execute = (manager: EntityManager, job: RenderJobEntity) => Promise<void>;

export class RenderQueue {
  private readonly logger = new Logger(RenderQueue.name);
  private readonly active = new Set<Promise<void>>();
  private timer?: NodeJS.Timeout;
  private closing = false;
  private concurrency = 1;

  constructor(private readonly db: DataSource, private readonly execute: Execute) {}

  start(concurrency: number) {
    if (!Number.isInteger(concurrency) || concurrency < 1 || concurrency > 6) {
      throw new Error('RENDER_CONCURRENCY must be an integer from 1 to 6');
    }
    this.concurrency = concurrency;
    this.timer = setInterval(() => this.wake(), 3000);
    this.wake();
  }

  wake() {
    if (this.closing || !this.timer) return;
    while (this.active.size < this.concurrency) {
      const task = this.drain().catch(err => this.logger.error(err))
        .finally(() => this.active.delete(task));
      this.active.add(task);
    }
  }

  async stop() {
    this.closing = true;
    clearInterval(this.timer);
    await Promise.all(this.active);
  }

  private async drain() {
    while (!this.closing && await this.takeOne()) {
      // Check for queued work immediately after each completed job.
    }
  }

  private async takeOne() {
    const runner = this.db.createQueryRunner();
    try {
      await runner.connect();
      // A lost session releases its locks. Reclaim interrupted running jobs
      // alongside queued jobs, skipping entries still owned by other workers.
      for (let skip = 0; !this.closing; skip += 32) {
        const candidates = await runner.manager.find(RenderJobEntity, {
          select: { id: true, entry_id: true },
          where: { status: In(['queued', 'running']) },
          order: { created_at: 'ASC', id: 'ASC' }, skip, take: 32,
        });
        for (const candidate of candidates) {
          if (this.closing) return false;
          const [lock] = await runner.query(
            "SELECT GET_LOCK(SHA2(CONCAT(DATABASE(), ':render:', ?), 256), 0) AS acquired",
            [candidate.entry_id],
          );
          if (Number(lock.acquired) !== 1) continue;
          try {
            // The previous owner may have finished between selection and lock.
            const job = await runner.manager.findOneBy(RenderJobEntity, {
              id: candidate.id, status: In(['queued', 'running']),
            });
            if (!job || this.closing) continue;
            await this.execute(runner.manager, job);
            return true;
          } finally {
            await runner.query("SELECT RELEASE_LOCK(SHA2(CONCAT(DATABASE(), ':render:', ?), 256))",
              [candidate.entry_id]);
          }
        }
        if (candidates.length < 32) break;
      }
      return false;
    } finally {
      await runner.release();
    }
  }
}
