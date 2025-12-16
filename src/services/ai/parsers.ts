/**
 * Response parsers for different AI providers
 * Each parser safely extracts content from the provider's response format
 */

// eslint-disable-next-line @typescript-eslint/no-explicit-any
export function parseOpenAIResponse(data: any): string {
  try {
    return data?.choices?.[0]?.message?.content ?? '';
  } catch {
    return '';
  }
}

// eslint-disable-next-line @typescript-eslint/no-explicit-any
export function parseAnthropicResponse(data: any): string {
  try {
    return data?.content?.[0]?.text ?? '';
  } catch {
    return '';
  }
}

// eslint-disable-next-line @typescript-eslint/no-explicit-any
export function parseGeminiResponse(data: any): string {
  try {
    return data?.candidates?.[0]?.content?.parts?.[0]?.text ?? '';
  } catch {
    return '';
  }
}

// eslint-disable-next-line @typescript-eslint/no-explicit-any
export function parsePerplexityResponse(data: any): string {
  try {
    return data?.choices?.[0]?.message?.content ?? '';
  } catch {
    return '';
  }
}

// eslint-disable-next-line @typescript-eslint/no-explicit-any
export function parseDeepSeekResponse(data: any): string {
  try {
    return data?.choices?.[0]?.message?.content ?? '';
  } catch {
    return '';
  }
}
