// AI Response types
export interface AIResponse {
  model: string;
  content: string;
  responseTime: number;
  error?: string;
}

export type AIModelKey = 'openai' | 'anthropic' | 'gemini' | 'perplexity' | 'deepseek' | 'flexible';

export interface APIKeys {
  openai: string;
  anthropic: string;
  gemini: string;
  perplexity: string;
  deepseek: string;
  flexible: string;
  anthropicOpus: string; // For middleman synthesis
}

export type IterationMode = 'initial' | 'creativity' | 'error-finder';

export interface IterationRound {
  mode: IterationMode;
  input: string;
  aiResponses: AIResponse[];
  variations: string[];
  selectedVariation: number;
  timestamp: Date;
}

// Section state (used by both sections)
export interface SectionState {
  input: string;
  isProcessing: boolean;
  aiResponses: AIResponse[];
  variations: string[];
  selectedVariation: number | null;
  iterationHistory: IterationRound[];
  currentStatus: ProcessingStatus;
}

export interface ProcessingStatus {
  phase: 'idle' | 'calling-ais' | 'synthesizing' | 'complete' | 'error';
  modelStatuses: Record<AIModelKey, ModelStatus>;
  synthesisStatus: ModelStatus;
}

export type ModelStatus = 'pending' | 'loading' | 'complete' | 'error';

// Global app state
export interface AppState {
  section1: SectionState;
  section2: SectionState;
  apiKeys: APIKeys;
  settings: AppSettings;
}

export interface AppSettings {
  theme: 'dark' | 'light';
  proxyUrl: string;
}

// Action types for reducer
export type AppAction =
  | { type: 'SET_INPUT'; section: 'section1' | 'section2'; payload: string }
  | { type: 'SET_PROCESSING'; section: 'section1' | 'section2'; payload: boolean }
  | { type: 'SET_AI_RESPONSES'; section: 'section1' | 'section2'; payload: AIResponse[] }
  | { type: 'SET_VARIATIONS'; section: 'section1' | 'section2'; payload: string[] }
  | { type: 'SET_SELECTED_VARIATION'; section: 'section1' | 'section2'; payload: number | null }
  | { type: 'ADD_ITERATION'; section: 'section1' | 'section2'; payload: IterationRound }
  | { type: 'UPDATE_MODEL_STATUS'; section: 'section1' | 'section2'; model: AIModelKey; status: ModelStatus }
  | { type: 'UPDATE_SYNTHESIS_STATUS'; section: 'section1' | 'section2'; status: ModelStatus }
  | { type: 'SET_PROCESSING_PHASE'; section: 'section1' | 'section2'; phase: ProcessingStatus['phase'] }
  | { type: 'SET_API_KEYS'; payload: Partial<APIKeys> }
  | { type: 'SET_THEME'; payload: 'dark' | 'light' }
  | { type: 'SET_PROXY_URL'; payload: string }
  | { type: 'RESET_SECTION'; section: 'section1' | 'section2' }
  | { type: 'TRANSFER_TO_SECTION2'; payload: string };

// API Call configuration
export interface AICallConfig {
  model: AIModelKey;
  displayName: string;
  apiKeyField: keyof APIKeys;
  call: (prompt: string, apiKey: string, proxyUrl: string) => Promise<string>;
}

// Voice input hook return type
export interface UseVoiceInputReturn {
  isListening: boolean;
  transcript: string;
  isSupported: boolean;
  error: string | null;
  startListening: () => void;
  stopListening: () => void;
  resetTranscript: () => void;
}
