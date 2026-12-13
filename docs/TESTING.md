# How to test CreatorDNA

There are 3 levels: automated tests (2 minutes), the app on your phone in demo mode (15 minutes, no keys or money needed), and live AI + subscriptions (before launch).


## iPhone (web demo, free)

1. Open https://aplawat.github.io/creatordna/ in Safari.
2. Tap Share → **Add to Home Screen** to open it like an app.
3. Test onboarding, Creator DNA, Ideas, Sameness Radar, Scripts and Hook Lab (steps below). Studio (camera, editor) needs the native iOS/Android build.
4. Data is stored in Safari for this site; clearing website data resets the app.

## 1. Automated tests

Requirements: [Flutter SDK](https://docs.flutter.dev/get-started/install) and Node.js 18+.

```bash
cd app
flutter pub get
flutter analyze      # expect: No issues found
flutter test         # unit + widget tests
cd ../worker
npm test             # proxy tests (fetch is mocked, no keys needed)
```

What they cover:

| Test file | Covers |
|---|---|
| `app/test/logic_test.dart` | Caption/voice analysis, originality score, clustering, hook scorer, SRT captions, caption chunking and remapping after cuts, FFmpeg command building and silence parsing, AI JSON parsing |
| `app/test/app_state_test.dart` | Local storage survives restart, free quotas, Pro unlock, demo mode, delete all data |
| `app/test/app_flow_test.dart` | Onboarding → DNA → home, idea generation + quota use, Sameness Radar on screen, demo script writer |
| `worker/test/worker.test.js` | App-key check, Gemini/YouTube proxying, embeddings, transcription, rate-limit mapping |

## 2. Install on your Android phone (demo mode)

1. Get the APK: download `creatordna-arm64.apk` (attached in the Devin session or a GitHub release), or build it with `cd app && flutter build apk --release --split-per-abi` (needs JDK 21; output: `app/build/app/outputs/flutter-apk/app-arm64-v8a-release.apk`, works on almost all phones from 2017 on).
2. Copy it to your phone (Google Drive, USB or WhatsApp to yourself) and tap it. Allow **Install unknown apps** for that app when Android asks.
3. Or with USB debugging on: `flutter install` or `adb install app-arm64-v8a-release.apk`.

Without a backend the app runs in **demo mode**: AI answers come from built-in templates, so everything can be clicked through offline. Real AI quality needs step 3.

### Manual test checklist

Tick each one. If something fails, note the step, what you expected and what happened, and take a screenshot.

**Onboarding / Creator DNA**
- [ ] First launch shows "Welcome to CreatorDNA".
- [ ] Tapping "Build my Creator DNA" with an empty name or niche shows a validation error.
- [ ] Fill name, niche (e.g. "Home workouts"), audience, and paste 3-5 of your real captions (one blank line between each). Tap Build → you land on the Ideas tab.
- [ ] **My DNA** tab shows voice traits, hook patterns, pillars, a differentiator and caption stats that match your captions (e.g. emoji-heavy captions → "Emoji-expressive").
- [ ] Close and reopen the app → you are still logged in and the DNA is still there.

**Ideas**
- [ ] Type a brain dump (e.g. "my knee injury last year") and tap "Generate 5 ideas" → 5 idea cards appear.
- [ ] Save one idea (bookmark) and tap the "Saved" filter chip → only saved ideas show.
- [ ] Generate again until the free limit (5/day) → the Pro paywall opens.

**Sameness Radar**
- [ ] Enter "5 fitness tips nobody tells you" → low score, verdict "Saturated", and clusters of similar titles.
- [ ] Enter something personal and specific → higher score.
- [ ] Tap an angle shift → the script writer opens for that angle.
- [ ] 4th check in a day → paywall (free limit 3/day).

**Scripts & Hook Lab**
- [ ] From an idea tap "Write script" → hooks with scores, script, CTA, shot list and caption appear.
- [ ] Pick a different hook; type your own hook and tap the score icon → it is added with a score and tips.
- [ ] Tap "Make it shorter" → the script changes. Edit text, go back → the Scripts tab keeps your edits.
- [ ] Copy caption → paste in Notes to confirm.

**Teleprompter (real phone only)**
- [ ] "Film with teleprompter" asks for camera + microphone permission.
- [ ] Press record → script scrolls; speed and font sliders work; stop → "Take 1 saved".
- [ ] Record a second take, then tap "Edit →".

**Editor (real phone only)**
- [ ] Both takes are listed; tapping one previews it.
- [ ] "AI rough cut" → after processing the preview plays one video with long pauses removed.
- [ ] Switch format between Reels, Shorts and YT 16:9.
- [ ] "Auto captions" in demo mode adds sample captions; tap one to edit or delete it.
- [ ] "Export" → share sheet opens; save to Files/Photos and check the video is 9:16 with captions burned in.
- [ ] Studio tab → "New from gallery" imports existing videos into a new project.

**Paywall & settings**
- [ ] Paywall lists Pro benefits. In debug builds a "Developer: unlock Pro" button lets you test Pro without paying. After unlocking, limits disappear.
- [ ] Settings → "Delete all my data" → back to onboarding.
- [ ] Airplane mode: demo mode features still work.

## 3. Live AI and real subscriptions (before launch)

**Live AI** (free): deploy the worker (docs/LAUNCH.md, step 1). In **My DNA → ⚙ Settings** paste the Worker URL and App key and tap "Save & test connection" → "Connected". Then repeat the checklist: ideas should be specific to your captions, Radar uses real YouTube Shorts titles, and Auto captions transcribe your actual speech.

**Subscriptions** (needs Play Console, $25 once):
1. Upload the release build to an **Internal testing** track (docs/LAUNCH.md, step 3).
2. In Play Console → Settings → **License testing**, add your Gmail. License testers are not charged, and renewals are sped up (a monthly plan renews about every 5 minutes) so you can watch the trial → paid → renew → cancel cycle.
3. Install from the internal-testing link (sideloaded APKs can't buy), open the paywall: the button should show "Start free trial • then $X / month".
4. Subscribe → limits are removed. Uninstall/reinstall → "Restore purchases" brings Pro back.
5. Cancel in Play Store → Subscriptions; after expiry Pro goes away on next launch.

## Known limits of the MVP

- Instagram import is not available (Meta's API requires business review). Paste captions instead.
- Pro status is checked on the device only; add server-side receipt validation before scaling.
- Long videos (5+ minutes) process slowly on low-end phones because editing runs on the device.
