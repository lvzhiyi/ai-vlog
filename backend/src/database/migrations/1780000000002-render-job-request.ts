import { MigrationInterface, QueryRunner } from 'typeorm';

export class RenderJobRequest1780000000002 implements MigrationInterface {
  async up(runner: QueryRunner) {
    if (!await runner.hasColumn('render_jobs', 'request_id')) {
      await runner.query(`ALTER TABLE render_jobs
        ADD request_id VARCHAR(36) NULL,
        ADD UNIQUE INDEX uq_render_request (entry_id, job_type, request_id)`);
    }
  }

  async down(runner: QueryRunner) {
    await runner.query('ALTER TABLE render_jobs DROP INDEX uq_render_request, DROP COLUMN request_id');
  }
}
