import { Check, X, Loader2 } from 'lucide-react';
import type { ModelStatus } from '../types';

interface StatusIndicatorProps {
  status: ModelStatus;
  size?: 'sm' | 'md' | 'lg';
}

export function StatusIndicator({ status, size = 'md' }: StatusIndicatorProps) {
  const sizeClasses = {
    sm: 'w-4 h-4',
    md: 'w-5 h-5',
    lg: 'w-6 h-6',
  };

  const iconSize = sizeClasses[size];

  switch (status) {
    case 'loading':
      return (
        <div className={`${iconSize} text-blue-400`}>
          <Loader2 className="w-full h-full animate-spin" />
        </div>
      );
    case 'complete':
      return (
        <div className={`${iconSize} text-green-400`}>
          <Check className="w-full h-full" />
        </div>
      );
    case 'error':
      return (
        <div className={`${iconSize} text-red-400`}>
          <X className="w-full h-full" />
        </div>
      );
    case 'pending':
    default:
      return (
        <div
          className={`${iconSize} rounded-full border-2 border-gray-500 opacity-50`}
        />
      );
  }
}

export default StatusIndicator;
