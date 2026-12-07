import type { FastifyInstance } from "fastify";
import { createHash } from "node:crypto";
import { z } from "zod";
import type { Env } from "../config/env.js";
import { buildInstructions } from "../ai/personality.js";

const body = z.object({
  assistantName: z.string().min(1).max(40).default("NOVA"),
  personality: z.string().max(500).optional(),
  language: z.enum(["hi", "en", "gu"]).optional(),
  voice: z.string().min(1).max(40).optional(),
});

export async function realtimeRoutes(app: FastifyInstance, env: Env) {
  app.post("/api/v1/ai/realtime-session", async (req, reply) => {
    const parsed = body.safeParse(req.body ?? {});
    if (!parsed.success) return reply.code(400).send({ error: "invalid_request", details: parsed.error.issues });
    const b = parsed.data;

    const session = {
      session: {
        type: "realtime",
        model: env.OPENAI_REALTIME_MODEL,
        instructions: buildInstructions(b),
        audio: { output: { voice: b.voice ?? env.OPENAI_REALTIME_VOICE } },
      },
    };

    // Docs: ephemeral keys are minted via POST /v1/realtime/client_secrets, and the
    // OpenAI-Safety-Identifier header should be set on this server-side request.
    const res = await fetch("https://api.openai.com/v1/realtime/client_secrets", {
      method: "POST",
      headers: {
        Authorization: `Bearer ${env.OPENAI_API_KEY}`,
        "Content-Type": "application/json",
        "OpenAI-Safety-Identifier": createHash("sha256").update(req.user!.id).digest("hex"),
      },
      body: JSON.stringify(session),
    });

    if (!res.ok) {
      req.log.error({ status: res.status }, "realtime client_secrets failed");
      return reply.code(502).send({ error: "upstream_error", message: "Could not start voice session" });
    }
    const data = (await res.json()) as { value?: string; expires_at?: number };
    if (!data.value) return reply.code(502).send({ error: "upstream_error", message: "No client secret returned" });

    // Client then POSTs its SDP offer to https://api.openai.com/v1/realtime/calls with this ephemeral key.
    return { clientSecret: data.value, expiresAt: data.expires_at ?? null, sdpUrl: "https://api.openai.com/v1/realtime/calls" };
  });
}
