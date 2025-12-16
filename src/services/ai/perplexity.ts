import { fetchWithTimeout } from '../fetchWithTimeout';
import { parsePerplexityResponse } from './parsers';

export async function callPerplexity(
  prompt: string,
  apiKey: string,
  proxyUrl: string
): Promise<string> {
  const response = await fetchWithTimeout(
    `${proxyUrl}/api/perplexity`,
    {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        apiKey,
        model: 'llama-3.1-sonar-large-128k-online',
        messages: [{ role: 'user', content: prompt }],
      }),
    },
    30000
  );

  if (!response.ok) {
    const errorData = await response.json().catch(() => ({}));
    throw new Error(errorData.message || `Perplexity API error: ${response.status}`);
  }

  const data = await response.json();
  const content = parsePerplexityResponse(data);

  if (!content) {
    throw new Error('Empty response from Perplexity');
  }

  return content;
}
