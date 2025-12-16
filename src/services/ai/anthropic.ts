import { fetchWithTimeout } from '../fetchWithTimeout';
import { parseAnthropicResponse } from './parsers';

export async function callAnthropic(
  prompt: string,
  apiKey: string,
  proxyUrl: string,
  useOpus: boolean = false
): Promise<string> {
  const model = useOpus ? 'claude-opus-4-5-20250101' : 'claude-sonnet-4-20250514';

  const response = await fetchWithTimeout(
    `${proxyUrl}/api/anthropic`,
    {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        apiKey,
        model,
        max_tokens: 4096,
        messages: [{ role: 'user', content: prompt }],
      }),
    },
    60000 // Longer timeout for Opus
  );

  if (!response.ok) {
    const errorData = await response.json().catch(() => ({}));
    throw new Error(errorData.message || `Anthropic API error: ${response.status}`);
  }

  const data = await response.json();
  const content = parseAnthropicResponse(data);

  if (!content) {
    throw new Error('Empty response from Anthropic');
  }

  return content;
}
