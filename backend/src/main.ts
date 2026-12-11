import 'reflect-metadata';
import { ArgumentsHost, Catch, ExceptionFilter, HttpException, ValidationPipe } from '@nestjs/common';
import { NestFactory } from '@nestjs/core';
import type { NestExpressApplication } from '@nestjs/platform-express';
import { AppModule } from './app.module';

@Catch(HttpException)
class ApiErrorFilter implements ExceptionFilter {
  catch(error: HttpException, host: ArgumentsHost) {
    const body = error.getResponse();
    const detail = typeof body === 'object' ? (body as { detail?: unknown; message?: unknown }).detail
      ?? (body as { message?: unknown }).message : body;
    host.switchToHttp().getResponse().status(error.getStatus()).json({ detail });
  }
}

async function bootstrap() {
  const app = await NestFactory.create<NestExpressApplication>(AppModule);
  const prefix = (process.env.API_V1_PREFIX || '/api/v1').replace(/^\/+|\/+$/g, '');
  process.env.API_V1_PREFIX = '/' + prefix;
  app.setGlobalPrefix(prefix, { exclude: ['health', prefix + '/health'] });
  app.useBodyParser('json', { limit: '32mb' });
  app.enableCors();
  app.useGlobalFilters(new ApiErrorFilter());
  app.useGlobalPipes(new ValidationPipe({ transform: true, whitelist: true, errorHttpStatusCode: 422 }));
  app.enableShutdownHooks();
  await app.listen(Number(process.env.PORT || 8000), process.env.API_HOST || '0.0.0.0');
}
void bootstrap();
