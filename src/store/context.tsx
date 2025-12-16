import React, { createContext, useContext, useReducer, useEffect } from 'react';
import { appReducer, initialState } from './reducer';
import type { AppState, AppAction, APIKeys } from '../types';

interface AppContextType {
  state: AppState;
  dispatch: React.Dispatch<AppAction>;
}

const AppContext = createContext<AppContextType | undefined>(undefined);

const API_KEYS_STORAGE_KEY = 'multi-ai-orchestrator-api-keys';
const SETTINGS_STORAGE_KEY = 'multi-ai-orchestrator-settings';

interface AppProviderProps {
  children: React.ReactNode;
}

export function AppProvider({ children }: AppProviderProps) {
  // Initialize state with persisted values
  const [state, dispatch] = useReducer(appReducer, initialState, (initial) => {
    try {
      const storedKeys = localStorage.getItem(API_KEYS_STORAGE_KEY);
      const storedSettings = localStorage.getItem(SETTINGS_STORAGE_KEY);

      return {
        ...initial,
        apiKeys: storedKeys ? JSON.parse(storedKeys) : initial.apiKeys,
        settings: storedSettings
          ? { ...initial.settings, ...JSON.parse(storedSettings) }
          : initial.settings,
      };
    } catch {
      return initial;
    }
  });

  // Persist API keys to localStorage
  useEffect(() => {
    try {
      localStorage.setItem(API_KEYS_STORAGE_KEY, JSON.stringify(state.apiKeys));
    } catch (error) {
      console.warn('Failed to persist API keys:', error);
    }
  }, [state.apiKeys]);

  // Persist settings to localStorage
  useEffect(() => {
    try {
      localStorage.setItem(SETTINGS_STORAGE_KEY, JSON.stringify(state.settings));
    } catch (error) {
      console.warn('Failed to persist settings:', error);
    }
  }, [state.settings]);

  // Apply theme to document
  useEffect(() => {
    if (state.settings.theme === 'dark') {
      document.documentElement.classList.add('dark');
      document.documentElement.classList.remove('light');
    } else {
      document.documentElement.classList.add('light');
      document.documentElement.classList.remove('dark');
    }
  }, [state.settings.theme]);

  return (
    <AppContext.Provider value={{ state, dispatch }}>
      {children}
    </AppContext.Provider>
  );
}

export function useAppContext(): AppContextType {
  const context = useContext(AppContext);
  if (!context) {
    throw new Error('useAppContext must be used within an AppProvider');
  }
  return context;
}

// Convenience hooks for common operations
export function useApiKeys(): [APIKeys, (keys: Partial<APIKeys>) => void] {
  const { state, dispatch } = useAppContext();

  const setApiKeys = (keys: Partial<APIKeys>) => {
    dispatch({ type: 'SET_API_KEYS', payload: keys });
  };

  return [state.apiKeys, setApiKeys];
}

export function useTheme(): ['dark' | 'light', () => void] {
  const { state, dispatch } = useAppContext();

  const toggleTheme = () => {
    dispatch({
      type: 'SET_THEME',
      payload: state.settings.theme === 'dark' ? 'light' : 'dark',
    });
  };

  return [state.settings.theme, toggleTheme];
}

export function useProxyUrl(): [string, (url: string) => void] {
  const { state, dispatch } = useAppContext();

  const setProxyUrl = (url: string) => {
    dispatch({ type: 'SET_PROXY_URL', payload: url });
  };

  return [state.settings.proxyUrl, setProxyUrl];
}

export default AppContext;
