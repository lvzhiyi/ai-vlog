import { MigrationInterface, QueryRunner } from 'typeorm';

export class RenderQueueIndex1780000000003 implements MigrationInterface {
  async up(runner: QueryRunner) {
    const table = await runner.getTable('render_jobs');
    if (!table?.indices.some(index => index.name === 'idx_render_queue')) {
      await runner.query('CREATE INDEX idx_render_queue ON render_jobs (status, created_at, id, entry_id)');
    }
  }

  async down(runner: QueryRunner) {
    await runner.query('DROP INDEX idx_render_queue ON render_jobs');
  }
}
