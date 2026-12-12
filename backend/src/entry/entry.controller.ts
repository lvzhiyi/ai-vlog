import { Body, Controller, Get, HttpCode, Param, Post, Put, Res } from '@nestjs/common';
import type { Response } from 'express';
import { CommitDto, DraftDto, RenderDto, UpdateEntryDto } from './entry.dto';
import { EntryService } from './entry.service';

@Controller()
export class EntryController {
  constructor(private readonly entries: EntryService) {}

  @Get('characters/:characterId/entries')
  list(@Param('characterId') characterId: string) {
    return this.entries.list(characterId);
  }

  @Post('characters/:characterId/entries/draft')
  draft(@Param('characterId') characterId: string, @Body() dto: DraftDto) {
    return this.entries.draft(characterId, dto);
  }

  @Get('entries/:id')
  get(@Param('id') id: string) {
    return this.entries.get(id);
  }

  @Put('entries/:id')
  edit(@Param('id') id: string, @Body() dto: UpdateEntryDto) {
    return this.entries.edit(id, dto);
  }

  @Post('entries/:id/keyframes')
  @HttpCode(202)
  keyframes(@Param('id') id: string, @Body() dto: RenderDto) {
    return this.entries.enqueue(id, 'keyframes', dto);
  }

  @Post('entries/:id/render')
  @HttpCode(202)
  render(@Param('id') id: string, @Body() dto: RenderDto) {
    return this.entries.enqueue(id, 'render', dto);
  }

  @Post('entries/:id/commit')
  @HttpCode(200)
  commit(@Param('id') id: string, @Body() dto: CommitDto) {
    return this.entries.commit(id, dto?.expected_diary_version);
  }

  @Get('characters/:characterId/quota')
  quota(@Param('characterId') id: string) {
    return this.entries.quota(id);
  }

  @Get('jobs/:id')
  job(@Param('id') id: string) {
    return this.entries.job(id);
  }

  @Get('entries/:id/preview.mp4')
  async video(@Param('id') id: string, @Res() res: Response) {
    res.sendFile(await this.entries.media(id), { headers: { 'Cache-Control': 'no-cache' } });
  }

  @Get('entries/:id/keyframes/:index.png')
  async frame(@Param('id') id: string, @Param('index') index: string, @Res() res: Response) {
    res.sendFile(await this.entries.media(id, index), { headers: { 'Cache-Control': 'no-cache' } });
  }
}
