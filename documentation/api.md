# NOVA API v1
All `/api/v1/*` routes need `Authorization: Bearer <Supabase access token>`.

| Method | Path | Body | Response |
|---|---|---|---|
| GET | /health | – | `{status:"ok"}` (no auth) |
| POST | /api/v1/ai/realtime-session | `{assistantName?, personality?, language?: hi|en|gu, voice?}` | `{clientSecret, expiresAt, sdpUrl}` |
| POST | /api/v1/ai/chat | `{message, conversationId?, assistantName?, personality?}` | `{conversationId, reply}` |
| GET | /api/v1/tools | – | `{tools:[{name, description, runsOn, permission, requiresConfirmation, parameters}]}` |
| POST | /api/v1/tools/:name/run | `{input, confirmed?}` | `{ok:true,data}` or `{ok:false,code,error}` |

Not built yet: search, memory, notes, reminders, files endpoints (later steps).
