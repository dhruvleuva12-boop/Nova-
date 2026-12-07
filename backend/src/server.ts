import Fastify from "fastify";
import cors from "@fastify/cors";
import helmet from "@fastify/helmet";
import rateLimit from "@fastify/rate-limit";
import { loadEnv, type Env } from "./config/env.js";
import { makeAuthHook } from "./security/auth.js";
import { realtimeRoutes } from "./routes/realtime.js";
import { chatRoutes } from "./routes/chat.js";
import { toolRoutes } from "./routes/tools.js";

export async function buildServer(env: Env) {
  const app = Fastify({
    logger: {
      level: "info",
      // never log tokens or message bodies
      redact: ["req.headers.authorization", "req.body"],
    },
    bodyLimit: 256 * 1024,
  });

  await app.register(helmet);
  await app.register(cors, { origin: false }); // native mobile app needs no CORS
  await app.register(rateLimit, { max: 60, timeWindow: "1 minute" });

  app.get("/health", async () => ({ status: "ok" }));

  const requireAuth = makeAuthHook(env);
  await app.register(async (api) => {
    api.addHook("onRequest", requireAuth);
    await realtimeRoutes(api, env);
    await chatRoutes(api, env);
    await toolRoutes(api);
  });

  return app;
}

if (process.argv[1] && import.meta.url.endsWith(process.argv[1].split("/").pop()!)) {
  const env = loadEnv();
  const app = await buildServer(env);
  await app.listen({ port: env.PORT, host: "0.0.0.0" });
}
