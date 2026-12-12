import { Column, Entity } from 'typeorm';
import { RecordEntity } from '../../database/record.entity';

@Entity('render_jobs')
export class RenderJobEntity extends RecordEntity {
  @Column({ type: 'varchar', length: 64 })
  entry_id!: string;

  @Column({ type: 'varchar', length: 32 })
  backend!: string;

  @Column({ type: 'varchar', length: 32 })
  status!: string;

  @Column({ type: 'varchar', length: 16, nullable: true })
  job_type!: 'render' | 'keyframes' | null;

  @Column({ type: 'varchar', length: 36, nullable: true })
  request_id!: string | null;

  @Column({ type: 'int' })
  progress!: number;

  @Column({ type: 'varchar', length: 255 })
  stage_message!: string;

  @Column({ type: 'varchar', length: 512, nullable: true })
  output_video_url!: string | null;

  @Column({ type: 'text', nullable: true })
  error_message!: string | null;
}
