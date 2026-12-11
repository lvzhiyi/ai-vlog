import { Column, Entity } from 'typeorm';
import { RecordEntity } from '../../database/record.entity';

@Entity('character_asset_jobs')
export class CharacterAssetJobEntity extends RecordEntity {
  @Column({ type: 'varchar', length: 64 })
  character_id!: string;

  @Column({ type: 'varchar', length: 32 })
  job_type!: string;

  @Column({ type: 'json' })
  target_keys_json!: string[];

  @Column({ type: 'varchar', length: 32 })
  backend!: string;

  @Column({ type: 'varchar', length: 32 })
  status!: string;

  @Column({ type: 'int' })
  progress!: number;

  @Column({ type: 'varchar', length: 255 })
  stage_message!: string;

  @Column({ type: 'json' })
  result_json!: Record<string, any>;

  @Column({ type: 'text', nullable: true })
  error_message!: string | null;
}
