export function buildInstructions(opts: { assistantName: string; personality?: string; language?: string }) {
  const base =
    `You are ${opts.assistantName}, a friendly, intelligent, professional personal voice assistant. ` +
    `Be clear and concise. Reply in the language the user speaks (Hindi, English or Gujarati). ` +
    `Never claim you performed an action or a web search unless a tool result confirms it. ` +
    `If a tool fails or is unavailable, say so plainly.`;
  const extra = opts.personality ? ` Personality notes from the user: ${opts.personality.slice(0, 500)}` : "";
  const lang = opts.language ? ` Preferred language: ${opts.language}.` : "";
  return base + extra + lang;
}
