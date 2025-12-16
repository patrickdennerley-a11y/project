import express from 'express';
import cors from 'cors';

const app = express();
const PORT = process.env.PORT || 3001;

// Enable CORS for all origins (configure for production)
app.use(cors({
  origin: true,
  credentials: true,
}));

app.use(express.json({ limit: '10mb' }));

// Health check endpoint
app.get('/health', (req, res) => {
  res.json({ status: 'ok', timestamp: new Date().toISOString() });
});

// Generic proxy handler
async function proxyRequest(targetUrl, headers, body, res) {
  try {
    const response = await fetch(targetUrl, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        ...headers,
      },
      body: JSON.stringify(body),
    });

    const data = await response.json();

    if (!response.ok) {
      return res.status(response.status).json({
        error: true,
        message: data.error?.message || data.message || 'API request failed',
        details: data,
      });
    }

    res.json(data);
  } catch (error) {
    console.error('Proxy error:', error);
    res.status(500).json({
      error: true,
      message: error.message || 'Proxy request failed',
    });
  }
}

// OpenAI proxy
app.post('/api/openai', async (req, res) => {
  const { apiKey, ...body } = req.body;

  if (!apiKey) {
    return res.status(400).json({ error: true, message: 'API key is required' });
  }

  await proxyRequest(
    'https://api.openai.com/v1/chat/completions',
    { 'Authorization': `Bearer ${apiKey}` },
    body,
    res
  );
});

// Anthropic proxy
app.post('/api/anthropic', async (req, res) => {
  const { apiKey, ...body } = req.body;

  if (!apiKey) {
    return res.status(400).json({ error: true, message: 'API key is required' });
  }

  await proxyRequest(
    'https://api.anthropic.com/v1/messages',
    {
      'x-api-key': apiKey,
      'anthropic-version': '2023-06-01',
    },
    body,
    res
  );
});

// Gemini proxy (optional, as Gemini supports direct browser requests)
app.post('/api/gemini', async (req, res) => {
  const { apiKey, model, ...body } = req.body;

  if (!apiKey) {
    return res.status(400).json({ error: true, message: 'API key is required' });
  }

  const modelName = model || 'gemini-2.0-flash';
  const url = `https://generativelanguage.googleapis.com/v1beta/models/${modelName}:generateContent?key=${apiKey}`;

  try {
    const response = await fetch(url, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(body),
    });

    const data = await response.json();

    if (!response.ok) {
      return res.status(response.status).json({
        error: true,
        message: data.error?.message || 'Gemini API request failed',
        details: data,
      });
    }

    res.json(data);
  } catch (error) {
    console.error('Gemini proxy error:', error);
    res.status(500).json({
      error: true,
      message: error.message || 'Gemini proxy request failed',
    });
  }
});

// Perplexity proxy
app.post('/api/perplexity', async (req, res) => {
  const { apiKey, ...body } = req.body;

  if (!apiKey) {
    return res.status(400).json({ error: true, message: 'API key is required' });
  }

  await proxyRequest(
    'https://api.perplexity.ai/chat/completions',
    { 'Authorization': `Bearer ${apiKey}` },
    body,
    res
  );
});

// DeepSeek proxy
app.post('/api/deepseek', async (req, res) => {
  const { apiKey, ...body } = req.body;

  if (!apiKey) {
    return res.status(400).json({ error: true, message: 'API key is required' });
  }

  await proxyRequest(
    'https://api.deepseek.com/chat/completions',
    { 'Authorization': `Bearer ${apiKey}` },
    body,
    res
  );
});

// Flexible slot proxy (can be configured for different providers)
app.post('/api/flexible', async (req, res) => {
  const { apiKey, provider, endpoint, ...body } = req.body;

  if (!apiKey || !endpoint) {
    return res.status(400).json({ error: true, message: 'API key and endpoint are required' });
  }

  await proxyRequest(
    endpoint,
    { 'Authorization': `Bearer ${apiKey}` },
    body,
    res
  );
});

// Test connection endpoints
app.post('/api/test/:provider', async (req, res) => {
  const { provider } = req.params;
  const { apiKey } = req.body;

  if (!apiKey) {
    return res.status(400).json({ error: true, message: 'API key is required' });
  }

  try {
    let testResult;

    switch (provider) {
      case 'openai':
        testResult = await fetch('https://api.openai.com/v1/models', {
          headers: { 'Authorization': `Bearer ${apiKey}` },
        });
        break;

      case 'anthropic':
        // Anthropic doesn't have a simple test endpoint, so we'll do a minimal request
        testResult = await fetch('https://api.anthropic.com/v1/messages', {
          method: 'POST',
          headers: {
            'x-api-key': apiKey,
            'anthropic-version': '2023-06-01',
            'Content-Type': 'application/json',
          },
          body: JSON.stringify({
            model: 'claude-sonnet-4-20250514',
            max_tokens: 10,
            messages: [{ role: 'user', content: 'Hi' }],
          }),
        });
        break;

      case 'gemini':
        testResult = await fetch(
          `https://generativelanguage.googleapis.com/v1beta/models?key=${apiKey}`
        );
        break;

      case 'perplexity':
        testResult = await fetch('https://api.perplexity.ai/chat/completions', {
          method: 'POST',
          headers: {
            'Authorization': `Bearer ${apiKey}`,
            'Content-Type': 'application/json',
          },
          body: JSON.stringify({
            model: 'llama-3.1-sonar-small-128k-online',
            messages: [{ role: 'user', content: 'Hi' }],
            max_tokens: 10,
          }),
        });
        break;

      case 'deepseek':
        testResult = await fetch('https://api.deepseek.com/chat/completions', {
          method: 'POST',
          headers: {
            'Authorization': `Bearer ${apiKey}`,
            'Content-Type': 'application/json',
          },
          body: JSON.stringify({
            model: 'deepseek-chat',
            messages: [{ role: 'user', content: 'Hi' }],
            max_tokens: 10,
          }),
        });
        break;

      default:
        return res.status(400).json({ error: true, message: 'Unknown provider' });
    }

    if (testResult.ok) {
      res.json({ success: true, message: 'Connection successful' });
    } else {
      const errorData = await testResult.json().catch(() => ({}));
      res.status(testResult.status).json({
        error: true,
        message: errorData.error?.message || 'Connection failed',
        details: errorData,
      });
    }
  } catch (error) {
    res.status(500).json({
      error: true,
      message: error.message || 'Connection test failed',
    });
  }
});

app.listen(PORT, () => {
  console.log(`🚀 Multi-AI Proxy Server running on port ${PORT}`);
  console.log(`   Health check: http://localhost:${PORT}/health`);
  console.log(`   Endpoints: /api/openai, /api/anthropic, /api/gemini, /api/perplexity, /api/deepseek, /api/flexible`);
});
