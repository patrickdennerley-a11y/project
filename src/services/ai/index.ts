import { callOpenAI } from './openai';
import { callAnthropic } from './anthropic';
import { callGemini } from './gemini';
import { callPerplexity } from './perplexity';
import { callDeepSeek } from './deepseek';
import type { AIResponse, APIKeys, AIModelKey, AICallConfig } from '../../types';

// AI model configurations
export const AI_MODELS: Record<AIModelKey, AICallConfig> = {
  openai: {
    model: 'openai',
    displayName: 'OpenAI GPT-4o',
    apiKeyField: 'openai',
    call: callOpenAI,
  },
  anthropic: {
    model: 'anthropic',
    displayName: 'Claude Sonnet 4',
    apiKeyField: 'anthropic',
    call: callAnthropic,
  },
  gemini: {
    model: 'gemini',
    displayName: 'Google Gemini',
    apiKeyField: 'gemini',
    call: callGemini,
  },
  perplexity: {
    model: 'perplexity',
    displayName: 'Perplexity',
    apiKeyField: 'perplexity',
    call: callPerplexity,
  },
  deepseek: {
    model: 'deepseek',
    displayName: 'DeepSeek',
    apiKeyField: 'deepseek',
    call: callDeepSeek,
  },
  flexible: {
    model: 'flexible',
    displayName: 'Flexible Slot',
    apiKeyField: 'flexible',
    call: async () => {
      throw new Error('Flexible slot not configured');
    },
  },
};

export type ModelStatusCallback = (model: AIModelKey, status: 'loading' | 'complete' | 'error') => void;

/**
 * Run parallel AI calls to all configured models
 * Uses Promise.allSettled for graceful partial failure handling
 */
export async function runParallelAICalls(
  prompt: string,
  apiKeys: APIKeys,
  proxyUrl: string,
  onStatusChange?: ModelStatusCallback
): Promise<AIResponse[]> {
  const models = Object.entries(AI_MODELS).filter(([key]) => key !== 'flexible');

  const promises = models.map(async ([key, config]): Promise<AIResponse> => {
    const modelKey = key as AIModelKey;
    const apiKey = apiKeys[config.apiKeyField];

    if (!apiKey) {
      return {
        model: config.displayName,
        content: '',
        responseTime: 0,
        error: 'API key not configured',
      };
    }

    onStatusChange?.(modelKey, 'loading');
    const startTime = Date.now();

    try {
      const content = await config.call(prompt, apiKey, proxyUrl);
      const responseTime = Date.now() - startTime;
      onStatusChange?.(modelKey, 'complete');

      return {
        model: config.displayName,
        content,
        responseTime,
      };
    } catch (error) {
      const responseTime = Date.now() - startTime;
      onStatusChange?.(modelKey, 'error');

      return {
        model: config.displayName,
        content: '',
        responseTime,
        error: error instanceof Error ? error.message : 'Unknown error',
      };
    }
  });

  const results = await Promise.allSettled(promises);

  return results.map((result, index) => {
    if (result.status === 'fulfilled') {
      return result.value;
    }
    return {
      model: models[index][1].displayName,
      content: '',
      responseTime: 0,
      error: result.reason?.message || 'Promise rejected',
    };
  });
}

export { callOpenAI, callAnthropic, callGemini, callPerplexity, callDeepSeek };
