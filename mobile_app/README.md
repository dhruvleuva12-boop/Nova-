# NOVA mobile app (Flutter, Android)

STATUS: source code written but NOT yet compiled, analyzed, tested or run
(the environment that wrote it has no Flutter SDK / pub.dev access).
Expect a few compile fixes on first run - send me the errors.

## One-time setup (run in this folder, `mobile_app/`)
1. `flutter create --platforms android --project-name nova_assistant --org com.nova .`
   (adds the missing `android/` folder; keeps lib/ and pubspec.yaml)
2. `flutter pub get`
3. Edit `android/app/src/main/AndroidManifest.xml`:
   - inside `<manifest>` add:
     ```xml
     <uses-permission android:name="android.permission.INTERNET"/>
     <uses-permission android:name="android.permission.RECORD_AUDIO"/>
     <uses-permission android:name="android.permission.MODIFY_AUDIO_SETTINGS"/>
     <uses-permission android:name="android.permission.BLUETOOTH" android:maxSdkVersion="30"/>
     <uses-permission android:name="android.permission.BLUETOOTH_CONNECT"/>
     ```
   - on the `<application ...>` tag add `android:usesCleartextTraffic="true"`
     (DEBUG ONLY: lets the phone call your http:// dev backend. Remove for release; use https.)
4. In `android/app/build.gradle(.kts)` make sure `minSdk` is at least 23 (flutter_webrtc requirement).

## Run
Backend running first (`cd ../backend && npm run dev`), then:
```
flutter run \
  --dart-define=SUPABASE_URL=https://YOUR-PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY
```
- Emulator: default base URL http://10.0.2.2:8080 works.
- Physical phone: PC and phone on the same Wi-Fi; in Profile set base URL to http://<PC-LAN-IP>:8080 and tap "Save & test connection".
- The Supabase anon key is a public client key (safe in the app thanks to RLS). Never use the service-role or OpenAI key here.

## Build
`flutter build apk --debug` / `flutter build apk --release` / `flutter build appbundle --release`
(release signing, app icon and splash screen are NOT set up yet).

## What is connected to the backend
| Screen | Backend route | State |
|---|---|---|
| Chat | POST /api/v1/ai/chat | written, untested |
| Voice | POST /api/v1/ai/realtime-session + WebRTC to OpenAI | written, untested |
| Tools list / Calculator | GET /api/v1/tools, POST /api/v1/tools/calculate/run | written, untested |
| Settings test | GET /health | written, untested |
| Chat history list/open/delete | no backend route: reads Supabase tables directly (RLS) | written, untested |
| Login | Supabase Auth (backend has no auth routes) | written, untested |

## Not connected (no backend endpoint yet)
Web/news search, notes, reminders, weather, translation, PDF/document/image AI, calendar, memory,
text-to-speech playback, regenerate response, notifications. These show "Not connected" in the app.
Phone tools (flashlight, battery, open app) are declared on the backend but not wired in the app yet.
Live transcription of the USER's speech needs input transcription enabled in the backend's realtime session config; AI speech transcript works without it.
