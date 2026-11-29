<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Category\StoreCategoryRequest;
use App\Http\Requests\Category\UpdateCategoryRequest;
use App\Models\Category;
use App\Support\MediaStorage;
use App\Traits\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class CategoryController extends Controller
{
    use ApiResponse;

    /**
     * List electronic device categories with optional keyword search.
     */
    public function index(Request $request): JsonResponse
    {
        $isAdmin = $request->user('sanctum')?->isAdmin() === true;

        $query = Category::query()->orderBy('name');

        if ($isAdmin) {
            $query->withCount('items');
        } else {
            $query->withCount(['activeItems as items_count']);
        }

        if ($search = trim((string) $request->query('search', ''))) {
            $query->where(function ($q) use ($search): void {
                $q->where('name', 'like', "%{$search}%")
                    ->orWhere('description', 'like', "%{$search}%");
            });
        }

        if ($request->filled('per_page')) {
            $perPage = max(1, min(100, (int) $request->query('per_page', 15)));

            return $this->paginatedResponse(
                $query->paginate($perPage),
                'Daftar kategori berhasil diambil.'
            );
        }

        return $this->successResponse($query->get(), 'Daftar kategori berhasil diambil.');
    }

    /**
     * Display a single category along with its repair service items.
     */
    public function show(Request $request, Category $category): JsonResponse
    {
        $isAdmin = $request->user('sanctum')?->isAdmin() === true;

        $category->load([
            'items' => function ($query) use ($isAdmin): void {
                if (! $isAdmin) {
                    $query->where('is_active', true);
                }
                $query->orderBy('name');
            },
        ]);

        return $this->successResponse($category, 'Detail kategori berhasil diambil.');
    }

    /**
     * Create a new category (Admin only).
     */
    public function store(StoreCategoryRequest $request): JsonResponse
    {
        $validated = $request->validated();
        unset($validated['icon']);

        if ($request->hasFile('icon')) {
            $validated['icon'] = MediaStorage::replace($request->file('icon'), null, 'categories/icons');
        }

        $category = Category::create($validated);

        return $this->successResponse($category, 'Kategori berhasil ditambahkan.', 201);
    }

    /**
     * Update an existing category (Admin only).
     */
    public function update(UpdateCategoryRequest $request, Category $category): JsonResponse
    {
        $validated = $request->validated();
        unset($validated['icon']);

        if ($request->hasFile('icon')) {
            $validated['icon'] = MediaStorage::replace(
                $request->file('icon'),
                $category->icon,
                'categories/icons'
            );
        }

        $category->fill($validated);
        $category->save();

        return $this->successResponse($category->fresh(), 'Kategori berhasil diperbarui.');
    }

    /**
     * Delete a category when it has no associated repair items (Admin only).
     */
    public function destroy(Category $category): JsonResponse
    {
        if ($category->items()->exists()) {
            return $this->errorResponse(
                'Kategori tidak dapat dihapus karena masih memiliki data layanan.',
                422
            );
        }

        MediaStorage::deleteIfLocal($category->icon);
        $category->delete();

        return $this->successResponse(null, 'Kategori berhasil dihapus.');
    }
}
