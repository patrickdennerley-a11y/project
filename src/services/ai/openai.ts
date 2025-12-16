import { fetchWithTimeout } from '../fetchWithTimeout';
import { parseOpenAIResponse } from './parsers';

export async function callOpenAI(
  prompt: string,
  apiKey: string,
  proxyUrl: string
): Promise<string> {
  const response = await fetchWithTimeout(
    `${proxyUrl}/api/openai`,
    {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        apiKey,
        model: 'gpt-4o',
        messages: [{ role: 'user', content: prompt }],
      }),
    },
    30000
  );

  if (!response.ok) {
    const errorData = await response.json().catch(() => ({}));
    throw new Error(errorData.message || `OpenAI API error: ${response.status}`);
  }

  const data = await response.json();
  const content = parseOpenAIResponse(data);

  if (!content) {
    throw new Error('Empty response from OpenAI');
  }

  return content;
}
