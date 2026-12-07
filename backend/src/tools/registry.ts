import { z, type ZodType } from "zod";
import { calculate } from "./calculator.js";

export type ToolContext = { userId: string };
export type ToolResult =
  | { ok: true; data: unknown }
  | { ok: false; error: string; code: "validation" | "forbidden" | "confirmation_required" | "execution" | "unknown_tool" };

export interface ToolDefinition<I = any> {
  name: string;
  description: string;
  schema: ZodType<I>;
  /** Where the tool runs. "device" tools are only *requested* by the backend; the phone executes them. */
  runsOn: "server" | "device";
  /** Android permission the phone must hold (documentation + client check). */
  permission?: string;
  /** Sensitive tools never run without explicit user confirmation. */
  requiresConfirmation: boolean;
  execute: (input: I, ctx: ToolContext) => Promise<unknown>;
}

const tools = new Map<string, ToolDefinition>();

export function registerTool<I>(def: ToolDefinition<I>) {
  if (tools.has(def.name)) throw new Error(`Tool already registered: ${def.name}`);
  tools.set(def.name, def);
}

export function listTools() {
  return [...tools.values()].map((t) => ({
    name: t.name,
    description: t.description,
    runsOn: t.runsOn,
    permission: t.permission ?? null,
    requiresConfirmation: t.requiresConfirmation,
    parameters: z.toJSONSchema(t.schema),
  }));
}

export async function runTool(
  name: string,
  rawInput: unknown,
  ctx: ToolContext,
  opts: { confirmed?: boolean } = {},
): Promise<ToolResult> {
  const tool = tools.get(name);
  if (!tool) return { ok: false, code: "unknown_tool", error: `No such tool: ${name}` };
  if (tool.runsOn === "device")
    return { ok: false, code: "forbidden", error: "Device tools are executed by the phone, not the server" };

  const parsed = tool.schema.safeParse(rawInput);
  if (!parsed.success) return { ok: false, code: "validation", error: parsed.error.issues.map((i) => i.message).join("; ") };

  if (tool.requiresConfirmation && !opts.confirmed)
    return { ok: false, code: "confirmation_required", error: `User confirmation required for ${name}` };

  try {
    return { ok: true, data: await tool.execute(parsed.data, ctx) };
  } catch (e) {
    return { ok: false, code: "execution", error: e instanceof Error ? e.message : "Tool failed" };
  }
}

// ---- Built-in tools ----
registerTool({
  name: "calculate",
  description: "Evaluate a math expression. Supports + - * / % ^, parentheses, sqrt sin cos tan log ln abs exp, pi, e.",
  schema: z.object({ expression: z.string().min(1).max(200) }),
  runsOn: "server",
  requiresConfirmation: false,
  execute: async ({ expression }) => ({ expression, result: calculate(expression) }),
});

// Device tools: declared so the AI knows they exist; the Flutter app implements them (Step 9).
registerTool({
  name: "toggle_flashlight",
  description: "Turn the phone flashlight on or off.",
  schema: z.object({ on: z.boolean() }),
  runsOn: "device",
  permission: "android.permission.CAMERA",
  requiresConfirmation: false,
  execute: async () => { throw new Error("device tool"); },
});
registerTool({
  name: "get_battery_info",
  description: "Get the phone battery level and charging state.",
  schema: z.object({}),
  runsOn: "device",
  requiresConfirmation: false,
  execute: async () => { throw new Error("device tool"); },
});
