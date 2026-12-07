import type { FastifyReply, FastifyRequest } from "fastify";
import { createClient, type SupabaseClient, type User } from "@supabase/supabase-js";
import type { Env } from "../config/env.js";

declare module "fastify" {
  interface FastifyRequest {
    user?: User;
    db?: SupabaseClient; // user-scoped client: Row Level Security applies
  }
}

export function extractBearer(header: string | undefined): string | null {
  if (!header) return null;
  const [scheme, token] = header.split(" ");
  if (scheme?.toLowerCase() !== "bearer" || !token) return null;
  return token;
}

export function makeAuthHook(env: Env) {
  return async function requireAuth(req: FastifyRequest, reply: FastifyReply) {
    const token = extractBearer(req.headers.authorization);
    if (!token) return reply.code(401).send({ error: "missing_token" });

    const db = createClient(env.SUPABASE_URL, env.SUPABASE_ANON_KEY, {
      global: { headers: { Authorization: `Bearer ${token}` } },
      auth: { persistSession: false, autoRefreshToken: false },
    });
    const { data, error } = await db.auth.getUser(token);
    if (error || !data.user) return reply.code(401).send({ error: "invalid_token" });

    req.user = data.user;
    req.db = db;
  };
}
