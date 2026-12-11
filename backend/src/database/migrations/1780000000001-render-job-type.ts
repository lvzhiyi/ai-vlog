import { MigrationInterface, QueryRunner } from 'typeorm';

export class RenderJobType1780000000001 implements MigrationInterface {
  async up(runner: QueryRunner) {
    if (!await runner.hasColumn('render_jobs', 'job_type')) {
      await runner.query('ALTER TABLE render_jobs ADD job_type VARCHAR(16) NULL');
    }
  }

  async down(runner: QueryRunner) {
    await runner.dropColumn('render_jobs', 'job_type');
  }
}
