<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Notification;
use App\Traits\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class NotificationController extends Controller
{
    use ApiResponse;

    /**
     * List notifications for the authenticated user.
     */
    public function index(Request $request): JsonResponse
    {
        $user = $request->user();

        $query = Notification::with('transaction:id,transaction_code,status')
            ->where('user_id', $user->id)
            ->orderByDesc('created_at')
            ->orderByDesc('id');

        if ($request->filled('is_read')) {
            $isRead = filter_var(
                $request->query('is_read'),
                FILTER_VALIDATE_BOOLEAN,
                FILTER_NULL_ON_FAILURE
            );
            if ($isRead !== null) {
                $query->where('is_read', $isRead);
            }
        }

        $unreadCount = Notification::where('user_id', $user->id)
            ->where('is_read', false)
            ->count();

        $perPage = max(1, min(100, (int) $request->query('per_page', 20)));

        return $this->paginatedResponse(
            $query->paginate($perPage),
            'Daftar notifikasi berhasil diambil.',
            ['unread_count' => $unreadCount]
        );
    }

    /**
     * Mark a single notification as read.
     */
    public function markAsRead(Request $request, Notification $notification): JsonResponse
    {
        if ($notification->user_id !== $request->user()->id) {
            return $this->errorResponse('Anda tidak berhak mengakses notifikasi ini.', 403);
        }

        if (! $notification->is_read) {
            $notification->is_read = true;
            $notification->save();
        }

        return $this->successResponse($notification, 'Notifikasi ditandai sudah dibaca.');
    }

    /**
     * Mark all unread notifications for the authenticated user as read.
     */
    public function markAllAsRead(Request $request): JsonResponse
    {
        $updatedCount = Notification::where('user_id', $request->user()->id)
            ->where('is_read', false)
            ->update(['is_read' => true]);

        return $this->successResponse(
            ['updated_count' => $updatedCount],
            'Semua notifikasi ditandai sudah dibaca.'
        );
    }
}
