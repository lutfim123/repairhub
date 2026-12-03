# RepairHub Mobile (`repairhub-mobile`)

Flutter mobile frontend for the **RepairHub** electronic repair booking and monitoring platform, supporting both **Customer** and **Admin / Technician** workflows in a single application.

## Key Modules
- `lib/core/theme/` — *Tidy Counter* Material 3 theme tokens (`#F6F4EE` paper, `#0A5C4A` teal-green, `#CBF36A` lime accent, Google Fonts typography).
- `lib/core/motion/` — Centralized motion specification (`AppMotion`) and 6 reusable primitives (`Tekan`, `Stempel`, `Selip`, `Laci`, `Tukar`, `Sambung`) with reduced-motion and haptic feedback support.
- `lib/screens/auth/` & `lib/screens/shared/` — Unified login/registration, notifications center, and profile/password management.
- `lib/screens/customer/` — Active ticket carousel, service catalog with multi-select & filter sheet, booking submission form, 7-status tracking list, and detail view with photo lightbox.
- `lib/screens/admin/` — Operational queue management, ticket progress & final cost updates, all-services 7-status/date filter, and service/category management.
- `lib/state/repairhub_store.dart` — Reactive `ChangeNotifier` store modeled after the `repairhub-api` contract.

## Verification & Running
```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

To explore each role on the **Masuk / Daftar** screen:
- **Customer role:** sign in with `rina.kartika@email.id` (or any valid email without `admin`).
- **Admin / Technician role:** sign in with `admin@repairhub.id` (or any valid email containing `admin`).
