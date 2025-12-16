import { Sparkles, Search, Loader2 } from 'lucide-react';
import type { IterationMode } from '../types';

interface IterationButtonsProps {
  onIterate: (mode: IterationMode) => void;
  disabled: boolean;
  isProcessing: boolean;
}

export function IterationButtons({
  onIterate,
  disabled,
  isProcessing,
}: IterationButtonsProps) {
  return (
    <div className="flex flex-col sm:flex-row gap-3">
      <button
        onClick={() => onIterate('creativity')}
        disabled={disabled || isProcessing}
        className={`
          flex-1 py-3 px-4 rounded-lg font-medium transition-all
          flex items-center justify-center gap-2
          ${
            disabled || isProcessing
              ? 'bg-gray-500/20 text-gray-500 cursor-not-allowed'
              : 'bg-gradient-to-r from-purple-600 to-pink-600 hover:from-purple-500 hover:to-pink-500 text-white shadow-lg shadow-purple-500/20 hover:shadow-purple-500/40'
          }
        `}
        title="Re-run the process to add features, refinements, and creative additions"
      >
        {isProcessing ? (
          <Loader2 className="w-5 h-5 animate-spin" />
        ) : (
          <Sparkles className="w-5 h-5" />
        )}
        Enhance / Add Features
      </button>

      <button
        onClick={() => onIterate('error-finder')}
        disabled={disabled || isProcessing}
        className={`
          flex-1 py-3 px-4 rounded-lg font-medium transition-all
          flex items-center justify-center gap-2
          ${
            disabled || isProcessing
              ? 'bg-gray-500/20 text-gray-500 cursor-not-allowed'
              : 'bg-gradient-to-r from-cyan-600 to-blue-600 hover:from-cyan-500 hover:to-blue-500 text-white shadow-lg shadow-cyan-500/20 hover:shadow-cyan-500/40'
          }
        `}
        title="Re-run the process to find bugs, errors, and logical flaws"
      >
        {isProcessing ? (
          <Loader2 className="w-5 h-5 animate-spin" />
        ) : (
          <Search className="w-5 h-5" />
        )}
        Find Issues / Validate
      </button>
    </div>
  );
}

export default IterationButtons;
