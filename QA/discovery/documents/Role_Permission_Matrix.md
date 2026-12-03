# Role Permission & Status Lifecycle Matrix — RepairHub

## 1. Role Capability Matrix
| Capability | Publik (Guest) | Pelanggan (`user`) | Admin / Teknisi (`admin`) |
| --- | :---: | :---: | :---: |
| Register (`Daftar`) & Login (`Masuk`) | Yes | Yes | Yes |
| Browse Service Catalog, Search, Filter & Sort | Preview UI (auth required on mobile entry) | Yes | Yes |
| Submit New Service Request + Damage Photo | No | Yes | No |
| Replace Photo or Cancel Request (`pending` / `accepted`) | No | Yes | No |
| Track Own Tickets (7 Statuses) & Notifications | No | Yes | All Customers / Admin Alerts |
| Update Profile & Password | No | Yes | Yes |
| Verify Incoming Requests (`Terima` / `Tolak` + Reason) | No | No | Yes |
| Advance Service Stage, Add Notes & Set `Biaya Akhir (Rp)` | No | No | Yes |
| Create / Edit / Toggle / Delete Categories & Services | No | No | Yes |

## 2. Service Request 7-Status Transitions
1. `pending` (**Menunggu Konfirmasi**) -> Customer submits request with mandatory damage photo (`progressStep = 1`).
2. `accepted` (**Diterima**) -> Admin accepts incoming request (`progressStep = 2`). Can still be cancelled by customer.
3. `in_progress` (**Dikerjakan**) -> Admin starts repair work (`progressStep = 3`).
4. `waiting_payment` (**Menunggu Pembayaran**) -> Admin sets final cost `finalCost` and requests payment (`progressStep = 4`).
5. `completed` (**Selesai**) -> Admin marks repair completed and records completion timestamp (`progressStep = 5`).
6. `rejected` (**Ditolak**) -> Admin rejects request from `pending` with mandatory non-empty `rejectionReason` (`final`).
7. `cancelled` (**Dibatalkan**) -> Customer cancels request while `pending` or `accepted` via confirmation dialog (`final`).
