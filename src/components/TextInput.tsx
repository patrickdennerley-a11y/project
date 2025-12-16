import { useState, useCallback } from 'react';
import { X, Type } from 'lucide-react';

interface TextInputProps {
  value: string;
  onChange: (value: string) => void;
  placeholder?: string;
  disabled?: boolean;
  maxLength?: number;
}

export function TextInput({
  value,
  onChange,
  placeholder = 'Enter your prompt here...',
  disabled = false,
  maxLength = 10000,
}: TextInputProps) {
  const [isFocused, setIsFocused] = useState(false);

  const handleClear = useCallback(() => {
    onChange('');
  }, [onChange]);

  const wordCount = value.trim() ? value.trim().split(/\s+/).length : 0;
  const charCount = value.length;

  return (
    <div className="w-full">
      <div
        className={`
          relative rounded-lg border transition-all duration-200
          ${
            isFocused
              ? 'border-blue-500/50 ring-2 ring-blue-500/20'
              : 'border-white/10 dark:border-white/10 light:border-black/10'
          }
          ${disabled ? 'opacity-50' : ''}
        `}
      >
        <textarea
          value={value}
          onChange={(e) => onChange(e.target.value)}
          onFocus={() => setIsFocused(true)}
          onBlur={() => setIsFocused(false)}
          placeholder={placeholder}
          disabled={disabled}
          maxLength={maxLength}
          className={`
            w-full min-h-[120px] px-4 py-3 bg-transparent rounded-lg resize-y
            text-white dark:text-white light:text-gray-900
            placeholder-gray-500
            focus:outline-none
            ${disabled ? 'cursor-not-allowed' : ''}
          `}
          rows={4}
        />

        {/* Clear button */}
        {value && !disabled && (
          <button
            onClick={handleClear}
            className="absolute top-3 right-3 p-1 rounded hover:bg-white/10 dark:hover:bg-white/10 light:hover:bg-black/10 transition-colors"
            title="Clear input"
          >
            <X className="w-4 h-4 text-gray-400" />
          </button>
        )}
      </div>

      {/* Character/Word Count */}
      <div className="flex items-center justify-between mt-2 px-1">
        <div className="flex items-center gap-1 text-xs text-gray-500">
          <Type className="w-3 h-3" />
          <span>{wordCount} words</span>
        </div>
        <span
          className={`text-xs ${
            charCount > maxLength * 0.9 ? 'text-yellow-400' : 'text-gray-500'
          }`}
        >
          {charCount.toLocaleString()} / {maxLength.toLocaleString()}
        </span>
      </div>
    </div>
  );
}

export default TextInput;
