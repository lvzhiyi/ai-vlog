import { Global, Module } from '@nestjs/common';
import { RedisService } from './redis.service';
import { PythonWorkerService } from './python-worker.service';

@Global()
@Module({
  providers: [RedisService, PythonWorkerService],
  exports: [RedisService, PythonWorkerService],
})
export class CoreModule {}
