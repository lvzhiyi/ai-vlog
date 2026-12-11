import { Controller, Get, Query, Res } from '@nestjs/common';
import type { Response } from 'express';
import { AssetService } from './asset.service';

@Controller('assets')
export class AssetController {
  constructor(private readonly assets: AssetService) {}

  @Get('character-refs')
  listReferences(@Query() query: Record<string, unknown>) {
    return this.assets.list('character-refs', query);
  }

  @Get('outfits')
  listOutfits(@Query() query: Record<string, unknown>) {
    return this.assets.list('outfits', query);
  }

  @Get('character-refs/image')
  async referenceImage(@Query() query: Record<string, unknown>, @Res() res: Response) {
    this.sendImage(await this.assets.file('character-refs', query), res);
  }

  @Get('outfits/image')
  async outfitImage(@Query() query: Record<string, unknown>, @Res() res: Response) {
    this.sendImage(await this.assets.file('outfits', query), res);
  }

  private sendImage(file: { path: string; mime: string }, res: Response) {
    res.type(file.mime).set('Cache-Control', 'private, max-age=86400')
      .sendFile(file.path, { dotfiles: 'allow' });
  }
}
