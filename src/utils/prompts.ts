import type { AIResponse, IterationMode } from '../types';

/**
 * Format AI responses for the synthesis prompt
 */
function formatResponsesForSynthesis(responses: AIResponse[]): string {
  return responses
    .filter((r) => r.content && !r.error)
    .map((r) => `### Response from ${r.model} (${r.responseTime}ms)\n${r.content}`)
    .join('\n\n---\n\n');
}

/**
 * Generate the synthesis prompt based on iteration mode
 */
export function generateSynthesisPrompt(
  originalPrompt: string,
  responses: AIResponse[],
  mode: IterationMode,
  previousVariation?: string
): string {
  const formattedResponses = formatResponsesForSynthesis(responses);

  const baseContext = `
# Original Request
${originalPrompt}

# Responses from Multiple AI Models
${formattedResponses}
`;

  let modeInstructions: string;

  switch (mode) {
    case 'initial':
      modeInstructions = `
# Your Task
You are a synthesis expert. Analyze all the responses above for their unique strengths and insights. Each AI model has different capabilities and perspectives.

Your job is to:
1. Identify the best elements from each response
2. Note any unique insights or approaches that only appear in some responses
3. Synthesize these into 2-3 distinct, high-quality variations

Each variation should:
- Combine the strengths of multiple responses
- Have a slightly different approach or emphasis
- Be complete and polished on its own
`;
      break;

    case 'creativity':
      modeInstructions = `
# Current Version to Enhance
${previousVariation || '(No previous version provided)'}

# Fresh Perspectives from AI Models
The responses above provide new ideas and perspectives on how to enhance the current version.

# Your Task
Identify valuable new features, refinements, and creative additions from these fresh perspectives. Your goal is to enhance the current version while preserving what works.

Create 2-3 enhanced variations that:
1. Keep the core strengths of the current version
2. Add valuable new features or refinements from the AI responses
3. Each variation should add value in a different way (e.g., more features vs. better polish vs. creative twist)
`;
      break;

    case 'error-finder':
      modeInstructions = `
# Current Version to Validate
${previousVariation || '(No previous version provided)'}

# Critiques and Analysis from AI Models
The responses above identify potential issues, errors, or improvements for the current version.

# Your Task
Carefully analyze the critiques and identify:
1. Bugs or errors in the current version
2. False premises or incorrect assumptions
3. Logical flaws or inconsistencies
4. Misunderstandings or unclear areas

Create 2-3 corrected/improved variations that:
1. Fix the identified issues
2. Each variation should address issues in a different way or prioritize different fixes
3. Explain briefly what was fixed in each variation
`;
      break;

    default:
      modeInstructions = '';
  }

  const outputFormat = `
# Output Format Requirements
You MUST format your output exactly as follows:
- Use the exact delimiters: ---VARIATION 1---, ---VARIATION 2---, ---VARIATION 3---
- Place NO text before the first delimiter
- Each variation should be complete and standalone

Example format:
---VARIATION 1---
[First variation content here]

---VARIATION 2---
[Second variation content here]

---VARIATION 3---
[Third variation content here]

Now provide your synthesized variations:
`;

  return baseContext + modeInstructions + outputFormat;
}

/**
 * Generate prompts for specific iteration modes
 */
export function generateCreativityPrompt(originalPrompt: string, currentVersion: string): string {
  return `
# Original Request
${originalPrompt}

# Current Version
${currentVersion}

# Your Task
Analyze this current version and suggest enhancements, new features, refinements, and creative additions. Be specific about what could be improved or added. Consider:
- Missing features that would add value
- Ways to make it more elegant or efficient
- Creative twists or alternative approaches
- Edge cases or scenarios not currently handled

Provide detailed, actionable suggestions for enhancement.
`;
}

export function generateErrorFinderPrompt(originalPrompt: string, currentVersion: string): string {
  return `
# Original Request
${originalPrompt}

# Current Version to Validate
${currentVersion}

# Your Task
Critically analyze this version and identify:
1. Any bugs, errors, or mistakes
2. False premises or incorrect assumptions
3. Logical flaws or inconsistencies
4. Areas that are unclear or could be misunderstood
5. Missing validations or edge cases
6. Security concerns (if applicable)

Be thorough and specific. Even if the version looks good, dig deep to find potential issues. Provide specific examples and explain why each issue is problematic.
`;
}
