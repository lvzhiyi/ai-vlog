import 'reflect-metadata';
import { NestFactory } from '@nestjs/core';
import { AppModule } from './app.module';

async function bootstrap() {
  process.env.RENDER_MODE = 'worker';
  const worker = await NestFactory.createApplicationContext(AppModule);
  worker.enableShutdownHooks();
}
void bootstrap();
