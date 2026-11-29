<?php

use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\CategoryController;
use App\Http\Controllers\Api\DashboardController;
use App\Http\Controllers\Api\ItemController;
use App\Http\Controllers\Api\NotificationController;
use App\Http\Controllers\Api\ProfileController;
use App\Http\Controllers\Api\TransactionController;
use Illuminate\Support\Facades\Route;

// Target 70: Register & Login (Public)
Route::post('/register', [AuthController::class, 'register']);
Route::post('/login', [AuthController::class, 'login']);

// Target 72 & 74: Public Read Catalog (Categories & Repair Items with Search/Filter/Detail)
Route::get('/categories', [CategoryController::class, 'index']);
Route::get('/categories/{category}', [CategoryController::class, 'show']);
Route::get('/items', [ItemController::class, 'index']);
Route::get('/items/{item}', [ItemController::class, 'show']);

Route::middleware('auth:sanctum')->group(function (): void {
    // Target 70: Logout
    Route::post('/logout', [AuthController::class, 'logout']);

    // Target 71: Dashboard (Role-aware: User / Admin)
    Route::get('/dashboard', [DashboardController::class, 'index']);

    // Target 79: User Profile
    Route::get('/profile', [ProfileController::class, 'show']);
    Route::match(['put', 'post'], '/profile', [ProfileController::class, 'update']);
    Route::put('/profile/password', [ProfileController::class, 'updatePassword']);

    // Target 78: Notifications
    Route::get('/notifications', [NotificationController::class, 'index']);
    Route::match(['patch', 'post'], '/notifications/read-all', [NotificationController::class, 'markAllAsRead']);
    Route::match(['patch', 'post'], '/notifications/{notification}/read', [NotificationController::class, 'markAsRead']);

    // Target 74 & 78: Transactions List, History & Detail (Scoped by role)
    Route::get('/transactions', [TransactionController::class, 'index']);
    Route::get('/transactions/history', [TransactionController::class, 'history']);
    Route::get('/transactions/{transaction}', [TransactionController::class, 'show']);

    // Customer-only Transaction Actions (Target 75 & Cancel)
    Route::middleware('role:user')->group(function (): void {
        Route::post('/transactions', [TransactionController::class, 'store']);
        Route::post('/transactions/{transaction}/photo', [TransactionController::class, 'updatePhoto']);
        Route::post('/transactions/{transaction}/cancel', [TransactionController::class, 'cancel']);
    });

    // Admin-only Management & Verification Endpoints (Target 71, 72, 73, 76, 77)
    Route::middleware('role:admin')->group(function (): void {
        Route::get('/admin/dashboard', [DashboardController::class, 'admin']);

        // Master Data Categories CRUD
        Route::post('/categories', [CategoryController::class, 'store']);
        Route::match(['put', 'patch', 'post'], '/categories/{category}', [CategoryController::class, 'update']);
        Route::delete('/categories/{category}', [CategoryController::class, 'destroy']);

        // Master Data Repair Services CRUD
        Route::post('/items', [ItemController::class, 'store']);
        Route::match(['put', 'patch', 'post'], '/items/{item}', [ItemController::class, 'update']);
        Route::delete('/items/{item}', [ItemController::class, 'destroy']);

        // Service Request Verification & Status/Cost Updates
        Route::match(['post', 'patch'], '/transactions/{transaction}/accept', [TransactionController::class, 'accept']);
        Route::match(['post', 'patch'], '/transactions/{transaction}/reject', [TransactionController::class, 'reject']);
        Route::match(['put', 'patch', 'post'], '/transactions/{transaction}/status', [TransactionController::class, 'updateStatus']);
    });
});
