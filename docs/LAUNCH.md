# Launch guide: live AI, Google Play, subscriptions

Fixed costs: **$25 one-time** for Google Play. Everything else below fits free tiers. App Store adds $99/year and needs a Mac; do it after Play revenue covers it.

## 1. Deploy the free AI backend (Cloudflare Worker)

1. Get keys (free):
   - Gemini API key: https://aistudio.google.com/app/apikey
   - YouTube Data API v3 key: Google Cloud Console → APIs & Services → enable "YouTube Data API v3" → Credentials → API key (restrict it to YouTube Data API).
2. Create a free Cloudflare account, then:
   ```bash
   cd worker
   npm install
   npx wrangler login
   npx wrangler secret put GEMINI_API_KEY
   npx wrangler secret put YOUTUBE_API_KEY
   npx wrangler secret put APP_KEY      # any long random string, e.g. from a password generator
   npx wrangler deploy                  # prints https://creatordna.<you>.workers.dev
   ```
3. Check: `curl https://creatordna.<you>.workers.dev/health` → `{"ok":true}`.

Free-tier limits to watch: Workers 100k requests/day; Gemini free tier is rate-limited per minute/day (the app shows "AI is busy" on HTTP 429); YouTube 10,000 units/day (a search costs 100, so ~100 Radar checks/day; results are cached 6 hours). Move to paid Gemini once you have paying users. Note: Google may use free-tier Gemini prompts to improve its products; switch to the paid tier before scaling and update the privacy policy if needed.

The App key only stops casual abuse (anyone can extract it from the APK). Before scaling, add per-device rate limiting in the Worker (Cloudflare KV or Rate Limiting) and Play Integrity checks.

## 2. Build a signed release

```bash
keytool -genkey -v -keystore ~/creatordna-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```
Create `app/android/key.properties` (git-ignored, back it up with the .jks; losing them means you can't update the app):
```
storePassword=...
keyPassword=...
keyAlias=upload
storeFile=C:/Users/you/creatordna-upload.jks
```
Then:
```bash
cd app
flutter build appbundle --release \
  --dart-define=CDNA_PROXY_URL=https://creatordna.<you>.workers.dev \
  --dart-define=CDNA_APP_KEY=<your APP_KEY>
```
Upload `build/app/outputs/bundle/release/app-release.aab`. Without `key.properties` the build falls back to debug signing (fine for testing, rejected by Play).

Before the first upload, change the package name `com.creatordna.creatordna` in `android/app/build.gradle.kts` if you want a different one; it can never change after publishing.

## 3. Google Play Console

1. Create a developer account ($25): https://play.google.com/console. Personal accounts created after Nov 2023 must run a **closed test with at least 12 testers for 14 days** before production access, so recruit testers early (friends, creator communities).
2. Create app → "CreatorDNA", app, free (with in-app purchases).
3. Fill **App content**: privacy policy URL (docs/PRIVACY.md on GitHub works; a GitHub Pages URL looks better), ads: none, data safety (see below), target audience 18+, content rating questionnaire.
4. **Data safety**: data is not collected for analytics; user content (text, audio) is sent to a third party (Google Gemini) only to provide AI features, encrypted in transit, not stored.
5. Upload the .aab to **Internal testing**, add yourself, install from the opt-in link.

## 4. Subscriptions with free trial

Play Console → Monetize → Products → **Subscriptions**:

| Product ID (must match `app/lib/core/config.dart`) | Base plan | Suggested price | Offer |
|---|---|---|---|
| `creatordna_pro_monthly` | monthly, auto-renewing | $2.99 | Free trial 7 days, new customers only |
| `creatordna_pro_yearly` | yearly, auto-renewing | $19.99 | Free trial 7 days, new customers only |

Use Play's price templates to set local prices (e.g. India). Activate the base plans and offers. The app reads price and trial from the store, so no code change is needed when you change prices.

Test the full purchase flow with License testing (docs/TESTING.md, section 3).

## 5. Store listing

- Short description (80 chars): "AI ideas, scripts & editing that sound like you, not every other creator."
- Screenshots: onboarding, Ideas, Sameness Radar score, Hook Lab, Teleprompter, Editor (phone screenshots, 1080×1920).
- Feature graphic 1024×500.

## 6. iOS later

Needs a Mac with Xcode and the Apple Developer Program ($99/year). Create the same two subscription IDs in App Store Connect with an introductory offer of a 7-day free trial, then `flutter build ipa`. Camera/mic/photo permission texts are already in `ios/Runner/Info.plist`.

## 7. Resume line

> Built and launched CreatorDNA, a Flutter + Cloudflare Workers AI content studio for short-form creators: on-device FFmpeg editing (silence removal, auto-captions, 9:16 reframing), an embedding-based originality scorer ("Sameness Radar"), voice-profile-conditioned LLM generation, and freemium subscriptions with free trials; zero fixed infrastructure cost, 30+ automated tests.


## Validate demand for free (before paying Apple's $99)

The web demo has three free tools, all off until configured in `app/lib/core/config.dart`:

| Tool | Where | What you learn |
|---|---|---|
| Usage analytics (GoatCounter, no cookies) | every visit and feature use | visitors, DNA built, ideas/Radar/scripts used, paywall views, limit hits, people who want filming/editing |
| Pro waitlist | paywall (shown when store subscriptions are unavailable, e.g. on web) | emails of people who would pay, and the price they pick |
| Feedback | Ideas tab feedback icon, Settings → Send feedback | 1–5 rating, comment, optional email |

**Setup**
1. GoatCounter: sign up free at https://www.goatcounter.com/signup with code `creatordna` (your dashboard is https://creatordna.goatcounter.com). Set `goatCounterCode` to that code.
2. Google Form: create a form with 5 **Short answer** questions named Type, Email, Price, Rating, Message (none required, "Collect email addresses" off, no sign-in required). Click ⋮ → **Get pre-filled link**, type `type`, `email`, `price`, `rating`, `message` into the matching questions, click **Get link** and copy it. Set `formLink` to that link. Responses → link to Sheets to see them in a spreadsheet.
3. Push to `main`; the Pages workflow republishes the site.

Events tracked: `app_open`, `dna_built`, `use_ideas`, `use_radar`, `use_export`, `script_created`, `paywall_view`, `paywall_limit_hit`, `waitlist_joined`, `feedback_sent`, `wants_teleprompter`, `wants_editor` (each prefixed with the platform, e.g. `web/use_ideas`).

**Rule of thumb:** 30–50 waitlist emails choosing a paid price is a good signal to pay for the Apple Developer account.
