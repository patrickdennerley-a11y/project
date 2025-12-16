import { useState } from 'react';
import { Eye, EyeOff, Check, X, Loader2 } from 'lucide-react';

interface ApiKeyInputProps {
  label: string;
  value: string;
  onChange: (value: string) => void;
  onTest?: () => Promise<boolean>;
  placeholder?: string;
}

export function ApiKeyInput({
  label,
  value,
  onChange,
  onTest,
  placeholder = 'Enter API key...',
}: ApiKeyInputProps) {
  const [showKey, setShowKey] = useState(false);
  const [testStatus, setTestStatus] = useState<'idle' | 'loading' | 'success' | 'error'>('idle');

  const handleTest = async () => {
    if (!onTest || !value) return;

    setTestStatus('loading');
    try {
      const success = await onTest();
      setTestStatus(success ? 'success' : 'error');
      // Reset status after 3 seconds
      setTimeout(() => setTestStatus('idle'), 3000);
    } catch {
      setTestStatus('error');
      setTimeout(() => setTestStatus('idle'), 3000);
    }
  };

  return (
    <div className="space-y-2">
      <label className="block text-sm font-medium text-gray-300">{label}</label>
      <div className="flex gap-2">
        <div className="relative flex-1">
          <input
            type={showKey ? 'text' : 'password'}
            value={value}
            onChange={(e) => onChange(e.target.value)}
            placeholder={placeholder}
            className="w-full px-4 py-2 pr-10 bg-white/5 border border-white/10 rounded-lg text-white placeholder-gray-500 focus:outline-none focus:ring-2 focus:ring-blue-500/50 focus:border-transparent transition-all font-mono text-sm"
          />
          <button
            type="button"
            onClick={() => setShowKey(!showKey)}
            className="absolute right-2 top-1/2 -translate-y-1/2 p-1 rounded hover:bg-white/10 transition-colors"
            title={showKey ? 'Hide key' : 'Show key'}
          >
            {showKey ? (
              <EyeOff className="w-4 h-4 text-gray-400" />
            ) : (
              <Eye className="w-4 h-4 text-gray-400" />
            )}
          </button>
        </div>
        {onTest && (
          <button
            type="button"
            onClick={handleTest}
            disabled={!value || testStatus === 'loading'}
            className={`
              px-4 py-2 rounded-lg font-medium text-sm transition-all flex items-center gap-2 min-w-[100px] justify-center
              ${
                testStatus === 'success'
                  ? 'bg-green-500/20 text-green-400 border border-green-500/30'
                  : testStatus === 'error'
                  ? 'bg-red-500/20 text-red-400 border border-red-500/30'
                  : !value
                  ? 'bg-gray-500/20 text-gray-500 cursor-not-allowed'
                  : 'bg-white/10 text-white hover:bg-white/20 border border-white/10'
              }
            `}
          >
            {testStatus === 'loading' ? (
              <Loader2 className="w-4 h-4 animate-spin" />
            ) : testStatus === 'success' ? (
              <>
                <Check className="w-4 h-4" />
                Valid
              </>
            ) : testStatus === 'error' ? (
              <>
                <X className="w-4 h-4" />
                Failed
              </>
            ) : (
              'Test'
            )}
          </button>
        )}
      </div>
      {value && (
        <p className="text-xs text-gray-500">
          {value.length} characters • {showKey ? 'Visible' : 'Hidden'}
        </p>
      )}
    </div>
  );
}

export default ApiKeyInput;
