import React, { useState } from 'react';
import { Check, Copy, ChevronLeft, ChevronRight } from 'lucide-react';

interface VariationsPanelProps {
  variations: string[];
  selectedIndex: number | null;
  onSelect: (index: number) => void;
}

export function VariationsPanel({
  variations,
  selectedIndex,
  onSelect,
}: VariationsPanelProps) {
  const [copiedIndex, setCopiedIndex] = useState<number | null>(null);
  const [activeTab, setActiveTab] = useState(0);

  if (variations.length === 0) {
    return null;
  }

  const handleCopy = async (index: number) => {
    try {
      await navigator.clipboard.writeText(variations[index]);
      setCopiedIndex(index);
      setTimeout(() => setCopiedIndex(null), 2000);
    } catch (err) {
      console.error('Failed to copy:', err);
    }
  };

  const handleKeyDown = (e: React.KeyboardEvent) => {
    // Number keys to select variations
    if (e.key >= '1' && e.key <= '3') {
      const index = parseInt(e.key) - 1;
      if (index < variations.length) {
        onSelect(index);
        setActiveTab(index);
      }
    }
  };

  return (
    <div className="glass-panel p-4" onKeyDown={handleKeyDown} tabIndex={0}>
      <div className="flex items-center justify-between mb-4">
        <h3 className="text-sm font-medium text-gray-400">
          Synthesized Variations ({variations.length})
        </h3>
        <div className="text-xs text-gray-500">
          Press 1-{variations.length} to select
        </div>
      </div>

      {/* Tab Navigation */}
      <div className="flex gap-2 mb-4">
        {variations.map((_, index) => (
          <button
            key={index}
            onClick={() => setActiveTab(index)}
            className={`
              px-4 py-2 rounded-lg text-sm font-medium transition-all
              ${
                activeTab === index
                  ? 'bg-blue-500/20 text-blue-400 border border-blue-500/30'
                  : 'bg-white/5 text-gray-400 border border-white/10 hover:bg-white/10'
              }
              ${
                selectedIndex === index
                  ? 'ring-2 ring-green-500/50'
                  : ''
              }
            `}
          >
            Variation {index + 1}
            {selectedIndex === index && (
              <Check className="inline-block w-3 h-3 ml-1 text-green-400" />
            )}
          </button>
        ))}
      </div>

      {/* Content Area */}
      <div className="relative">
        {/* Navigation Arrows for Mobile */}
        {variations.length > 1 && (
          <>
            <button
              onClick={() => setActiveTab((prev) => Math.max(0, prev - 1))}
              disabled={activeTab === 0}
              className="absolute left-0 top-1/2 -translate-y-1/2 -translate-x-3 z-10 p-1 rounded-full bg-white/10 hover:bg-white/20 disabled:opacity-30 disabled:cursor-not-allowed md:hidden"
            >
              <ChevronLeft className="w-5 h-5 text-white" />
            </button>
            <button
              onClick={() =>
                setActiveTab((prev) => Math.min(variations.length - 1, prev + 1))
              }
              disabled={activeTab === variations.length - 1}
              className="absolute right-0 top-1/2 -translate-y-1/2 translate-x-3 z-10 p-1 rounded-full bg-white/10 hover:bg-white/20 disabled:opacity-30 disabled:cursor-not-allowed md:hidden"
            >
              <ChevronRight className="w-5 h-5 text-white" />
            </button>
          </>
        )}

        {/* Variation Content */}
        <div className="bg-black/20 rounded-lg p-4 max-h-96 overflow-y-auto scrollbar-thin">
          <pre className="whitespace-pre-wrap text-sm text-gray-200 dark:text-gray-200 light:text-gray-800 font-mono">
            {variations[activeTab]}
          </pre>
        </div>

        {/* Action Buttons */}
        <div className="flex gap-2 mt-4">
          <button
            onClick={() => onSelect(activeTab)}
            className={`
              flex-1 py-2 px-4 rounded-lg font-medium transition-all flex items-center justify-center gap-2
              ${
                selectedIndex === activeTab
                  ? 'bg-green-500/20 text-green-400 border border-green-500/30'
                  : 'btn-primary'
              }
            `}
          >
            {selectedIndex === activeTab ? (
              <>
                <Check className="w-4 h-4" />
                Selected
              </>
            ) : (
              'Select This'
            )}
          </button>
          <button
            onClick={() => handleCopy(activeTab)}
            className="py-2 px-4 rounded-lg font-medium transition-all bg-white/10 hover:bg-white/20 border border-white/10 flex items-center gap-2"
          >
            {copiedIndex === activeTab ? (
              <>
                <Check className="w-4 h-4 text-green-400" />
                <span className="text-green-400">Copied!</span>
              </>
            ) : (
              <>
                <Copy className="w-4 h-4" />
                Copy
              </>
            )}
          </button>
        </div>
      </div>
    </div>
  );
}

export default VariationsPanel;
