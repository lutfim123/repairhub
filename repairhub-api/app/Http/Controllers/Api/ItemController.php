<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Item\StoreItemRequest;
use App\Http\Requests\Item\UpdateItemRequest;
use App\Models\Item;
use App\Support\MediaStorage;
use App\Traits\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ItemController extends Controller
{
    use ApiResponse;

    /**
     * List repair services with search, category filter, price range, and sorting.
     */
    public function index(Request $request): JsonResponse
    {
        $isAdmin = $request->user('sanctum')?->isAdmin() === true;

        $query = Item::with('category');

        if (! $isAdmin) {
            $query->where('is_active', true);
        } elseif ($request->filled('is_active')) {
            $isActive = filter_var(
                $request->query('is_active'),
                FILTER_VALIDATE_BOOLEAN,
                FILTER_NULL_ON_FAILURE
            );
            if ($isActive !== null) {
                $query->where('is_active', $isActive);
            }
        }

        if ($request->filled('category_id')) {
            $query->where('category_id', (int) $request->query('category_id'));
        }

        if ($search = trim((string) $request->query('search', ''))) {
            $query->where(function ($q) use ($search): void {
                $q->where('name', 'like', "%{$search}%")
                    ->orWhere('description', 'like', "%{$search}%")
                    ->orWhereHas('category', function ($cat) use ($search): void {
                        $cat->where('name', 'like', "%{$search}%");
                    });
            });
        }

        if ($request->filled('min_price')) {
            $query->where('estimated_price', '>=', (float) $request->query('min_price'));
        }

        if ($request->filled('max_price')) {
            $query->where('estimated_price', '<=', (float) $request->query('max_price'));
        }

        $allowedSorts = ['name', 'estimated_price', 'created_at'];
        $sortBy = in_array($request->query('sort_by'), $allowedSorts, true)
            ? $request->query('sort_by')
            : 'created_at';
        $sortDir = strtolower((string) $request->query('sort_dir')) === 'asc' ? 'asc' : 'desc';

        $query->orderBy($sortBy, $sortDir);

        $perPage = max(1, min(100, (int) $request->query('per_page', 15)));

        return $this->paginatedResponse(
            $query->paginate($perPage),
            'Daftar layanan perbaikan berhasil diambil.'
        );
    }

    /**
     * Show detailed information for a repair service item.
     */
    public function show(Request $request, Item $item): JsonResponse
    {
        $isAdmin = $request->user('sanctum')?->isAdmin() === true;

        if (! $item->is_active && ! $isAdmin) {
            return $this->errorResponse('Layanan perbaikan tidak ditemukan.', 404);
        }

        return $this->successResponse($item->load('category'), 'Detail layanan berhasil diambil.');
    }

    /**
     * Create a new repair service item (Admin only).
     */
    public function store(StoreItemRequest $request): JsonResponse
    {
        $validated = $request->validated();
        unset($validated['image']);

        if ($request->hasFile('image')) {
            $validated['image'] = MediaStorage::replace($request->file('image'), null, 'items/images');
        }

        $validated['is_active'] = $validated['is_active'] ?? true;

        $item = Item::create($validated);

        return $this->successResponse(
            $item->load('category'),
            'Layanan perbaikan berhasil ditambahkan.',
            201
        );
    }

    /**
     * Update an existing repair service item (Admin only).
     */
    public function update(UpdateItemRequest $request, Item $item): JsonResponse
    {
        $validated = $request->validated();
        unset($validated['image']);

        if ($request->hasFile('image')) {
            $validated['image'] = MediaStorage::replace(
                $request->file('image'),
                $item->image,
                'items/images'
            );
        }

        $item->fill($validated);
        $item->save();

        return $this->successResponse(
            $item->fresh('category'),
            'Layanan perbaikan berhasil diperbarui.'
        );
    }

    /**
     * Delete a repair service item if not referenced in historical transactions (Admin only).
     */
    public function destroy(Item $item): JsonResponse
    {
        if ($item->transactionDetails()->exists()) {
            return $this->errorResponse(
                'Layanan tidak dapat dihapus karena sudah terpakai pada transaksi servis. Nonaktifkan layanan sebagai gantinya.',
                422
            );
        }

        MediaStorage::deleteIfLocal($item->image);
        $item->delete();

        return $this->successResponse(null, 'Layanan perbaikan berhasil dihapus.');
    }
}
