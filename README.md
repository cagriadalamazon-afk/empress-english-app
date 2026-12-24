# Empress Words (Empress English)

iPhone app that teaches one English word at a time: lock screen and home screen widgets, word cards with
meanings in the learner's language, a pronunciation check, a speaking streak game and a 10-stage practice map.

- **App:** `EmpressWords/` (SwiftUI, iOS 17), bundle ID `com.cagriadal.empressenglish`
- **Widget:** `EmpressWidget/` (WidgetKit, App Intent configuration for language and level), bundle ID `com.cagriadal.empressenglish.widget`
- **Shared code:** `Shared/Words.swift` (word model, word bank, the hourly word rule used by both)
- **Words:** edit `scripts/words/<level>.psv`, then run `python3 scripts/build_words.py`
- **Interface text:** edit `scripts/gen_strings.py`, then run `python3 scripts/gen_strings.py EmpressWords/Resources`
- **Languages:** English, Turkish, Spanish, Portuguese, German, Russian, Ukrainian

## Free and Premium

Free: A1 and A2 words, practice stages 1–2, the speaking game with A1–A2 words, all widgets.
Premium (`com.cagriadal.empressenglish.premium.yearly` with a 7-day free trial, `...premium.weekly`): every level,
every stage, saved words and mistake review.

## Build

GitHub Actions (`.github/workflows/ios.yml`) builds and runs the unit tests on every push.
Run the workflow by hand with **upload_to_testflight** to archive, sign and upload. It needs these repository secrets:
`APPLE_TEAM_ID`, `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8`.
TestFlight builds include a tester switch (Settings → Tester) that unlocks everything; App Review builds
(**review_build**) leave it out.
