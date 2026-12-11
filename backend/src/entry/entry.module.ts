import { Module } from '@nestjs/common';
import { TypeOrmModule } from '@nestjs/typeorm';
import { CharacterEntity, DiaryEntryEntity, RenderJobEntity } from '../database/entities';
import { EntryController } from './entry.controller';
import { EntryService } from './entry.service';

@Module({
  imports: [TypeOrmModule.forFeature([CharacterEntity, DiaryEntryEntity, RenderJobEntity])],
  providers: [EntryService],
  controllers: [EntryController],
})
export class EntryModule {}
