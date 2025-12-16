import { callAnthropic } from './ai/anthropic';
import { parseVariations } from '../utils/parseVariations';
import { generateSynthesisPrompt } from '../utils/prompts';
import type { AIResponse, IterationMode } from '../types';

/**
 * Synthesize responses from multiple AI models using Claude Opus 4.5
 * Returns 2-3 polished variations
 */
export async function synthesizeResponses(
  originalPrompt: string,
  aiResponses: AIResponse[],
  mode: IterationMode,
  apiKey: string,
  proxyUrl: string,
  previousVariation?: string
): Promise<string[]> {
  // Filter to only successful responses
  const successfulResponses = aiResponses.filter((r) => r.content && !r.error);

  if (successfulResponses.length === 0) {
    throw new Error('No successful AI responses to synthesize');
  }

  // Generate the synthesis prompt
  const synthesisPrompt = generateSynthesisPrompt(
    originalPrompt,
    aiResponses,
    mode,
    previousVariation
  );

  // Call Opus 4.5 for synthesis (useOpus = true)
  const synthesizedContent = await callAnthropic(synthesisPrompt, apiKey, proxyUrl, true);

  // Parse into variations
  const variations = parseVariations(synthesizedContent);

  if (variations.length === 0) {
    // Fallback: return the raw synthesis as a single variation
    return [synthesizedContent];
  }

  return variations;
}

export default synthesizeResponses;
