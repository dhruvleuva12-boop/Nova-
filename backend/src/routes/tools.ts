import type { FastifyInstance } from "fastify";
import { z } from "zod";
import { listTools, runTool } from "../tools/registry.js";

const runBody = z.object({ input: z.unknown(), confirmed: z.boolean().default(false) });

export async function toolRoutes(app: FastifyInstance) {
  app.get("/api/v1/tools", async () => ({ tools: listTools() }));

  app.post<{ Params: { name: string } }>("/api/v1/tools/:name/run", async (req, reply) => {
    const parsed = runBody.safeParse(req.body ?? {});
    if (!parsed.success) return reply.code(400).send({ error: "invalid_request" });
    const result = await runTool(req.params.name, parsed.data.input, { userId: req.user!.id }, { confirmed: parsed.data.confirmed });
    return reply.code(result.ok ? 200 : result.code === "unknown_tool" ? 404 : 400).send(result);
  });
}
