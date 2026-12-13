# CreatorDNA
n**Live web demo** (open on iPhone or Android, then Share → Add to Home Screen): https://aplawat.github.io/creatordna/ — Studio (camera + editor) needs the native app.

**An AI content studio that makes every creator sound like themselves, not like everyone else.**

CreatorDNA helps Instagram Reels and YouTube Shorts creators go from *"I have no ideas"* to a finished, captioned vertical video, with every idea, script and edit tuned to their own voice and checked for originality against what the rest of the niche is posting.

## Why it's different

| Problem creators have | What other apps do | CreatorDNA |
|---|---|---|
| Ideas all sound generic | ChatGPT gives the same ideas to everyone | **Creator DNA**: learns your voice, hook patterns and pillars from your own captions/videos, and all output uses it |
| "Everyone in my niche posts the same thing" | Nothing measures it | **Sameness Radar**: 0-100 originality score against top Shorts in your niche, saturated clusters and 3 angle shifts only you can take |
| Hooks flop | Guesswork | **Hook Lab**: AI hooks plus an explainable hook score and tips |
| Filming takes many takes | Separate teleprompter apps | **Teleprompter camera** with scrolling script |
| Editing takes hours | CapCut, manual cuts | **On-device AI rough cut**: joins takes, removes pauses, auto-captions, reframes to 9:16, exports for Reels/Shorts |
| 5-8 apps for one video | - | **One flow**: idea → radar → script → film → edit → export |

## Features (MVP)

- Onboarding that builds a **Creator DNA** from pasted captions/scripts and (optionally) your public YouTube uploads
- **Idea engine**: 5 ideas at a time from your niche, pillars and an optional brain dump, each with "why only you can make this"
- **Sameness Radar** with originality score, saturation clusters and angle shifts
- **Script writer + Hook Lab**: scored hooks, rewrite buttons (shorter, more personal, funnier, simpler), shot list, caption and hashtags
- **Teleprompter camera** with speed/font controls and multi-take recording
- **On-device editor (FFmpeg)**: join clips, silence removal, AI captions (editable), 9:16 / 16:9 reframing, burned-in captions, share to Instagram/YouTube
- **Freemium**: 5 ideas/day, 3 Radar checks/day, 3 exports/month free; Pro is unlimited, with a 7-day free trial and then a monthly or yearly subscription (store billing)
- **Demo mode**: the whole app works offline with a built-in sample AI, so it can be tested with no API keys

## Architecture

```
Flutter app (Android/iOS)                      Cloudflare Worker (free tier)
├─ UI: Ideas · Radar · Scripts · Studio · DNA   ├─ /v1/generate   -> Gemini (JSON)
├─ AppState (Provider + SharedPreferences)       ├─ /v1/transcribe -> Gemini audio
├─ Logic (pure Dart, unit tested)                ├─ /v1/embed      -> Gemini embeddings
│   text_stats · originality · hook_scorer       ├─ /v1/youtube/*  -> YouTube Data API
│   captions · ffmpeg_commands · prompts         └─ API keys stay server-side; X-App-Key check
├─ Services
│   AiClient: ProxyAiClient | DemoAiClient (offline)
│   VideoService: FFmpegKit on-device
│   SubscriptionService: in_app_purchase (Play/App Store)
└─ All user data stays on the device
```

- **Local-first**: no database or user accounts; data never leaves the phone except text/audio sent to AI when the user taps an AI action.
- **Zero fixed infra cost**: Cloudflare Workers free tier, Gemini API free tier and the YouTube Data API free quota; video processing runs on the phone.
- **Explainable scoring**: originality uses embeddings when available and falls back to keyword (Jaccard) similarity offline.

## Tech stack

Flutter 3 / Dart 3 · Provider · SharedPreferences · ffmpeg_kit_flutter_new · camera · video_player · image_picker · in_app_purchase · share_plus · Cloudflare Workers (JS) · Google Gemini · YouTube Data API v3

## Project layout

```
app/      Flutter app (lib/, test/)
worker/   Cloudflare Worker proxy (src/, test/)
docs/     Testing, launch, privacy policy, terms
```

## Quick start

```bash
cd app
flutter pub get
flutter test                 # unit + widget tests
flutter run                  # demo mode, no keys needed
flutter build apk --release --split-per-abi  # needs JDK 21 (AGP 9); use app-arm64-v8a-release.apk for phones
```

Live AI: deploy `worker/` (see [docs/LAUNCH.md](docs/LAUNCH.md)) and either build with
`--dart-define=CDNA_PROXY_URL=https://... --dart-define=CDNA_APP_KEY=...` or paste the URL/key in **My DNA → Settings**.

- Testing guide: [docs/TESTING.md](docs/TESTING.md)
- Store launch and subscriptions: [docs/LAUNCH.md](docs/LAUNCH.md)
