import React from 'react';
import { Mic, MicOff, Square, AlertCircle } from 'lucide-react';
import { useVoiceInput } from '../hooks/useVoiceInput';

interface VoiceInputProps {
  onTranscript: (text: string) => void;
  disabled?: boolean;
}

export function VoiceInput({ onTranscript, disabled = false }: VoiceInputProps) {
  const {
    isListening,
    transcript,
    isSupported,
    error,
    startListening,
    stopListening,
    resetTranscript,
  } = useVoiceInput();

  // Update parent when transcript changes
  React.useEffect(() => {
    if (transcript) {
      onTranscript(transcript);
    }
  }, [transcript, onTranscript]);

  const handleToggle = () => {
    if (isListening) {
      stopListening();
    } else {
      resetTranscript();
      startListening();
    }
  };

  if (!isSupported) {
    return (
      <div className="text-center p-4">
        <div className="inline-flex items-center gap-2 px-4 py-2 rounded-lg bg-yellow-500/10 border border-yellow-500/20 text-yellow-400">
          <AlertCircle className="w-5 h-5" />
          <span className="text-sm">
            Voice input not supported in this browser. Please use Chrome, Edge, or Safari.
          </span>
        </div>
      </div>
    );
  }

  return (
    <div className="flex flex-col items-center gap-4">
      {/* Main Voice Button */}
      <div className="relative">
        {/* Pulse animation when listening */}
        {isListening && (
          <>
            <div className="absolute inset-0 rounded-full bg-blue-500/30 animate-ping" />
            <div className="absolute inset-0 rounded-full bg-blue-500/20 animate-pulse" />
          </>
        )}
        <button
          onClick={handleToggle}
          disabled={disabled}
          className={`
            relative w-20 h-20 rounded-full flex items-center justify-center transition-all duration-300
            ${
              isListening
                ? 'bg-gradient-to-br from-red-500 to-red-600 shadow-lg shadow-red-500/30 mic-button-glow'
                : 'bg-gradient-to-br from-blue-500 to-purple-600 shadow-lg shadow-blue-500/30 hover:shadow-blue-500/50'
            }
            ${disabled ? 'opacity-50 cursor-not-allowed' : 'cursor-pointer hover:scale-105'}
          `}
          title={isListening ? 'Stop recording' : 'Start recording'}
        >
          {isListening ? (
            <Square className="w-8 h-8 text-white" />
          ) : (
            <Mic className="w-8 h-8 text-white" />
          )}
        </button>
      </div>

      {/* Status Text */}
      <p className="text-sm text-gray-400 dark:text-gray-400 light:text-gray-600">
        {isListening ? (
          <span className="flex items-center gap-2">
            <span className="w-2 h-2 bg-red-500 rounded-full animate-pulse" />
            Listening... Click to stop
          </span>
        ) : (
          'Click to start voice input'
        )}
      </p>

      {/* Error Message */}
      {error && (
        <div className="flex items-center gap-2 px-3 py-2 rounded-lg bg-red-500/10 border border-red-500/20 text-red-400 text-sm">
          <MicOff className="w-4 h-4" />
          {error}
        </div>
      )}

      {/* Live Transcript Preview */}
      {transcript && (
        <div className="w-full max-w-md p-3 rounded-lg bg-white/5 dark:bg-white/5 light:bg-black/5 border border-white/10 dark:border-white/10 light:border-black/10">
          <p className="text-xs text-gray-500 mb-1">Transcript:</p>
          <p className="text-sm text-white dark:text-white light:text-gray-900">{transcript}</p>
        </div>
      )}
    </div>
  );
}

export default VoiceInput;
