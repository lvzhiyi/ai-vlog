import { Injectable, UnprocessableEntityException } from '@nestjs/common';
import { PythonWorkerService } from '../core/python-worker.service';

type Collection = 'character-refs' | 'outfits';
type Query = Record<string, unknown>;

function stringParam(value: unknown, name: string, fallback: string): string {
  if (value === undefined) return fallback;
  if (typeof value === 'string') return value;
  throw new UnprocessableEntityException(`Invalid ${name}`);
}

function pageNumber(value: unknown, name: string, fallback: number, min: number, max = Number.MAX_SAFE_INTEGER) {
  const raw = stringParam(value, name, String(fallback)).trim();
  const number = Number(raw);
  if (!/^[+-]?\d+(?:\.0+)?$/.test(raw) || !Number.isSafeInteger(number) || number < min || number > max) {
    throw new UnprocessableEntityException(`Invalid ${name}`);
  }
  return number;
}

@Injectable()
export class AssetService {
  constructor(private readonly worker: PythonWorkerService) {}

  list(collection: Collection, query: Query) {
    return this.worker.run('media.list_assets', {
      collection,
      category: stringParam(query.category, 'category', ''),
      q: stringParam(query.q, 'q', ''),
      offset: pageNumber(query.offset, 'offset', 0, 0),
      limit: pageNumber(query.limit, 'limit', 36, 1, 100),
    });
  }

  file(collection: Collection, query: Query) {
    const thumb = stringParam(query.thumb, 'thumb', 'false').toLowerCase();
    const truthy = ['1', 'true', 't', 'yes', 'y', 'on'];
    if (!truthy.includes(thumb) && !['0', 'false', 'f', 'no', 'n', 'off'].includes(thumb)) {
      throw new UnprocessableEntityException('Invalid thumb');
    }
    return this.worker.run<{ path: string; mime: string }>('media.asset_file', {
      collection, id: stringParam(query.id, 'id', ''), thumb: truthy.includes(thumb),
    });
  }
}
