import { HttpException, Injectable, InternalServerErrorException, Logger } from '@nestjs/common';
import type { CostEvent } from '../entry/render-usage';
import { spawn } from 'node:child_process';
import { existsSync } from 'node:fs';
import { createInterface } from 'node:readline';
import { resolve } from 'node:path';

@Injectable()
export class PythonWorkerService {
  private readonly logger = new Logger(PythonWorkerService.name);

  run<T>(operation: string, payload: object, onProgress?: (progress: number, message: string) => Promise<void>,
         onCost?: (event: CostEvent) => Promise<void>): Promise<T> {
    const localPython = resolve('.venv/bin/python');
    const python = process.env.PYTHON_BIN || (existsSync(localPython) ? localPython : 'python3');
    return new Promise((accept, reject) => {
      const child = spawn(python, ['workers/run.py', operation], {
        timeout: Number(process.env.WORKER_TIMEOUT_MS || 900000),
        killSignal: 'SIGKILL',
      });
      const output: Buffer[] = [];
      let diagnostics = '';
      child.stdout.on('data', chunk => output.push(chunk));
      let progressWrites = Promise.resolve();
      let progressError: unknown;
      createInterface({ input: child.stderr }).on('line', line => {
        if (onCost && line.startsWith('@@cost ')) {
          progressWrites = progressWrites.then(() => onCost(JSON.parse(line.slice(7))))
            .catch(error => { progressError = error; });
        } else if (onProgress && line.startsWith('@@progress ')) {
          try {
            const update = JSON.parse(line.slice(11));
            progressWrites = progressWrites.then(() => onProgress(update.progress, update.message))
              .catch(error => { progressError = error; });
          } catch { /* Ignore malformed progress events. */ }
        } else diagnostics = (diagnostics + line + '\n').slice(-3000);
      });
      child.once('error', reject);
      child.stdin.on('error', reject);
      child.once('close', async code => {
        await progressWrites;
        if (progressError) return reject(progressError);
        try {
          if (code !== 0) throw new Error('Worker exited with code ' + code);
          const result = JSON.parse(Buffer.concat(output).toString('utf8'));
          if (result.status) {
            if (result.status >= 500) this.logger.error(operation + ': ' + diagnostics);
            reject(new HttpException({ detail: result.detail }, result.status));
          } else accept(result.result as T);
        } catch {
          this.logger.error(operation + ': ' + diagnostics);
          reject(new InternalServerErrorException('生成服务不可用'));
        }
      });
      child.stdin.end(JSON.stringify(payload));
    });
  }
}
