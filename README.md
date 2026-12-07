# NOVA Personal AI Assistant
Status: backend foundation + Supabase schema (verified: typecheck + 10 unit tests).
NOT yet built: Flutter app, web search, memory/notes/reminders routes, file upload, APK/AAB.

## Run the backend
1. Install Node.js LTS.  2. In Supabase SQL Editor run `supabase/migrations/0001_init.sql`.
3. `cd backend && cp .env.example .env` and fill the values (never commit .env).
4. `npm install && npm run dev`  → http://localhost:8080/health
Tests: `npm test`   Typecheck: `npm run typecheck`
