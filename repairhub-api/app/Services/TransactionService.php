<?php

namespace App\Services;

use App\Models\Item;
use App\Models\Notification;
use App\Models\Transaction;
use App\Models\TransactionDetail;
use App\Models\User;
use App\Support\MediaStorage;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;
use Throwable;

class TransactionService
{
    /**
     * Allowed forward transitions matching Table 2.2 and Activity Diagram 3.2.3.
     *
     * @var array<string, list<string>>
     */
    private const ALLOWED_TRANSITIONS = [
        Transaction::STATUS_PENDING => [
            Transaction::STATUS_ACCEPTED,
            Transaction::STATUS_REJECTED,
            Transaction::STATUS_CANCELLED,
        ],
        Transaction::STATUS_ACCEPTED => [
            Transaction::STATUS_IN_PROGRESS,
            Transaction::STATUS_CANCELLED,
        ],
        Transaction::STATUS_IN_PROGRESS => [
            Transaction::STATUS_WAITING_PAYMENT,
            Transaction::STATUS_COMPLETED,
        ],
        Transaction::STATUS_WAITING_PAYMENT => [
            Transaction::STATUS_COMPLETED,
        ],
        Transaction::STATUS_REJECTED => [],
        Transaction::STATUS_COMPLETED => [],
        Transaction::STATUS_CANCELLED => [],
    ];

    /**
     * Create a new service request along with itemized details, photo upload, and notifications.
     */
    public function createServiceRequest(User $customer, array $validated, UploadedFile $photo): Transaction
    {
        $photoPath = $photo->store('transactions/devices', 'public');

        try {
            return DB::transaction(function () use ($customer, $validated, $photoPath): Transaction {
                $requestedItems = collect($validated['items']);
                $itemIds = $requestedItems->pluck('item_id')->unique()->values();

                $catalogItems = Item::whereIn('id', $itemIds)
                    ->where('is_active', true)
                    ->get()
                    ->keyBy('id');

                if ($catalogItems->count() !== $itemIds->count()) {
                    throw ValidationException::withMessages([
                        'items' => ['Salah satu layanan yang dipilih tidak ditemukan atau sedang nonaktif.'],
                    ]);
                }

                $estimatedTotal = 0.0;
                $detailRows = [];

                foreach ($requestedItems as $row) {
                    $catalogItem = $catalogItems->get((int) $row['item_id']);
                    $quantity = (int) ($row['quantity'] ?? 1);
                    $unitPrice = (float) $catalogItem->estimated_price;
                    $subtotal = round($unitPrice * $quantity, 2);
                    $estimatedTotal = round($estimatedTotal + $subtotal, 2);

                    $detailRows[] = [
                        'item_id' => $catalogItem->id,
                        'quantity' => $quantity,
                        'unit_price' => $unitPrice,
                        'subtotal' => $subtotal,
                        'notes' => $row['notes'] ?? null,
                    ];
                }

                $transaction = Transaction::create([
                    'transaction_code' => $this->generateTransactionCode(),
                    'user_id' => $customer->id,
                    'device_brand' => $validated['device_brand'],
                    'device_model' => $validated['device_model'],
                    'problem_description' => $validated['problem_description'],
                    'device_photo' => $photoPath,
                    'status' => Transaction::STATUS_PENDING,
                    'estimated_total' => $estimatedTotal,
                    'submitted_at' => now(),
                ]);

                foreach ($detailRows as $detailRow) {
                    TransactionDetail::create([
                        'transaction_id' => $transaction->id,
                        ...$detailRow,
                    ]);
                }

                Notification::create([
                    'user_id' => $customer->id,
                    'transaction_id' => $transaction->id,
                    'title' => 'Pengajuan Servis Dikirim',
                    'message' => "Pengajuan servis {$transaction->transaction_code} untuk {$transaction->device_brand} {$transaction->device_model} berhasil dikirim dan menunggu konfirmasi admin.",
                    'is_read' => false,
                ]);

                $this->notifyAdmins(
                    $transaction,
                    'Permintaan Servis Baru',
                    "Pengajuan servis baru {$transaction->transaction_code} dari {$customer->name} ({$transaction->device_brand} {$transaction->device_model}) menunggu verifikasi."
                );

                return $transaction->load(['user', 'details.item.category']);
            });
        } catch (Throwable $e) {
            MediaStorage::deleteIfLocal($photoPath);
            throw $e;
        }
    }

    /**
     * Transition a transaction's status while enforcing workflow state rules and creating notifications.
     */
    public function transitionStatus(Transaction $transaction, string $targetStatus, array $payload = []): Transaction
    {
        $allowedNext = self::ALLOWED_TRANSITIONS[$transaction->status] ?? [];

        if (! in_array($targetStatus, $allowedNext, true)) {
            $allowedText = empty($allowedNext) ? 'tidak ada (status sudah final)' : implode(', ', $allowedNext);

            throw ValidationException::withMessages([
                'status' => [
                    "Perubahan status dari '{$transaction->status}' ke '{$targetStatus}' tidak valid. Status lanjutan yang diizinkan: {$allowedText}.",
                ],
            ]);
        }

        if ($targetStatus === Transaction::STATUS_REJECTED && blank($payload['rejection_reason'] ?? null)) {
            throw ValidationException::withMessages([
                'rejection_reason' => ['Alasan penolakan wajib diisi saat menolak permintaan servis.'],
            ]);
        }

        $incomingFinalCost = $payload['final_cost'] ?? null;
        if (
            in_array($targetStatus, [Transaction::STATUS_WAITING_PAYMENT, Transaction::STATUS_COMPLETED], true)
            && $incomingFinalCost === null
            && $transaction->final_cost === null
        ) {
            throw ValidationException::withMessages([
                'final_cost' => ['Biaya akhir servis wajib diisi sebelum menyelesaikan atau menagih pembayaran.'],
            ]);
        }

        return DB::transaction(function () use ($transaction, $targetStatus, $payload, $incomingFinalCost): Transaction {
            $transaction->status = $targetStatus;

            if (array_key_exists('technician_notes', $payload) && $payload['technician_notes'] !== null) {
                $transaction->technician_notes = $payload['technician_notes'];
            }

            if ($targetStatus === Transaction::STATUS_REJECTED) {
                $transaction->rejection_reason = $payload['rejection_reason'];
            }

            if ($incomingFinalCost !== null) {
                $transaction->final_cost = round((float) $incomingFinalCost, 2);
            }

            if ($targetStatus === Transaction::STATUS_COMPLETED) {
                $transaction->completed_at = now();
            }

            $transaction->save();

            [$title, $message] = $this->notificationContentForStatus($transaction);

            Notification::create([
                'user_id' => $transaction->user_id,
                'transaction_id' => $transaction->id,
                'title' => $title,
                'message' => $message,
                'is_read' => false,
            ]);

            return $transaction->fresh(['user', 'details.item.category']);
        });
    }

    /**
     * Cancel a transaction initiated by the owning customer before repair starts.
     */
    public function cancelByUser(Transaction $transaction, User $customer): Transaction
    {
        return DB::transaction(function () use ($transaction, $customer): Transaction {
            $updated = $this->transitionStatus($transaction, Transaction::STATUS_CANCELLED);

            $this->notifyAdmins(
                $updated,
                'Pengajuan Servis Dibatalkan',
                "Pelanggan {$customer->name} membatalkan pengajuan servis {$updated->transaction_code}."
            );

            return $updated;
        });
    }

    /**
     * Generate a sequential daily booking code (e.g., RH-20261128-0001).
     */
    private function generateTransactionCode(): string
    {
        $prefix = 'RH-' . now()->format('Ymd') . '-';

        $latestCode = Transaction::where('transaction_code', 'like', $prefix . '%')
            ->lockForUpdate()
            ->orderByDesc('transaction_code')
            ->value('transaction_code');

        $nextNumber = $latestCode ? ((int) substr($latestCode, strlen($prefix))) + 1 : 1;

        return $prefix . str_pad((string) $nextNumber, 4, '0', STR_PAD_LEFT);
    }

    private function notifyAdmins(Transaction $transaction, string $title, string $message): void
    {
        $adminIds = User::where('role', User::ROLE_ADMIN)->pluck('id');

        foreach ($adminIds as $adminId) {
            Notification::create([
                'user_id' => $adminId,
                'transaction_id' => $transaction->id,
                'title' => $title,
                'message' => $message,
                'is_read' => false,
            ]);
        }
    }

    /**
     * Build consistent customer notification title and body for a status transition.
     *
     * @return array{0: string, 1: string}
     */
    private function notificationContentForStatus(Transaction $transaction): array
    {
        $code = $transaction->transaction_code;
        $formattedFinalCost = $transaction->final_cost !== null
            ? 'Rp ' . number_format((float) $transaction->final_cost, 0, ',', '.')
            : null;

        return match ($transaction->status) {
            Transaction::STATUS_ACCEPTED => [
                'Permintaan Servis Diterima',
                "Pengajuan servis {$code} telah diterima oleh admin dan menunggu proses teknisi.",
            ],
            Transaction::STATUS_REJECTED => [
                'Permintaan Servis Ditolak',
                "Pengajuan servis {$code} ditolak. Alasan: {$transaction->rejection_reason}",
            ],
            Transaction::STATUS_IN_PROGRESS => [
                'Perangkat Sedang Diperbaiki',
                "Perangkat pada servis {$code} sedang ditangani teknisi."
                . ($transaction->technician_notes ? " Catatan: {$transaction->technician_notes}" : ''),
            ],
            Transaction::STATUS_WAITING_PAYMENT => [
                'Servis Selesai - Menunggu Pembayaran',
                "Perbaikan servis {$code} selesai dengan biaya akhir {$formattedFinalCost}. Silakan selesaikan pembayaran.",
            ],
            Transaction::STATUS_COMPLETED => [
                'Servis Selesai',
                "Transaksi servis {$code} telah selesai"
                . ($formattedFinalCost ? " dengan total biaya {$formattedFinalCost}." : '.'),
            ],
            Transaction::STATUS_CANCELLED => [
                'Pengajuan Servis Dibatalkan',
                "Pengajuan servis {$code} telah dibatalkan.",
            ],
            default => [
                'Pembaruan Status Servis',
                "Status pengajuan servis {$code} diperbarui menjadi {$transaction->status_label}.",
            ],
        };
    }
}
