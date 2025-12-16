import { fetchWithTimeout } from '../fetchWithTimeout';
import { parseGeminiResponse } from './parsers';

export async function callGemini(
  prompt: string,
  apiKey: string,
  proxyUrl: string
): Promise<string> {
  const response = await fetchWithTimeout(
    `${proxyUrl}/api/gemini`,
    {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        apiKey,
        model: 'gemini-2.0-flash',
        contents: [{ parts: [{ text: prompt }] }],
      }),
    },
    30000
  );

  if (!response.ok) {
    const errorData = await response.json().catch(() => ({}));
    throw new Error(errorData.message || `Gemini API error: ${response.status}`);
  }

  const data = await response.json();
  const content = parseGeminiResponse(data);

  if (!content) {
    throw new Error('Empty response from Gemini');
  }

  return content;
}
