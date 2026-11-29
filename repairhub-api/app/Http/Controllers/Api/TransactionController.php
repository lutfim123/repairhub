<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Transaction\AcceptTransactionRequest;
use App\Http\Requests\Transaction\RejectTransactionRequest;
use App\Http\Requests\Transaction\StoreTransactionRequest;
use App\Http\Requests\Transaction\UpdateTransactionPhotoRequest;
use App\Http\Requests\Transaction\UpdateTransactionStatusRequest;
use App\Models\Transaction;
use App\Services\TransactionService;
use App\Support\MediaStorage;
use App\Traits\ApiResponse;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class TransactionController extends Controller
{
    use ApiResponse;

    public function __construct(
        private readonly TransactionService $transactionService
    ) {}

    /**
     * List service transactions with search and status filtering (scoped by role).
     */
    public function index(Request $request): JsonResponse
    {
        $query = $this->buildFilteredQuery($request);
        $perPage = max(1, min(100, (int) $request->query('per_page', 15)));

        return $this->paginatedResponse(
            $query->paginate($perPage),
            'Daftar transaksi servis berhasil diambil.'
        );
    }

    /**
     * List service history (all user/admin transactions, or finished only via ?scope=finished).
     */
    public function history(Request $request): JsonResponse
    {
        $query = $this->buildFilteredQuery($request);

        if ($request->query('scope') === 'finished') {
            $query->whereIn('status', Transaction::FINISHED_STATUSES);
        }

        $perPage = max(1, min(100, (int) $request->query('per_page', 15)));

        return $this->paginatedResponse(
            $query->paginate($perPage),
            'Riwayat servis berhasil diambil.'
        );
    }

    /**
     * Display full details of a single service transaction.
     */
    public function show(Request $request, Transaction $transaction): JsonResponse
    {
        $user = $request->user();

        if (! $user->isAdmin() && $transaction->user_id !== $user->id) {
            return $this->errorResponse('Anda tidak berhak mengakses transaksi ini.', 403);
        }

        return $this->successResponse(
            $transaction->load(['user', 'details.item.category']),
            'Detail transaksi servis berhasil diambil.'
        );
    }

    /**
     * Submit a new service request with mandatory device photo (Customer only).
     */
    public function store(StoreTransactionRequest $request): JsonResponse
    {
        $transaction = $this->transactionService->createServiceRequest(
            $request->user(),
            $request->validated(),
            $request->file('device_photo')
        );

        return $this->successResponse(
            $transaction,
            'Pengajuan servis berhasil dikirim.',
            201
        );
    }

    /**
     * Replace the uploaded device photo while the request is still pending (Customer owner only).
     */
    public function updatePhoto(UpdateTransactionPhotoRequest $request, Transaction $transaction): JsonResponse
    {
        $user = $request->user();

        if ($transaction->user_id !== $user->id) {
            return $this->errorResponse('Anda tidak berhak mengubah foto transaksi ini.', 403);
        }

        if ($transaction->status !== Transaction::STATUS_PENDING) {
            return $this->errorResponse(
                'Foto perangkat hanya dapat diubah selama pengajuan masih berstatus pending.',
                422
            );
        }

        $transaction->device_photo = MediaStorage::replace(
            $request->file('device_photo'),
            $transaction->device_photo,
            'transactions/devices'
        );
        $transaction->save();

        return $this->successResponse(
            $transaction->fresh(['user', 'details.item.category']),
            'Foto perangkat berhasil diperbarui.'
        );
    }

    /**
     * Cancel a service request before repair begins (Customer owner only).
     */
    public function cancel(Request $request, Transaction $transaction): JsonResponse
    {
        $user = $request->user();

        if ($transaction->user_id !== $user->id) {
            return $this->errorResponse('Anda tidak berhak membatalkan transaksi ini.', 403);
        }

        $updated = $this->transactionService->cancelByUser($transaction, $user);

        return $this->successResponse($updated, 'Pengajuan servis berhasil dibatalkan.');
    }

    /**
     * Accept a pending service request (Admin only).
     */
    public function accept(AcceptTransactionRequest $request, Transaction $transaction): JsonResponse
    {
        $updated = $this->transactionService->transitionStatus(
            $transaction,
            Transaction::STATUS_ACCEPTED,
            $request->validated()
        );

        return $this->successResponse($updated, 'Permintaan servis diterima.');
    }

    /**
     * Reject a pending service request with a required reason (Admin only).
     */
    public function reject(RejectTransactionRequest $request, Transaction $transaction): JsonResponse
    {
        $updated = $this->transactionService->transitionStatus(
            $transaction,
            Transaction::STATUS_REJECTED,
            $request->validated()
        );

        return $this->successResponse($updated, 'Permintaan servis ditolak.');
    }

    /**
     * Update repair progress status, technician notes, and final service cost (Admin only).
     */
    public function updateStatus(UpdateTransactionStatusRequest $request, Transaction $transaction): JsonResponse
    {
        $validated = $request->validated();

        $updated = $this->transactionService->transitionStatus(
            $transaction,
            $validated['status'],
            $validated
        );

        return $this->successResponse($updated, 'Status dan biaya servis berhasil diperbarui.');
    }

    private function buildFilteredQuery(Request $request): Builder
    {
        $user = $request->user();
        $query = Transaction::with(['user', 'details.item'])
            ->orderByDesc('submitted_at')
            ->orderByDesc('id');

        if (! $user->isAdmin()) {
            $query->where('user_id', $user->id);
        }

        if ($request->filled('status')) {
            $statuses = array_filter(array_map('trim', explode(',', (string) $request->query('status'))));
            $validStatuses = array_values(array_intersect($statuses, Transaction::STATUSES));
            if (! empty($validStatuses)) {
                $query->whereIn('status', $validStatuses);
            }
        }

        if ($search = trim((string) $request->query('search', ''))) {
            $query->where(function (Builder $q) use ($search, $user): void {
                $q->where('transaction_code', 'like', "%{$search}%")
                    ->orWhere('device_brand', 'like', "%{$search}%")
                    ->orWhere('device_model', 'like', "%{$search}%")
                    ->orWhere('problem_description', 'like', "%{$search}%");

                if ($user->isAdmin()) {
                    $q->orWhereHas('user', function (Builder $u) use ($search): void {
                        $u->where('name', 'like', "%{$search}%")
                            ->orWhere('email', 'like', "%{$search}%");
                    });
                }
            });
        }

        if ($request->filled('date_from')) {
            $query->whereDate('submitted_at', '>=', $request->query('date_from'));
        }

        if ($request->filled('date_to')) {
            $query->whereDate('submitted_at', '<=', $request->query('date_to'));
        }

        return $query;
    }
}
