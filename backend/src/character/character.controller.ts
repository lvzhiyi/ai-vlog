import { Body, Controller, Delete, Get, HttpCode, Param, Patch, Post, Put, Req, Res } from '@nestjs/common';
import type { Request, Response } from 'express';
import { CharacterService } from './character.service';

@Controller('characters')
export class CharacterController {
  constructor(private readonly characters: CharacterService) {}

  @Get('archetypes')
  archetypes() { return this.characters.archetypes(); }

  @Post('persona-suggest')
  @HttpCode(200)
  suggest(@Body() body: unknown) { return this.characters.suggest(body); }

  @Get()
  list() { return this.characters.list(); }

  @Post()
  create(@Body() body: unknown) { return this.characters.create(body); }

  @Get(':id')
  get(@Param('id') id: string) { return this.characters.get(id); }

  @Get(':id/assets/:filename')
  async asset(@Param('id') id: string, @Param('filename') filename: string, @Res() res: Response) {
    const file = await this.characters.assetPath(id, filename);
    res.type(file.mime).set('Cache-Control', 'private, max-age=86400').sendFile(file.path, { dotfiles: 'allow' });
  }

  @Put(':id/avatar')
  avatar(@Param('id') id: string, @Req() req: Request) { return this.characters.upload(id, 'avatar', req); }

  @Put(':id/scenes/:sceneId/image')
  scene(@Param('id') id: string, @Param('sceneId') sceneId: string, @Req() req: Request) {
    return this.characters.upload(id, 'scene', req, sceneId);
  }

  @Put(':id/pet/image')
  pet(@Param('id') id: string, @Req() req: Request) { return this.characters.upload(id, 'pet', req); }

  @Post(':id/wardrobe')
  addWardrobe(@Param('id') id: string, @Body() body: unknown) { return this.characters.addWardrobe(id, body); }

  @Put(':id/wardrobe/:itemId/image')
  wardrobeImage(@Param('id') id: string, @Param('itemId') itemId: string, @Req() req: Request) {
    return this.characters.upload(id, 'wardrobe', req, itemId);
  }

  @Delete(':id/wardrobe/:itemId')
  removeWardrobe(@Param('id') id: string, @Param('itemId') itemId: string) {
    return this.characters.removeWardrobe(id, itemId);
  }

  @Post(':id/weather/sync')
  @HttpCode(200)
  weather(@Param('id') id: string) { return this.characters.weather(id); }

  @Patch(':id/continuity')
  continuity(@Param('id') id: string, @Body() body: unknown) { return this.characters.continuity(id, body); }

  @Patch(':id/profile')
  profile(@Param('id') id: string, @Body() body: unknown) { return this.characters.profile(id, body); }

  @Post(':id/expressions/generate')
  @HttpCode(202)
  generate(@Param('id') id: string, @Body() body: unknown) { return this.characters.generate(id, body); }

  @Get(':id/asset-jobs')
  jobs(@Param('id') id: string) { return this.characters.jobs(id); }

  @Get(':id/asset-jobs/:jobId')
  job(@Param('id') id: string, @Param('jobId') jobId: string) { return this.characters.job(id, jobId); }

  @Put(':id/voice-ref')
  voiceReference(@Param('id') id: string, @Req() req: Request) { return this.characters.upload(id, 'voice_ref', req); }
}
