import { Column, Entity } from 'typeorm';
import { RecordEntity } from '../../database/record.entity';

@Entity('characters')
export class CharacterEntity extends RecordEntity {
  @Column({ type: 'varchar', length: 120 })
  name!: string;

  @Column({ type: 'varchar', length: 120 })
  city!: string;

  @Column({ type: 'varchar', length: 512, nullable: true })
  avatar_url!: string | null;

  @Column({ type: 'varchar', length: 120 })
  voice_id!: string;

  @Column({ type: 'int' })
  diary_version!: number;

  @Column({ type: 'json' })
  continuity_state_json!: Record<string, any>;
}
