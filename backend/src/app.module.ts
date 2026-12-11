import { Module } from '@nestjs/common';
import { TypeOrmModule } from '@nestjs/typeorm';
import { databaseConfig } from './config/database.config';
import { initializeDatabase } from './database/initialize';
import { CoreModule } from './core/core.module';
import { HealthController } from './core/health/health.controller';
import { CharacterModule } from './character/character.module';
import { EntryModule } from './entry/entry.module';
import { AssetModule } from './asset/asset.module';
import { VoiceModule } from './voice/voice.module';

@Module({
  imports: [
    TypeOrmModule.forRootAsync({ useFactory: databaseConfig, dataSourceFactory: initializeDatabase }),
    CoreModule, CharacterModule, EntryModule, AssetModule, VoiceModule,
  ],
  controllers: [HealthController],
})
export class AppModule {}
