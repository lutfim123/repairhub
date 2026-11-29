<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Category;
use App\Models\Item;
use App\Models\Notification;
use App\Models\Transaction;
use App\Models\User;
use App\Traits\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class DashboardController extends Controller
{
    use ApiResponse;

    /**
     * Return role-appropriate dashboard summary for the authenticated user.
     */
    public function index(Request $request): JsonResponse
    {
        $user = $request->user();

        if ($user->isAdmin()) {
            return $this->admin();
        }

        return $this->userDashboard($user);
    }

    /**
     * Operational summary for Admin/Teknisi.
     */
    public function admin(): JsonResponse
    {
        $statusCounts = Transaction::selectRaw('status, COUNT(*) as total')
            ->groupBy('status')
            ->pluck('total', 'status');

        $pendingCount = (int) ($statusCounts[Transaction::STATUS_PENDING] ?? 0);
        $acceptedCount = (int) ($statusCounts[Transaction::STATUS_ACCEPTED] ?? 0);
        $inProgressCount = (int) ($statusCounts[Transaction::STATUS_IN_PROGRESS] ?? 0);
        $waitingPaymentCount = (int) ($statusCounts[Transaction::STATUS_WAITING_PAYMENT] ?? 0);
        $completedCount = (int) ($statusCounts[Transaction::STATUS_COMPLETED] ?? 0);
        $rejectedCount = (int) ($statusCounts[Transaction::STATUS_REJECTED] ?? 0);
        $cancelledCount = (int) ($statusCounts[Transaction::STATUS_CANCELLED] ?? 0);

        $recentPending = Transaction::with(['user', 'details.item'])
            ->where('status', Transaction::STATUS_PENDING)
            ->orderByDesc('submitted_at')
            ->limit(5)
            ->get();

        return $this->successResponse([
            'role' => User::ROLE_ADMIN,
            'summary' => [
                'pending_count' => $pendingCount,
                'accepted_count' => $acceptedCount,
                'in_progress_count' => $inProgressCount,
                'waiting_payment_count' => $waitingPaymentCount,
                'active_count' => $acceptedCount + $inProgressCount + $waitingPaymentCount,
                'completed_count' => $completedCount,
                'rejected_count' => $rejectedCount,
                'cancelled_count' => $cancelledCount,
                'total_transactions' => $statusCounts->sum(),
                'total_categories' => Category::count(),
                'total_items' => Item::count(),
                'active_items' => Item::active()->count(),
                'total_customers' => User::where('role', User::ROLE_USER)->count(),
                'total_revenue' => (float) Transaction::where('status', Transaction::STATUS_COMPLETED)
                    ->sum('final_cost'),
            ],
            'recent_pending_transactions' => $recentPending,
        ], 'Dashboard admin berhasil diambil.');
    }

    private function userDashboard(User $user): JsonResponse
    {
        $categories = Category::withCount('activeItems')
            ->orderBy('name')
            ->get();

        $items = Item::with('category')
            ->active()
            ->latest()
            ->limit(10)
            ->get();

        $activeTransactions = Transaction::with(['details.item'])
            ->where('user_id', $user->id)
            ->whereIn('status', Transaction::ACTIVE_STATUSES)
            ->orderByDesc('submitted_at')
            ->get();

        $completedCount = Transaction::where('user_id', $user->id)
            ->where('status', Transaction::STATUS_COMPLETED)
            ->count();

        $unreadNotificationsCount = Notification::where('user_id', $user->id)
            ->where('is_read', false)
            ->count();

        return $this->successResponse([
            'role' => User::ROLE_USER,
            'summary' => [
                'active_services_count' => $activeTransactions->count(),
                'completed_services_count' => $completedCount,
                'unread_notifications_count' => $unreadNotificationsCount,
            ],
            'categories' => $categories,
            'items' => $items,
            'active_transactions' => $activeTransactions,
        ], 'Dashboard layanan servis berhasil diambil.');
    }
}
