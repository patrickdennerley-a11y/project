import { useState, useCallback } from 'react';
import { runParallelAICalls, type ModelStatusCallback } from '../services/ai';
import { synthesizeResponses } from '../services/synthesis';
import type {
  AIResponse,
  APIKeys,
  IterationMode,
  AIModelKey,
  ModelStatus,
  ProcessingStatus,
} from '../types';

interface UseApiCallsReturn {
  isProcessing: boolean;
  aiResponses: AIResponse[];
  variations: string[];
  processingStatus: ProcessingStatus;
  error: string | null;
  runOrchestration: (
    prompt: string,
    mode: IterationMode,
    previousVariation?: string
  ) => Promise<void>;
  reset: () => void;
}

const initialProcessingStatus: ProcessingStatus = {
  phase: 'idle',
  modelStatuses: {
    openai: 'pending',
    anthropic: 'pending',
    gemini: 'pending',
    perplexity: 'pending',
    deepseek: 'pending',
    flexible: 'pending',
  },
  synthesisStatus: 'pending',
};

/**
 * Custom hook for managing the multi-AI orchestration process
 */
export function useApiCalls(
  apiKeys: APIKeys,
  proxyUrl: string
): UseApiCallsReturn {
  const [isProcessing, setIsProcessing] = useState(false);
  const [aiResponses, setAiResponses] = useState<AIResponse[]>([]);
  const [variations, setVariations] = useState<string[]>([]);
  const [processingStatus, setProcessingStatus] = useState<ProcessingStatus>(
    initialProcessingStatus
  );
  const [error, setError] = useState<string | null>(null);

  const updateModelStatus = useCallback(
    (model: AIModelKey, status: ModelStatus) => {
      setProcessingStatus((prev) => ({
        ...prev,
        modelStatuses: {
          ...prev.modelStatuses,
          [model]: status,
        },
      }));
    },
    []
  );

  const runOrchestration = useCallback(
    async (
      prompt: string,
      mode: IterationMode,
      previousVariation?: string
    ) => {
      setIsProcessing(true);
      setError(null);
      setAiResponses([]);
      setVariations([]);

      // Reset all statuses
      setProcessingStatus({
        phase: 'calling-ais',
        modelStatuses: {
          openai: 'pending',
          anthropic: 'pending',
          gemini: 'pending',
          perplexity: 'pending',
          deepseek: 'pending',
          flexible: 'pending',
        },
        synthesisStatus: 'pending',
      });

      try {
        // Step 1: Run parallel AI calls
        const statusCallback: ModelStatusCallback = (model, status) => {
          updateModelStatus(model, status);
        };

        const responses = await runParallelAICalls(
          prompt,
          apiKeys,
          proxyUrl,
          statusCallback
        );

        setAiResponses(responses);

        // Check if we have any successful responses
        const successfulResponses = responses.filter(
          (r) => r.content && !r.error
        );

        if (successfulResponses.length === 0) {
          throw new Error(
            'All AI calls failed. Please check your API keys and try again.'
          );
        }

        // Step 2: Synthesize responses
        setProcessingStatus((prev) => ({
          ...prev,
          phase: 'synthesizing',
          synthesisStatus: 'loading',
        }));

        // Check if we have Opus API key
        const opusKey = apiKeys.anthropicOpus || apiKeys.anthropic;
        if (!opusKey) {
          throw new Error(
            'Anthropic API key required for synthesis. Please configure it in settings.'
          );
        }

        const synthesizedVariations = await synthesizeResponses(
          prompt,
          responses,
          mode,
          opusKey,
          proxyUrl,
          previousVariation
        );

        setVariations(synthesizedVariations);
        setProcessingStatus((prev) => ({
          ...prev,
          phase: 'complete',
          synthesisStatus: 'complete',
        }));
      } catch (err) {
        const errorMessage =
          err instanceof Error ? err.message : 'An unknown error occurred';
        setError(errorMessage);
        setProcessingStatus((prev) => ({
          ...prev,
          phase: 'error',
          synthesisStatus: 'error',
        }));
      } finally {
        setIsProcessing(false);
      }
    },
    [apiKeys, proxyUrl, updateModelStatus]
  );

  const reset = useCallback(() => {
    setIsProcessing(false);
    setAiResponses([]);
    setVariations([]);
    setProcessingStatus(initialProcessingStatus);
    setError(null);
  }, []);

  return {
    isProcessing,
    aiResponses,
    variations,
    processingStatus,
    error,
    runOrchestration,
    reset,
  };
}

export default useApiCalls;
