/**
 * Parse the middleman AI output into separate variations
 * Uses standardized delimiters: ---VARIATION N---
 */
export function parseVariations(content: string): string[] {
  if (!content || typeof content !== 'string') {
    return [];
  }

  // Split by the variation delimiter pattern
  const variationPattern = /---VARIATION\s*\d+---/gi;
  const parts = content.split(variationPattern);

  // Filter out empty strings and trim whitespace
  const variations = parts
    .map((part) => part.trim())
    .filter((part) => part.length > 0);

  // If no variations found (parsing failed), return entire content as single variation
  if (variations.length === 0 && content.trim().length > 0) {
    return [content.trim()];
  }

  // Return at most 3 variations
  return variations.slice(0, 3);
}

export default parseVariations;
