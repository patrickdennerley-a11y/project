import type { AppState, AppAction, SectionState, ProcessingStatus } from '../types';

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

const initialSectionState: SectionState = {
  input: '',
  isProcessing: false,
  aiResponses: [],
  variations: [],
  selectedVariation: null,
  iterationHistory: [],
  currentStatus: initialProcessingStatus,
};

export const initialState: AppState = {
  section1: { ...initialSectionState },
  section2: { ...initialSectionState },
  apiKeys: {
    openai: '',
    anthropic: '',
    gemini: '',
    perplexity: '',
    deepseek: '',
    flexible: '',
    anthropicOpus: '',
  },
  settings: {
    theme: 'dark',
    proxyUrl: 'http://localhost:3001',
  },
};

export function appReducer(state: AppState, action: AppAction): AppState {
  switch (action.type) {
    case 'SET_INPUT':
      return {
        ...state,
        [action.section]: {
          ...state[action.section],
          input: action.payload,
        },
      };

    case 'SET_PROCESSING':
      return {
        ...state,
        [action.section]: {
          ...state[action.section],
          isProcessing: action.payload,
        },
      };

    case 'SET_AI_RESPONSES':
      return {
        ...state,
        [action.section]: {
          ...state[action.section],
          aiResponses: action.payload,
        },
      };

    case 'SET_VARIATIONS':
      return {
        ...state,
        [action.section]: {
          ...state[action.section],
          variations: action.payload,
        },
      };

    case 'SET_SELECTED_VARIATION':
      return {
        ...state,
        [action.section]: {
          ...state[action.section],
          selectedVariation: action.payload,
        },
      };

    case 'ADD_ITERATION':
      return {
        ...state,
        [action.section]: {
          ...state[action.section],
          iterationHistory: [
            ...state[action.section].iterationHistory,
            action.payload,
          ],
        },
      };

    case 'UPDATE_MODEL_STATUS':
      return {
        ...state,
        [action.section]: {
          ...state[action.section],
          currentStatus: {
            ...state[action.section].currentStatus,
            modelStatuses: {
              ...state[action.section].currentStatus.modelStatuses,
              [action.model]: action.status,
            },
          },
        },
      };

    case 'UPDATE_SYNTHESIS_STATUS':
      return {
        ...state,
        [action.section]: {
          ...state[action.section],
          currentStatus: {
            ...state[action.section].currentStatus,
            synthesisStatus: action.status,
          },
        },
      };

    case 'SET_PROCESSING_PHASE':
      return {
        ...state,
        [action.section]: {
          ...state[action.section],
          currentStatus: {
            ...state[action.section].currentStatus,
            phase: action.phase,
          },
        },
      };

    case 'SET_API_KEYS':
      return {
        ...state,
        apiKeys: {
          ...state.apiKeys,
          ...action.payload,
        },
      };

    case 'SET_THEME':
      return {
        ...state,
        settings: {
          ...state.settings,
          theme: action.payload,
        },
      };

    case 'SET_PROXY_URL':
      return {
        ...state,
        settings: {
          ...state.settings,
          proxyUrl: action.payload,
        },
      };

    case 'RESET_SECTION':
      return {
        ...state,
        [action.section]: {
          ...initialSectionState,
        },
      };

    case 'TRANSFER_TO_SECTION2':
      return {
        ...state,
        section2: {
          ...state.section2,
          input: action.payload,
        },
      };

    default:
      return state;
  }
}

export default appReducer;
