# RepairHub Mobile (`repairhub-mobile`)

Flutter mobile frontend for the **RepairHub** electronic repair booking and monitoring platform, connected to the **Laravel 13 Sanctum REST API** (`repairhub-api`) and supporting both **Customer** and **Admin / Technician** workflows.

## Key Modules
- `lib/core/network/` — `RepairHubApiClient` (`http` JSON & multipart client), `ApiConfig` (compile-time `--dart-define=API_BASE_URL=...` + runtime URL persistence & media origin rewriting), and `ApiException` (typed `401`/`422`/offline handling).
- `lib/core/theme/` & `lib/core/motion/` — *Tidy Counter* Material 3 theme tokens and 6 centralized motion primitives (`AppMotion`) with reduced-motion compliance.
- `lib/core/widgets/offline_banner.dart` & `api_server_sheet.dart` — Inline offline warning banner (`Tidak ada koneksi`) with retry action and in-app server endpoint configuration sheet.
- `lib/screens/customer/` & `lib/screens/admin/` — Full Customer booking/tracking/photo-upload flows and Admin queue/status-progression/catalog-CRUD flows.
- `lib/state/repairhub_store.dart` — Reactive `ChangeNotifier` store backed by `RepairHubApiClient` and `shared_preferences`.

## Verification & Build
```bash
flutter pub get
flutter analyze
flutter test
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api
flutter build apk --release --dart-define=API_BASE_URL=https://<your-koyeb-service>.koyeb.app/api
```
