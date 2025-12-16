import React, { useState, useCallback } from 'react';
import { Play, ArrowRight, Loader2 } from 'lucide-react';
import { VoiceInput } from './VoiceInput';
import { TextInput } from './TextInput';
import { ProcessingStatus } from './ProcessingStatus';
import { VariationsPanel } from './VariationsPanel';
import { IterationButtons } from './IterationButtons';
import { useApiCalls } from '../hooks/useApiCalls';
import { useApiKeys, useProxyUrl } from '../store/context';
import {
  generateCreativityPrompt,
  generateErrorFinderPrompt,
} from '../utils/prompts';
import type { IterationMode } from '../types';

interface SectionProps {
  title: string;
  description: string;
  isInstructionGenerator?: boolean;
  onTransferToSection2?: (content: string) => void;
}

export function Section({
  title,
  description,
  isInstructionGenerator = false,
  onTransferToSection2,
}: SectionProps) {
  const [input, setInput] = useState('');
  const [selectedVariation, setSelectedVariation] = useState<number | null>(null);
  const [apiKeys] = useApiKeys();
  const [proxyUrl] = useProxyUrl();

  const {
    isProcessing,
    aiResponses,
    variations,
    processingStatus,
    error,
    runOrchestration,
    reset,
  } = useApiCalls(apiKeys, proxyUrl);

  // Handle voice transcript
  const handleVoiceTranscript = useCallback((text: string) => {
    setInput(text);
  }, []);

  // Run the multi-AI process
  const handleRun = useCallback(async () => {
    if (!input.trim()) return;
    setSelectedVariation(null);
    await runOrchestration(input, 'initial');
  }, [input, runOrchestration]);

  // Handle iteration (creativity or error-finder mode)
  const handleIterate = useCallback(
    async (mode: IterationMode) => {
      if (selectedVariation === null || !variations[selectedVariation]) return;

      const currentVariation = variations[selectedVariation];
      setSelectedVariation(null);

      // Generate appropriate prompt based on mode
      const iterationPrompt =
        mode === 'creativity'
          ? generateCreativityPrompt(input, currentVariation)
          : generateErrorFinderPrompt(input, currentVariation);

      await runOrchestration(iterationPrompt, mode, currentVariation);
    },
    [input, selectedVariation, variations, runOrchestration]
  );

  // Transfer selected variation to Section 2
  const handleTransfer = useCallback(() => {
    if (selectedVariation !== null && variations[selectedVariation] && onTransferToSection2) {
      onTransferToSection2(variations[selectedVariation]);
    }
  }, [selectedVariation, variations, onTransferToSection2]);

  // Handle keyboard shortcuts
  const handleKeyDown = useCallback(
    (e: React.KeyboardEvent) => {
      // Ctrl/Cmd + Enter to run
      if ((e.ctrlKey || e.metaKey) && e.key === 'Enter' && input.trim() && !isProcessing) {
        e.preventDefault();
        handleRun();
      }
    },
    [input, isProcessing, handleRun]
  );

  // Check if API keys are configured
  const hasApiKeys = Object.values(apiKeys).some((key) => key);

  return (
    <div
      className="flex flex-col h-full p-4 lg:p-6 overflow-y-auto scrollbar-thin"
      onKeyDown={handleKeyDown}
    >
      {/* Section Header */}
      <div className="mb-6">
        <h2 className="text-xl font-semibold text-white dark:text-white light:text-gray-900 mb-1">
          {title}
        </h2>
        <p className="text-sm text-gray-400 dark:text-gray-400 light:text-gray-600">
          {description}
        </p>
      </div>

      {/* Input Area */}
      <div className="space-y-4 mb-6">
        {/* Voice Input (Primary for Instruction Generator) */}
        {isInstructionGenerator && (
          <div className="py-6">
            <VoiceInput onTranscript={handleVoiceTranscript} disabled={isProcessing} />
          </div>
        )}

        {/* Text Input */}
        <div>
          {isInstructionGenerator && (
            <p className="text-xs text-gray-500 mb-2 text-center">
              Or type/paste your input below
            </p>
          )}
          <TextInput
            value={input}
            onChange={setInput}
            placeholder={
              isInstructionGenerator
                ? 'Describe your task, requirements, or problem...'
                : 'Paste your refined instructions here...'
            }
            disabled={isProcessing}
          />
        </div>

        {/* Run Button */}
        <button
          onClick={handleRun}
          disabled={!input.trim() || isProcessing || !hasApiKeys}
          className={`
            w-full py-3 rounded-lg font-medium transition-all
            flex items-center justify-center gap-2
            ${
              !input.trim() || isProcessing || !hasApiKeys
                ? 'bg-gray-500/20 text-gray-500 cursor-not-allowed'
                : 'btn-primary'
            }
          `}
        >
          {isProcessing ? (
            <>
              <Loader2 className="w-5 h-5 animate-spin" />
              Processing...
            </>
          ) : (
            <>
              <Play className="w-5 h-5" />
              Run Multi-AI Synthesis
            </>
          )}
        </button>

        {!hasApiKeys && (
          <p className="text-xs text-center text-yellow-400">
            Please configure at least one API key in Settings
          </p>
        )}
      </div>

      {/* Processing Status */}
      {(isProcessing || processingStatus.phase !== 'idle') && (
        <div className="mb-6">
          <ProcessingStatus status={processingStatus} aiResponses={aiResponses} />
        </div>
      )}

      {/* Error Display */}
      {error && (
        <div className="mb-6 p-4 rounded-lg bg-red-500/10 border border-red-500/20 text-red-400">
          <p className="text-sm">{error}</p>
          <button
            onClick={reset}
            className="mt-2 text-xs underline hover:no-underline"
          >
            Dismiss
          </button>
        </div>
      )}

      {/* Variations Panel */}
      {variations.length > 0 && (
        <div className="mb-6">
          <VariationsPanel
            variations={variations}
            selectedIndex={selectedVariation}
            onSelect={setSelectedVariation}
          />
        </div>
      )}

      {/* Iteration Buttons */}
      {variations.length > 0 && (
        <div className="mb-6">
          <IterationButtons
            onIterate={handleIterate}
            disabled={selectedVariation === null}
            isProcessing={isProcessing}
          />
        </div>
      )}

      {/* Transfer Button (Section 1 only) */}
      {isInstructionGenerator && onTransferToSection2 && selectedVariation !== null && (
        <div className="mt-auto pt-4">
          <button
            onClick={handleTransfer}
            className="w-full py-3 rounded-lg font-medium transition-all bg-gradient-to-r from-green-600 to-emerald-600 hover:from-green-500 hover:to-emerald-500 text-white shadow-lg shadow-green-500/20 hover:shadow-green-500/40 flex items-center justify-center gap-2"
          >
            Use These Instructions
            <ArrowRight className="w-5 h-5" />
          </button>
        </div>
      )}
    </div>
  );
}

export default Section;
