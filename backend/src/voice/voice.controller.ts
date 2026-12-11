import { Body, Controller, Get, HttpCode, Param, Post, Query, Res } from '@nestjs/common';
import type { Response } from 'express';
import { VoiceService } from './voice.service';

@Controller('voices')
export class VoiceController {
  constructor(private readonly voices: VoiceService) {}

  @Get()
  catalog(@Query('archetype') archetype?: string) {
    return this.voices.catalog(archetype);
  }

  @Post('preview')
  @HttpCode(200)
  preview(@Body() request: unknown) {
    return this.voices.preview(request);
  }

  @Get('previews/:filename')
  async file(@Param('filename') filename: string, @Res() res: Response) {
    const path = await this.voices.file(filename);
    res.type('audio/wav').set('Cache-Control', 'private, max-age=3600')
      .sendFile(path, { dotfiles: 'allow' });
  }
}
