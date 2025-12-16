import { Loader2, Sparkles } from 'lucide-react';
import { StatusIndicator } from './StatusIndicator';
import { AI_MODELS } from '../services/ai';
import type { ProcessingStatus as ProcessingStatusType, AIModelKey, AIResponse } from '../types';

interface ProcessingStatusProps {
  status: ProcessingStatusType;
  aiResponses: AIResponse[];
}

const MODEL_ORDER: AIModelKey[] = ['openai', 'anthropic', 'gemini', 'perplexity', 'deepseek'];

export function ProcessingStatus({ status, aiResponses }: ProcessingStatusProps) {
  if (status.phase === 'idle') {
    return null;
  }

  // Find response time for a model
  const getResponseTime = (modelKey: AIModelKey): number | null => {
    const modelConfig = AI_MODELS[modelKey];
    const response = aiResponses.find((r) => r.model === modelConfig.displayName);
    return response?.responseTime ?? null;
  };

  // Get error message for a model
  const getErrorMessage = (modelKey: AIModelKey): string | null => {
    const modelConfig = AI_MODELS[modelKey];
    const response = aiResponses.find((r) => r.model === modelConfig.displayName);
    return response?.error ?? null;
  };

  return (
    <div className="glass-panel p-4">
      <h3 className="text-sm font-medium text-gray-400 mb-3 flex items-center gap-2">
        {status.phase === 'synthesizing' && <Sparkles className="w-4 h-4 text-purple-400" />}
        {status.phase === 'calling-ais' && <Loader2 className="w-4 h-4 animate-spin text-blue-400" />}
        Processing Status
      </h3>

      {/* AI Model Status Grid */}
      <div className="grid grid-cols-2 md:grid-cols-3 lg:grid-cols-5 gap-3 mb-4">
        {MODEL_ORDER.map((modelKey) => {
          const modelConfig = AI_MODELS[modelKey];
          const modelStatus = status.modelStatuses[modelKey];
          const responseTime = getResponseTime(modelKey);
          const errorMsg = getErrorMessage(modelKey);

          return (
            <div
              key={modelKey}
              className={`
                p-3 rounded-lg border transition-all
                ${
                  modelStatus === 'complete'
                    ? 'bg-green-500/5 border-green-500/20'
                    : modelStatus === 'error'
                    ? 'bg-red-500/5 border-red-500/20'
                    : modelStatus === 'loading'
                    ? 'bg-blue-500/5 border-blue-500/20'
                    : 'bg-white/5 border-white/10'
                }
              `}
            >
              <div className="flex items-center justify-between mb-1">
                <span className="text-xs font-medium text-gray-300 truncate">
                  {modelConfig.displayName.split(' ')[0]}
                </span>
                <StatusIndicator status={modelStatus} size="sm" />
              </div>
              {responseTime !== null && modelStatus === 'complete' && (
                <span className="text-xs text-gray-500">{responseTime}ms</span>
              )}
              {errorMsg && modelStatus === 'error' && (
                <span className="text-xs text-red-400 truncate block" title={errorMsg}>
                  Failed
                </span>
              )}
            </div>
          );
        })}
      </div>

      {/* Synthesis Status */}
      {(status.phase === 'synthesizing' || status.phase === 'complete') && (
        <div
          className={`
            p-3 rounded-lg border transition-all
            ${
              status.synthesisStatus === 'complete'
                ? 'bg-purple-500/5 border-purple-500/20'
                : status.synthesisStatus === 'error'
                ? 'bg-red-500/5 border-red-500/20'
                : 'bg-purple-500/5 border-purple-500/20'
            }
          `}
        >
          <div className="flex items-center justify-between">
            <div className="flex items-center gap-2">
              <Sparkles className="w-4 h-4 text-purple-400" />
              <span className="text-sm font-medium text-gray-300">
                Synthesizing with Claude Opus 4.5
              </span>
            </div>
            <StatusIndicator status={status.synthesisStatus} size="sm" />
          </div>
          {status.synthesisStatus === 'loading' && (
            <p className="text-xs text-gray-500 mt-1">
              Analyzing responses and creating variations...
            </p>
          )}
        </div>
      )}
    </div>
  );
}

export default ProcessingStatus;
