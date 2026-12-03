# Application Overview — RepairHub Platform

## 1. Project Identity
- **Application Name:** RepairHub (`repairhub-api` + `repairhub-mobile`)
- **Domain:** Electronic Device Repair Booking & Service Monitoring System
- **Architecture:** Client-Server (Laravel 13 REST API + Sanctum + MySQL backend; Flutter Material 3 mobile frontend)
- **Target Roles:** `user` (Pelanggan / Customer) and `admin` (Admin / Technician)

## 2. Module Inventory
| Module ID | Module Name | Backend Endpoints (`repairhub-api`) | Mobile Screens (`repairhub-mobile`) | Confidence |
| --- | --- | --- | --- | --- |
| `MOD-01` | Authentication & Profile | `/api/register`, `/api/login`, `/api/logout`, `/api/profile`, `/api/profile/password` | `AuthScreen`, `ProfileScreen` (+ Edit Profile & Change Password sheets) | Verified (Code & Widget Test) |
| `MOD-02` | Home Dashboard & Notifications | `/api/dashboard`, `/api/notifications`, `/api/notifications/*/read` | `CustomerHomeScreen`, `NotificationsScreen` | Verified (Code & Widget Test) |
| `MOD-03` | Service Catalog & Booking | `/api/categories`, `/api/items`, `POST /api/transactions` | `CustomerServicesScreen`, `SubmitServiceScreen` | Verified (Code & Widget Test) |
| `MOD-04` | Service Tracking & Detail | `/api/transactions`, `/api/transactions/history`, `cancel`, `photo` | `CustomerTicketsScreen`, `ServiceDetailScreen`, `PhotoLightbox` | Verified (Code & Widget Test) |
| `MOD-05` | Admin Queue & Progression | `/api/admin/dashboard`, `accept`, `reject`, `status` | `AdminQueueScreen`, `AdminAllServicesScreen`, `AdminTicketDetailScreen` | Verified (Code & Widget Test) |
| `MOD-06` | Catalog Master Management | CRUD `/api/categories/*`, `/api/items/*` | `AdminServicesScreen`, `AdminServiceFormScreen`, `CategoryFormSheetContent` | Verified (Code & Widget Test) |

## 3. Discovery Limitations
- `repairhub-api` integration tests (`7` PHPUnit suites, `93` assertions) and Postman runs are verified separately against MySQL.
- `repairhub-mobile` currently uses an in-memory `ChangeNotifier` state store (`RepairHubStore`) modeled on the API schema prior to live HTTP Sanctum integration.
