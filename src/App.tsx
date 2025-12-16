import { useState, useCallback, useEffect } from 'react';
import { Header } from './components/Header';
import { Section } from './components/Section';
import { SettingsModal } from './components/SettingsModal';
import { ErrorBoundary } from './components/ErrorBoundary';
import { AppProvider, useApiKeys } from './store/context';

function AppContent() {
  const [isSettingsOpen, setIsSettingsOpen] = useState(false);
  const [section2Input, setSection2Input] = useState('');
  const [apiKeys] = useApiKeys();

  // Handle transfer from Section 1 to Section 2
  const handleTransferToSection2 = useCallback((content: string) => {
    setSection2Input(content);
    // Scroll to Section 2 on mobile
    const section2 = document.getElementById('section-2');
    if (section2) {
      section2.scrollIntoView({ behavior: 'smooth' });
    }
  }, []);

  // Check if any API keys are configured
  const hasApiKeys = Object.values(apiKeys).some((key) => key);

  // Show settings prompt if no keys configured
  const showSettingsPrompt = !hasApiKeys;

  return (
    <div className="min-h-screen bg-dark-900 dark:bg-dark-900 light:bg-gray-100 text-white dark:text-white light:text-gray-900 flex flex-col">
      {/* Header */}
      <Header onOpenSettings={() => setIsSettingsOpen(true)} />

      {/* Settings Prompt */}
      {showSettingsPrompt && (
        <div className="bg-blue-500/10 border-b border-blue-500/20 px-4 py-3">
          <div className="max-w-7xl mx-auto flex items-center justify-between">
            <p className="text-sm text-blue-400">
              Welcome! Configure your API keys to get started.
            </p>
            <button
              onClick={() => setIsSettingsOpen(true)}
              className="px-4 py-1.5 text-sm font-medium bg-blue-500/20 hover:bg-blue-500/30 text-blue-400 rounded-lg transition-colors"
            >
              Open Settings
            </button>
          </div>
        </div>
      )}

      {/* Main Content */}
      <main className="flex-1 flex flex-col lg:flex-row">
        {/* Section 1: Instruction Generator */}
        <div className="flex-1 border-b lg:border-b-0 lg:border-r border-white/10 dark:border-white/10 light:border-black/10">
          <Section
            title="Instruction Generator"
            description="Craft and refine the perfect prompt using voice or text input"
            isInstructionGenerator
            onTransferToSection2={handleTransferToSection2}
          />
        </div>

        {/* Divider */}
        <div className="hidden lg:flex items-center justify-center w-0 relative">
          <div className="absolute h-16 w-8 flex items-center justify-center">
            <div className="h-full w-px bg-gradient-to-b from-transparent via-blue-500/50 to-transparent" />
          </div>
        </div>

        {/* Section 2: Execution Chat */}
        <div id="section-2" className="flex-1">
          <SectionWithPrefilledInput
            initialInput={section2Input}
            onInputUsed={() => setSection2Input('')}
          />
        </div>
      </main>

      {/* Footer */}
      <footer className="border-t border-white/10 dark:border-white/10 light:border-black/10 bg-white/5 dark:bg-white/5 light:bg-black/5 px-4 py-3">
        <div className="max-w-7xl mx-auto flex items-center justify-between text-xs text-gray-500">
          <div className="flex items-center gap-4">
            <span>Multi-AI Orchestrator</span>
            <span className="hidden sm:inline">•</span>
            <span className="hidden sm:inline">
              {Object.entries(apiKeys).filter(([k, v]) => v && k !== 'anthropicOpus').length}/5 APIs Connected
            </span>
          </div>
          <div className="flex items-center gap-2">
            <span>Ctrl+Enter to run</span>
            <span>•</span>
            <span>1-3 to select variation</span>
          </div>
        </div>
      </footer>

      {/* Settings Modal */}
      <SettingsModal
        isOpen={isSettingsOpen}
        onClose={() => setIsSettingsOpen(false)}
      />
    </div>
  );
}

// Wrapper component to handle prefilled input for Section 2
interface SectionWithPrefilledInputProps {
  initialInput: string;
  onInputUsed: () => void;
}

function SectionWithPrefilledInput({ initialInput, onInputUsed }: SectionWithPrefilledInputProps) {
  // Track when we receive new input to transfer
  useEffect(() => {
    if (initialInput) {
      // Signal that the input has been used/acknowledged
      onInputUsed();
    }
  }, [initialInput, onInputUsed]);

  return (
    <Section
      title="Execution Chat"
      description="Execute refined instructions and generate your deliverable"
    />
  );
}

function App() {
  return (
    <ErrorBoundary>
      <AppProvider>
        <AppContent />
      </AppProvider>
    </ErrorBoundary>
  );
}

export default App;
