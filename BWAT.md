# BWAT.md

This file provides guidance to Bwat when working with code in this repository.

## Tech Stack

- **Flutter (Dart, SDK >=3.0)** mobile app — "Muks Connect", a marketplace connecting Ugandan customers with verified electrical professionals. Mobile-first, UGX currency.
- **State management**: `provider` (MultiProvider in `lib/main.dart`; `AuthProvider` and `DataService` are ChangeNotifiers).
- **Backend**: Supabase (`supabase_flutter`) — Auth, Postgres, Storage, Realtime (messaging is future work).
- **Payments**: MarzPay (Ugandan payment provider) via hosted checkout + deep-link callbacks (`muksconnect://payment-result`).
- **Edge Functions**: Deno TypeScript under `supabase/functions/` hold all money-touching business logic.
- **Navigation**: plain `MaterialApp` named routes in `lib/main.dart`. NOTE: `go_router` is declared in pubspec.yaml but NOT used — follow the existing named-route pattern.
- Other deps: `intl`, `geolocator`, `image_picker`, `cached_network_image`, `shimmer`, `lottie`, `video_player` (splash animation), `connectivity_plus`, `url_launcher`, `app_links`.

## Brand Identity

All tokens live in `lib/constants/app_theme.dart`. Use `AppColors` / `AppSpacing` / `AppRadius` / `AppTextStyles` constants — never hardcode hex values or raw sizes in screens.

**Colors**:
- Primary: `#005AB3` ("Electric Blue", `AppColors.primary`)
- Secondary: `#785900` (gold family; bright accent container `#FDC003`)
- Background / surface: `#F9F9FE`
- Foreground / text: `#1A1C1F` (onSurfaceVariant `#414754`)
- Outline / border: `#717786`, outlineVariant `#C0C6D6`
- Error: `#BA1A1A`

**Typography**:
- Single family: Inter (all `AppTextStyles`). Display/headings w700 with negative letter-spacing; labels w600 with +0.6 tracking.

**Geometry**:
- Radius scale (`AppRadius`): sm 4, default 8, md 12, lg 16, xl 24, full 9999
- Spacing scale (`AppSpacing`): base unit 4; sm 8, md 12, lg 16, xl 24, xxl 32

**Visual language**: Material 3, light-only theme seeded from electric blue; soft near-white surfaces with subtle elevation tiers (`surfaceContainer*` colors), rounded cards, clean professional look.

## Coding Conventions

- Theme access goes through the `AppColors` / `AppSpacing` / `AppRadius` / `AppTextStyles` static classes in `lib/constants/app_theme.dart`.
- All runtime config uses `String.fromEnvironment` (dart-define), centralized in `lib/constants/supabase_config.dart`, `backend_config.dart`, `marzpay_config.dart`. Do not introduce dotenv-style reading on the Flutter side.
- Money amounts are doubles in UGX. Business rules live ONLY in `BackendConfig`: platform commission 10% (`platformCommissionRate`), min payment 5,000 UGX, min withdrawal 10,000 UGX. Never duplicate or restate these numbers elsewhere. Server side: the payment Edge Function reads the commission from the `PLATFORM_COMMISSION_RATE` env var (default 0.10) — keep it in sync with BackendConfig if either changes.
- Wallet/balance figures are server-authoritative: always come from stored procedures (e.g. `get_professional_available_balance()`), never computed client-side and never trusted from the client.

## Architecture Notes

**Two parallel data layers — this is the most important thing to understand:**
- `lib/services/data_service.dart` = MOCK layer. Hardcoded providers/service requests; current screens render from this.
- `lib/services/backend_service.dart` = REAL layer (`PaymentService`, `WalletService`, `WithdrawalService`, `JobService`, `VerificationService`) calling Supabase Edge Functions / tables. It is wired into `main.dart` providers but not yet consumed by screens.
- Active work = migrating screens off DataService onto BackendService. When touching a screen, check which layer it reads.

**Backend flow**: Client -> Flutter service (`backend_service.dart`) -> Supabase Edge Function (`supabase/functions/payment/index.ts`, `withdrawal/index.ts`) -> MarzPay API. Funds are reserved BEFORE calling MarzPay; released on failure. Webhooks (`POST /payment-webhook`, `/withdrawal-webhook`) finalize state; verify `X-MarzPay-Signature` and treat duplicate webhooks (same `provider_transaction_id` + status) as no-ops. Every money request carries an idempotency key.

**Database source of truth**: `supabase/migrations/001_core_schema.sql` (tables incl. RLS), `supabase/functions/wallet-procedures.sql` (stored procedures that atomically mutate wallet + append `transaction_ledger`), and `supabase/migrations/002_rls_and_triggers.sql` (participant RLS policies for conversations/messages/reviews/jobs/service_requests/etc. + the `on_review_created` trigger that recalculates ratings). Apply order: 001 -> wallet-procedures -> 002. Realtime must be enabled on `messages`, `conversations`, and `notifications` in the Supabase dashboard for chat streams / unread counts to emit anything.

**Deep links**: Payment results return via `muksconnect://payment-result`. Handled by `MarzPayCallbackHandler` (checked at startup AND via stream in `main.dart`); the intent-filter lives in `android/app/src/main/AndroidManifest.xml`. iOS counterpart must be kept in sync if changed.

**Bootstrap**: `main.dart` initializes Supabase only when `SupabaseConfig.isConfigured` (sentinel-value check); otherwise the app silently runs in mock mode. Services are registered in a `MultiProvider` at startup.

**Screen data pattern (dual mode)**: Screens render mock/demo content whenever `SupabaseConfig.isConfigured` is false and switch to backend services when it is true — never remove the mock path, the app must stay runnable without dart-defines. Messaging (`messaging_service.dart`, Supabase Realtime), notifications (`notification_service.dart`), reviews (`ReviewService` in `backend_service.dart`) follow this same gate. Ratings are customer-rates-professional ONLY (reviews.job_id UNIQUE); there is no pro-rates-client flow.

## Commands

- Run with real backend config (config is compile-time, NOT from `.env`):
  ```
  flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_PUBLISHABLE_KEY=... --dart-define=MARZPAY_API_KEY=... --dart-define=MARZPAY_API_SECRET=...
  ```
- Regenerate launcher icons after changing `assets/images/app_logo.png`: `flutter pub run flutter_launcher_icons`
- `.env.example` describes env vars for the SUPABASE EDGE FUNCTIONS (server side) — it is not read by the Flutter app.
- Go-live deploy order: run `001_core_schema.sql`, then `wallet-procedures.sql`, then `002_rls_and_triggers.sql`, then `supabase functions deploy payment withdrawal`. Set `MARZPAY_WEBHOOK_SECRET` on both functions (and enable signing in MarzPay Business Settings) or webhook signature verification is skipped with a warning.

## Gotchas

- **Fonts**: `fontFamily: 'Inter'` is set in `ThemeData` and every `AppTextStyles` style, but the fonts block in pubspec.yaml is COMMENTED OUT and no font files exist — text currently renders with the system fallback. Adding Inter requires bundling the .ttf files.
- `go_router` is an unused dependency; don't import it, use the existing named routes.
- `SupabaseConfig.isConfigured` / `MarzPayConfig.isConfigured` detect configuration by comparing against placeholder sentinel strings — a wrong-but-real-looking URL passes the check and fails at request time.
- Default values in `supabase_config.dart` contain a real-looking project URL; do not assume the app is in mock mode just because `.env.example` placeholders are unfilled.
- `SPECIFICATION.md` (~1800 lines) is the authoritative product spec: user stories, verification workflow, job lifecycle, payment/withdrawal flows, DB domain model, and codebase status per feature. Consult it before designing any feature — it marks each epic Implemented / Partial / Ready to Implement.
- Splash screen plays `assets/videos/animation.mp4` full-screen for 4 seconds; route after splash depends on auth state and role (`technician` -> `/technician-dashboard`, else `/home`).
- Android min SDK is 31 (set in `flutter_launcher_icons` config and expected in build config).
