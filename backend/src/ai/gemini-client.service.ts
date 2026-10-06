import { Injectable, Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { GoogleGenAI } from '@google/genai';

@Injectable()
export class GeminiClientService {
  private readonly logger = new Logger(GeminiClientService.name);
  private client: GoogleGenAI | null = null;
  private readonly modelName: string;

  constructor(private readonly configService: ConfigService) {
    const apiKey = this.configService.get<string>('GEMINI_API_KEY')?.trim();
    this.modelName =
      this.configService.get<string>('GEMINI_MODEL')?.trim() ||
      'gemini-2.5-flash';

    if (apiKey && apiKey.length > 0 && apiKey !== 'your_gemini_api_key_here') {
      try {
        this.client = new GoogleGenAI({ apiKey });
        this.logger.log(`Gemini client initialized with model: ${this.modelName}`);
      } catch (err) {
        this.logger.error('Failed to initialize Gemini client', err);
      }
    } else {
      this.logger.warn(
        'GEMINI_API_KEY is not configured. Running in offline heuristic mode.',
      );
    }
  }

  get isConfigured(): boolean {
    return this.client !== null;
  }

  get model(): string {
    return this.modelName;
  }

  get genAi(): GoogleGenAI | null {
    return this.client;
  }
}

