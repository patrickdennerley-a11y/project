import { X, AlertTriangle, Server } from 'lucide-react';
import { ApiKeyInput } from './ApiKeyInput';
import { useApiKeys, useProxyUrl } from '../store/context';
import type { APIKeys } from '../types';

interface SettingsModalProps {
  isOpen: boolean;
  onClose: () => void;
}

const API_KEY_CONFIGS: { key: keyof APIKeys; label: string; placeholder: string }[] = [
  { key: 'openai', label: 'OpenAI (GPT-4o)', placeholder: 'sk-...' },
  { key: 'anthropic', label: 'Anthropic (Claude Sonnet 4)', placeholder: 'sk-ant-...' },
  { key: 'anthropicOpus', label: 'Anthropic Opus 4.5 (Synthesis)', placeholder: 'sk-ant-...' },
  { key: 'gemini', label: 'Google Gemini', placeholder: 'AI...' },
  { key: 'perplexity', label: 'Perplexity', placeholder: 'pplx-...' },
  { key: 'deepseek', label: 'DeepSeek', placeholder: 'sk-...' },
];

export function SettingsModal({ isOpen, onClose }: SettingsModalProps) {
  const [apiKeys, setApiKeys] = useApiKeys();
  const [proxyUrl, setProxyUrl] = useProxyUrl();

  if (!isOpen) return null;

  const handleKeyChange = (key: keyof APIKeys, value: string) => {
    setApiKeys({ [key]: value });
  };

  const testConnection = async (provider: string): Promise<boolean> => {
    try {
      const response = await fetch(`${proxyUrl}/api/test/${provider}`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ apiKey: apiKeys[provider as keyof APIKeys] }),
      });
      return response.ok;
    } catch {
      return false;
    }
  };

  // Count configured keys
  const configuredCount = Object.entries(apiKeys).filter(
    ([key, value]) => value && key !== 'anthropicOpus'
  ).length;

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center p-4">
      {/* Backdrop */}
      <div
        className="absolute inset-0 bg-black/60 backdrop-blur-sm"
        onClick={onClose}
      />

      {/* Modal */}
      <div className="relative w-full max-w-2xl max-h-[90vh] overflow-y-auto bg-dark-800 rounded-2xl shadow-2xl border border-white/10">
        {/* Header */}
        <div className="sticky top-0 bg-dark-800 border-b border-white/10 px-6 py-4 flex items-center justify-between">
          <h2 className="text-xl font-semibold text-white">Settings</h2>
          <button
            onClick={onClose}
            className="p-2 rounded-lg hover:bg-white/10 transition-colors"
          >
            <X className="w-5 h-5 text-gray-400" />
          </button>
        </div>

        <div className="p-6 space-y-6">
          {/* Security Warning */}
          <div className="p-4 rounded-lg bg-yellow-500/10 border border-yellow-500/20">
            <div className="flex gap-3">
              <AlertTriangle className="w-5 h-5 text-yellow-400 flex-shrink-0 mt-0.5" />
              <div>
                <h3 className="font-medium text-yellow-400 mb-1">
                  Security Warning
                </h3>
                <p className="text-sm text-yellow-200/80">
                  API keys are stored in your browser's localStorage. This is
                  convenient but not fully secure. Never use this app on shared or
                  public computers. For production use, implement server-side key
                  storage with proper authentication.
                </p>
              </div>
            </div>
          </div>

          {/* Proxy Server URL */}
          <div className="space-y-2">
            <label className="flex items-center gap-2 text-sm font-medium text-gray-300">
              <Server className="w-4 h-4" />
              Proxy Server URL
            </label>
            <input
              type="text"
              value={proxyUrl}
              onChange={(e) => setProxyUrl(e.target.value)}
              placeholder="http://localhost:3001"
              className="w-full px-4 py-2 bg-white/5 border border-white/10 rounded-lg text-white placeholder-gray-500 focus:outline-none focus:ring-2 focus:ring-blue-500/50 focus:border-transparent transition-all font-mono text-sm"
            />
            <p className="text-xs text-gray-500">
              The proxy server is required to handle CORS for API requests
            </p>
          </div>

          {/* API Keys Section */}
          <div>
            <div className="flex items-center justify-between mb-4">
              <h3 className="text-lg font-medium text-white">API Keys</h3>
              <span className="text-sm text-gray-400">
                {configuredCount}/5 configured
              </span>
            </div>

            <div className="space-y-4">
              {API_KEY_CONFIGS.map(({ key, label, placeholder }) => (
                <ApiKeyInput
                  key={key}
                  label={label}
                  value={apiKeys[key]}
                  onChange={(value) => handleKeyChange(key, value)}
                  placeholder={placeholder}
                  onTest={
                    key !== 'anthropicOpus'
                      ? () => testConnection(key === 'anthropic' ? 'anthropic' : key)
                      : undefined
                  }
                />
              ))}
            </div>

            <p className="text-xs text-gray-500 mt-4">
              Note: If Anthropic Opus 4.5 key is not set, the regular Anthropic key
              will be used for synthesis.
            </p>
          </div>

          {/* Status Summary */}
          <div className="p-4 rounded-lg bg-white/5 border border-white/10">
            <h4 className="text-sm font-medium text-gray-300 mb-2">
              Connection Status
            </h4>
            <div className="grid grid-cols-3 gap-2 text-xs">
              {Object.entries(apiKeys)
                .filter(([key]) => key !== 'anthropicOpus' && key !== 'flexible')
                .map(([key, value]) => (
                  <div
                    key={key}
                    className={`
                    px-2 py-1 rounded flex items-center gap-1
                    ${value ? 'bg-green-500/10 text-green-400' : 'bg-gray-500/10 text-gray-500'}
                  `}
                  >
                    <span
                      className={`w-2 h-2 rounded-full ${
                        value ? 'bg-green-400' : 'bg-gray-500'
                      }`}
                    />
                    {key.charAt(0).toUpperCase() + key.slice(1)}
                  </div>
                ))}
            </div>
          </div>
        </div>

        {/* Footer */}
        <div className="sticky bottom-0 bg-dark-800 border-t border-white/10 px-6 py-4 flex justify-end">
          <button onClick={onClose} className="btn-primary">
            Done
          </button>
        </div>
      </div>
    </div>
  );
}

export default SettingsModal;
