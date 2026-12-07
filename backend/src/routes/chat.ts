import type { FastifyInstance } from "fastify";
import { z } from "zod";
import type { Env } from "../config/env.js";
import { buildInstructions } from "../ai/personality.js";

const body = z.object({
  conversationId: z.string().uuid().optional(),
  message: z.string().min(1).max(4000),
  assistantName: z.string().min(1).max(40).default("NOVA"),
  personality: z.string().max(500).optional(),
});

type ResponsesOutput = { output?: { type: string; content?: { type: string; text?: string }[] }[] };

function extractText(r: ResponsesOutput): string {
  return (r.output ?? [])
    .filter((o) => o.type === "message")
    .flatMap((o) => o.content ?? [])
    .filter((c) => c.type === "output_text" && typeof c.text === "string")
    .map((c) => c.text)
    .join("");
}

export async function chatRoutes(app: FastifyInstance, env: Env) {
  app.post("/api/v1/ai/chat", async (req, reply) => {
    const parsed = body.safeParse(req.body);
    if (!parsed.success) return reply.code(400).send({ error: "invalid_request", details: parsed.error.issues });
    const b = parsed.data;
    const db = req.db!;
    const userId = req.user!.id;

    // Conversation (RLS guarantees the user can only touch their own rows)
    let conversationId = b.conversationId;
    if (!conversationId) {
      const { data, error } = await db.from("conversations").insert({ user_id: userId, title: b.message.slice(0, 60) }).select("id").single();
      if (error || !data) return reply.code(500).send({ error: "db_error" });
      conversationId = data.id as string;
    }

    const { data: history, error: hErr } = await db
      .from("messages").select("role, content").eq("conversation_id", conversationId)
      .order("created_at", { ascending: false }).limit(20);
    if (hErr) return reply.code(404).send({ error: "conversation_not_found" });

    const input = [...(history ?? []).reverse(), { role: "user", content: b.message }];

    const res = await fetch("https://api.openai.com/v1/responses", {
      method: "POST",
      headers: { Authorization: `Bearer ${env.OPENAI_API_KEY}`, "Content-Type": "application/json" },
      body: JSON.stringify({
        model: env.OPENAI_CHAT_MODEL,
        instructions: buildInstructions(b),
        input,
        store: false,
      }),
    });
    if (!res.ok) {
      req.log.error({ status: res.status }, "chat upstream failed");
      return reply.code(502).send({ error: "upstream_error", message: "AI service failed" });
    }
    const reply_text = extractText((await res.json()) as ResponsesOutput);
    if (!reply_text) return reply.code(502).send({ error: "empty_response" });

    await db.from("messages").insert([
      { conversation_id: conversationId, user_id: userId, role: "user", content: b.message },
      { conversation_id: conversationId, user_id: userId, role: "assistant", content: reply_text },
    ]);
    return { conversationId, reply: reply_text };
  });
}
