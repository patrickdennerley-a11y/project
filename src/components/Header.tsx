import { Settings, Sun, Moon, Zap } from 'lucide-react';
import { useTheme } from '../store/context';

interface HeaderProps {
  onOpenSettings: () => void;
}

export function Header({ onOpenSettings }: HeaderProps) {
  const [theme, toggleTheme] = useTheme();

  return (
    <header className="border-b border-white/10 dark:border-white/10 light:border-black/10 bg-white/5 dark:bg-white/5 light:bg-black/5 backdrop-blur-md">
      <div className="max-w-7xl mx-auto px-4 py-4 flex items-center justify-between">
        {/* Logo and Title */}
        <div className="flex items-center gap-3">
          <div className="w-10 h-10 rounded-xl bg-gradient-to-br from-blue-500 to-purple-600 flex items-center justify-center shadow-lg shadow-blue-500/20">
            <Zap className="w-6 h-6 text-white" />
          </div>
          <div>
            <h1 className="text-xl font-bold text-white dark:text-white light:text-gray-900">
              Multi-AI Orchestrator
            </h1>
            <p className="text-xs text-gray-400 dark:text-gray-400 light:text-gray-600">
              Voice-first AI synthesis
            </p>
          </div>
        </div>

        {/* Actions */}
        <div className="flex items-center gap-2">
          <button
            onClick={toggleTheme}
            className="p-2 rounded-lg hover:bg-white/10 dark:hover:bg-white/10 light:hover:bg-black/10 transition-colors"
            title={`Switch to ${theme === 'dark' ? 'light' : 'dark'} mode`}
          >
            {theme === 'dark' ? (
              <Sun className="w-5 h-5 text-gray-400 hover:text-white" />
            ) : (
              <Moon className="w-5 h-5 text-gray-600 hover:text-gray-900" />
            )}
          </button>
          <button
            onClick={onOpenSettings}
            className="p-2 rounded-lg hover:bg-white/10 dark:hover:bg-white/10 light:hover:bg-black/10 transition-colors"
            title="Settings"
          >
            <Settings className="w-5 h-5 text-gray-400 dark:text-gray-400 light:text-gray-600 hover:text-white dark:hover:text-white light:hover:text-gray-900" />
          </button>
        </div>
      </div>
    </header>
  );
}

export default Header;
