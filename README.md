# Food Discovery & Delivery App (Hackathon)

Flutter app implementing the SRS: **short-form dish discovery feed + cart/checkout + owner order management + realtime courier tracking** using **Firebase (Auth/FCM)** + **Supabase (Postgres + Realtime)** + **Gemini (AI search)**.

## Setup

### 1) Environment file

- Copy the template and fill values:
  - Create `.env` from `.env.example`
  - Required:
    - `SUPABASE_URL`
    - `SUPABASE_ANON_KEY`
    - `GEMINI_API_KEY`

### 2) Install dependencies

```bash
flutter pub get
```

### 3) Firebase config

This repo already contains `lib/firebase_options.dart` (FlutterFire config).

- Android: `android/app/google-services.json` should exist
- iOS: add `ios/Runner/GoogleService-Info.plist` and re-run FlutterFire if needed

### 4) Run

```bash
flutter run
```

For web:

```bash
flutter run -d chrome
```

## Project structure (high level)

- `lib/app_root.dart`: onboarding + auth + role router
- `lib/screens/`: UI screens (customer/owner flows)
- `lib/services/`: integrations (auth, supabase, AI, caching)
- `lib/bloc/`: app state (theme, etc.)

## Notes

- `.env` is included as an asset via `flutter_dotenv` (see `pubspec.yaml`)
- Never commit secrets (the repo ignores `.env`)