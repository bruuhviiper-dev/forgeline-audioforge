# AudioForge — Forgeline App 15

**Package:** com.forgelinelabs.audioforge  
**Accent:** #0D9488 (teal) — `AppColors.forgeTeal`  
**Version:** 1.0.0+1  
**minSdk:** 26 · **targetSdk:** 36

## Core feature
Audio compressor + converter (MP3/AAC/OGG/FLAC) + trim + speed adjustment — 100% offline via Android MediaCodec native pipeline.

## Free tier
3 exports/day (`AppState.freeDailyLimit = 3`)

## Pro benefits
- Unlimited exports
- Premium formats: FLAC and OGG output
- Batch processing (multiple files)
- No daily cap ever

## IAP products
- `audioforge_pro` — subscription (weekly/monthly/annual + 7d trial)
- `audioforge_pro_lifetime` — one-time purchase

## Build output
Redirected to `E:\forgeline-builds\audioforge\` (C: drive at 100%).
Flutter "can't find .aab" is expected — AAB is at:
`E:\forgeline-builds\audioforge\app\outputs\bundle\release\app-release.aab`

## Phases
- [x] Phase 1 — Foundation (pubspec, theme, billing stub, onboarding, navigation)
- [ ] Phase 2 — Storage (AudioJob model, sqflite schema, job history UI)
- [ ] Phase 3 — Core feature (AudioProcessorChannel.kt — MediaCodec pipeline)
- [ ] Phase 4 — Export (share_plus, MediaStore save, format selection)
- [ ] Phase 5 — Billing (PurchaseService complete, paywall, trial, notifications)
- [ ] Phase 6 — Pro features (batch, FLAC/OGG, unlimited)
- [ ] Phase 7 — Polish (accessibility, dark mode, R8)
- [ ] Phase 8 — Release (keystore, AAB, delivery package, screenshots)
