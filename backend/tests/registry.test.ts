import { describe, it, expect } from "vitest";
import { z } from "zod";
import { registerTool, runTool, listTools } from "../src/tools/registry.js";
import { extractBearer } from "../src/security/auth.js";
import { loadEnv } from "../src/config/env.js";

const ctx = { userId: "u1" };

registerTool({
  name: "test_sensitive",
  description: "needs confirmation",
  schema: z.object({ x: z.number() }),
  runsOn: "server",
  requiresConfirmation: true,
  execute: async ({ x }) => x * 2,
});

describe("tool registry", () => {
  it("runs calculate", async () => {
    const r = await runTool("calculate", { expression: "6*7" }, ctx);
    expect(r).toEqual({ ok: true, data: { expression: "6*7", result: 42 } });
  });
  it("validates input", async () => {
    const r = await runTool("calculate", { expression: 5 }, ctx);
    expect(r.ok).toBe(false);
    if (!r.ok) expect(r.code).toBe("validation");
  });
  it("blocks sensitive tools without confirmation", async () => {
    const r = await runTool("test_sensitive", { x: 2 }, ctx);
    expect(r.ok === false && r.code).toBe("confirmation_required");
    const ok = await runTool("test_sensitive", { x: 2 }, ctx, { confirmed: true });
    expect(ok).toEqual({ ok: true, data: 4 });
  });
  it("refuses to run device tools on the server", async () => {
    const r = await runTool("toggle_flashlight", { on: true }, ctx);
    expect(r.ok === false && r.code).toBe("forbidden");
  });
  it("reports unknown tools and lists schemas", async () => {
    const r = await runTool("rm_rf", {}, ctx);
    expect(r.ok === false && r.code).toBe("unknown_tool");
    expect(listTools().find((t) => t.name === "calculate")?.parameters).toBeTruthy();
  });
});

describe("auth + env helpers", () => {
  it("extracts bearer tokens", () => {
    expect(extractBearer("Bearer abc")).toBe("abc");
    expect(extractBearer("Basic abc")).toBeNull();
    expect(extractBearer(undefined)).toBeNull();
  });
  it("fails fast on missing env", () => {
    expect(() => loadEnv({} as NodeJS.ProcessEnv)).toThrow(/OPENAI_API_KEY/);
  });
});
