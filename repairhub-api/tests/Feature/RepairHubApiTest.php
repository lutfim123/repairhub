<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Item;
use App\Models\Notification;
use App\Models\Transaction;
use App\Models\User;
use Database\Seeders\CatalogSeeder;
use Database\Seeders\UserSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class RepairHubApiTest extends TestCase
{
    use RefreshDatabase;

    private function createUser(string $role = User::ROLE_USER, array $overrides = []): User
    {
        $user = new User([
            'name' => $overrides['name'] ?? ($role === User::ROLE_ADMIN ? 'Admin Test' : 'User Test'),
            'email' => $overrides['email'] ?? uniqid($role . '_', true) . '@repairhub.id',
            'password' => Hash::make($overrides['password'] ?? 'Password123!'),
            'phone' => $overrides['phone'] ?? '081234567890',
            'address' => $overrides['address'] ?? 'Bandung',
        ]);
        $user->role = $role;
        $user->save();

        return $user;
    }

    public function test_register_login_and_logout_flow_prevents_role_escalation(): void
    {
        $registerResponse = $this->postJson('/api/register', [
            'name' => 'Pelanggan Baru',
            'email' => 'baru@repairhub.id',
            'password' => 'Secret123!',
            'password_confirmation' => 'Secret123!',
            'phone' => '081200001111',
            'address' => 'Jl. Asia Afrika No. 1',
            'role' => 'admin',
        ]);

        $registerResponse->assertCreated()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.user.email', 'baru@repairhub.id')
            ->assertJsonPath('data.user.role', User::ROLE_USER);

        $this->assertDatabaseHas('users', [
            'email' => 'baru@repairhub.id',
            'role' => User::ROLE_USER,
        ]);

        $badLogin = $this->postJson('/api/login', [
            'email' => 'baru@repairhub.id',
            'password' => 'WrongPass!',
        ]);
        $badLogin->assertUnauthorized()->assertJsonPath('success', false);

        $loginResponse = $this->postJson('/api/login', [
            'email' => 'baru@repairhub.id',
            'password' => 'Secret123!',
        ]);

        $loginResponse->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.token_type', 'Bearer')
            ->assertJsonPath('data.user.role', User::ROLE_USER);

        $token = $loginResponse->json('data.token');
        $this->assertNotEmpty($token);

        $logoutResponse = $this->withToken($token)->postJson('/api/logout');
        $logoutResponse->assertOk()->assertJsonPath('success', true);

        $this->assertDatabaseCount('personal_access_tokens', 0);
    }

    public function test_profile_view_update_avatar_and_password(): void
    {
        Storage::fake('public');

        $user = $this->createUser(User::ROLE_USER, ['password' => 'OldPass123!']);
        Sanctum::actingAs($user);

        $this->getJson('/api/profile')
            ->assertOk()
            ->assertJsonPath('data.email', $user->email);

        $avatar = UploadedFile::fake()->image('avatar.jpg', 200, 200);
        $updateResponse = $this->post('/api/profile', [
            'name' => 'Nama Diperbarui',
            'phone' => '081999999999',
            'address' => 'Jl. Braga No. 9',
            'role' => 'admin',
            'avatar' => $avatar,
        ], ['Accept' => 'application/json']);

        $updateResponse->assertOk()
            ->assertJsonPath('data.name', 'Nama Diperbarui')
            ->assertJsonPath('data.role', User::ROLE_USER);

        $user->refresh();
        $this->assertNotNull($user->avatar);
        Storage::disk('public')->assertExists($user->avatar);

        $this->putJson('/api/profile/password', [
            'current_password' => 'Salah123!',
            'password' => 'NewPass123!',
            'password_confirmation' => 'NewPass123!',
        ])->assertStatus(422);

        $this->putJson('/api/profile/password', [
            'current_password' => 'OldPass123!',
            'password' => 'NewPass123!',
            'password_confirmation' => 'NewPass123!',
        ])->assertOk()->assertJsonPath('success', true);

        $this->assertTrue(Hash::check('NewPass123!', $user->fresh()->password));
    }

    public function test_admin_can_crud_categories_and_items_while_user_is_forbidden(): void
    {
        Storage::fake('public');

        $user = $this->createUser(User::ROLE_USER);
        $admin = $this->createUser(User::ROLE_ADMIN);

        Sanctum::actingAs($user);
        $this->postJson('/api/categories', ['name' => 'Audio'])->assertForbidden();
        $this->getJson('/api/admin/dashboard')->assertForbidden();

        Sanctum::actingAs($admin);

        $catCreate = $this->post('/api/categories', [
            'name' => 'Konsol Game',
            'description' => 'Perbaikan PlayStation, Xbox, Nintendo',
            'icon' => UploadedFile::fake()->image('console.png', 128, 128),
        ], ['Accept' => 'application/json']);

        $catCreate->assertCreated()->assertJsonPath('data.name', 'Konsol Game');
        $categoryId = $catCreate->json('data.id');

        $itemCreate = $this->post('/api/items', [
            'category_id' => $categoryId,
            'name' => 'Ganti Port HDMI PS5',
            'description' => 'Penggantian konektor HDMI board',
            'estimated_price' => 375000,
            'estimated_duration' => '1 - 2 Hari',
            'image' => UploadedFile::fake()->image('hdmi.jpg', 300, 200),
            'is_active' => true,
        ], ['Accept' => 'application/json']);

        $itemCreate->assertCreated()->assertJsonPath('data.name', 'Ganti Port HDMI PS5');
        $itemId = $itemCreate->json('data.id');

        // Cannot delete category while items exist
        $this->deleteJson("/api/categories/{$categoryId}")->assertStatus(422);

        // Create inactive item & verify public/user catalog hides it while admin sees it
        $inactiveItem = Item::create([
            'category_id' => $categoryId,
            'name' => 'Servis Nonaktif',
            'estimated_price' => 50000,
            'is_active' => false,
        ]);

        $this->getJson('/api/items?is_active=0')
            ->assertOk()
            ->assertJsonCount(1, 'data');

        Sanctum::actingAs($user);
        $this->getJson("/api/items/{$inactiveItem->id}")->assertNotFound();
        $this->getJson('/api/items?search=HDMI&category_id=' . $categoryId)
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.id', $itemId);

        // Admin can delete unused item and then empty category
        Sanctum::actingAs($admin);
        $this->deleteJson("/api/items/{$inactiveItem->id}")->assertOk();
        $this->deleteJson("/api/items/{$itemId}")->assertOk();
        $this->deleteJson("/api/categories/{$categoryId}")->assertOk();
    }

    public function test_full_service_request_verification_status_cost_notifications_and_history(): void
    {
        Storage::fake('public');
        $this->seed([UserSeeder::class, CatalogSeeder::class]);

        $admin = User::where('email', 'admin@repairhub.id')->firstOrFail();
        $customer = User::where('email', 'user@repairhub.id')->firstOrFail();
        $otherCustomer = User::where('email', 'faizal@repairhub.id')->firstOrFail();

        $lcd = Item::where('name', 'Ganti LCD / Touchscreen')->firstOrFail();
        $battery = Item::where('name', 'Ganti Baterai Smartphone')->firstOrFail();

        // 1. Customer submits service request with photo + multiple items (JSON string style)
        Sanctum::actingAs($customer);
        $createTx = $this->post('/api/transactions', [
            'device_brand' => 'Xiaomi',
            'device_model' => 'Redmi Note 13',
            'problem_description' => 'Layar pecah dan baterai cepat drop.',
            'device_photo' => UploadedFile::fake()->image('xiaomi.jpg', 600, 600),
            'items' => json_encode([
                ['item_id' => $lcd->id, 'quantity' => 1, 'notes' => 'Prioritas'],
                ['item_id' => $battery->id, 'quantity' => 2],
            ]),
        ], ['Accept' => 'application/json']);

        $expectedTotal = (float) $lcd->estimated_price + (2 * (float) $battery->estimated_price);
        $createTx->assertCreated()
            ->assertJsonPath('data.status', Transaction::STATUS_PENDING)
            ->assertJsonPath('data.estimated_total', number_format($expectedTotal, 2, '.', ''))
            ->assertJsonCount(2, 'data.details');

        $txId = $createTx->json('data.id');
        $transaction = Transaction::findOrFail($txId);
        Storage::disk('public')->assertExists($transaction->device_photo);

        // Both customer and admin received notifications
        $this->assertDatabaseHas('notifications', [
            'user_id' => $customer->id,
            'transaction_id' => $txId,
            'title' => 'Pengajuan Servis Dikirim',
        ]);
        $this->assertDatabaseHas('notifications', [
            'user_id' => $admin->id,
            'transaction_id' => $txId,
            'title' => 'Permintaan Servis Baru',
        ]);

        // Another customer cannot view this transaction
        Sanctum::actingAs($otherCustomer);
        $this->getJson("/api/transactions/{$txId}")->assertForbidden();

        // Owner can replace photo while pending
        Sanctum::actingAs($customer);
        $this->post("/api/transactions/{$txId}/photo", [
            'device_photo' => UploadedFile::fake()->image('xiaomi_new.jpg', 500, 500),
        ], ['Accept' => 'application/json'])->assertOk();

        // Dashboard check for user
        $this->getJson('/api/dashboard')
            ->assertOk()
            ->assertJsonPath('data.role', User::ROLE_USER)
            ->assertJsonPath('data.summary.active_services_count', 1);

        // 2. Admin accepts and moves through in_progress -> waiting_payment -> completed
        Sanctum::actingAs($admin);

        // Admin cannot delete an item already linked to a transaction
        $this->deleteJson("/api/items/{$lcd->id}")->assertStatus(422);

        $this->getJson('/api/dashboard')
            ->assertOk()
            ->assertJsonPath('data.role', User::ROLE_ADMIN)
            ->assertJsonPath('data.summary.pending_count', 1);

        $this->postJson("/api/transactions/{$txId}/accept", [
            'technician_notes' => 'Unit diterima di meja teknisi.',
        ])->assertOk()->assertJsonPath('data.status', Transaction::STATUS_ACCEPTED);

        // Cannot transition pending->completed directly or waiting_payment without final_cost
        $this->patchJson("/api/transactions/{$txId}/status", [
            'status' => Transaction::STATUS_COMPLETED,
        ])->assertStatus(422);

        $this->patchJson("/api/transactions/{$txId}/status", [
            'status' => Transaction::STATUS_IN_PROGRESS,
            'technician_notes' => 'Sedang penggantian LCD & baterai.',
        ])->assertOk()->assertJsonPath('data.status', Transaction::STATUS_IN_PROGRESS);

        $this->patchJson("/api/transactions/{$txId}/status", [
            'status' => Transaction::STATUS_WAITING_PAYMENT,
        ])->assertStatus(422);

        $this->patchJson("/api/transactions/{$txId}/status", [
            'status' => Transaction::STATUS_WAITING_PAYMENT,
            'final_cost' => 825000,
        ])->assertOk()
            ->assertJsonPath('data.status', Transaction::STATUS_WAITING_PAYMENT)
            ->assertJsonPath('data.final_cost', '825000.00');

        $this->patchJson("/api/transactions/{$txId}/status", [
            'status' => Transaction::STATUS_COMPLETED,
        ])->assertOk()->assertJsonPath('data.status', Transaction::STATUS_COMPLETED);

        $this->assertNotNull($transaction->fresh()->completed_at);

        // Customer cannot cancel completed service
        Sanctum::actingAs($customer);
        $this->postJson("/api/transactions/{$txId}/cancel")->assertStatus(422);

        // Customer checks history & notifications
        $this->getJson('/api/transactions/history?scope=finished')
            ->assertOk()
            ->assertJsonCount(1, 'data');

        $notifList = $this->getJson('/api/notifications?is_read=0')->assertOk();
        $notifId = $notifList->json('data.0.id');
        $this->assertGreaterThanOrEqual(5, $notifList->json('meta.unread_count'));

        $this->patchJson("/api/notifications/{$notifId}/read")->assertOk();
        $this->patchJson('/api/notifications/read-all')->assertOk();
        $this->getJson('/api/notifications')->assertOk()->assertJsonPath('meta.unread_count', 0);
    }

    public function test_rejection_and_customer_cancellation_workflows(): void
    {
        Storage::fake('public');
        $this->seed([UserSeeder::class, CatalogSeeder::class]);

        $admin = User::where('email', 'admin@repairhub.id')->firstOrFail();
        $customer = User::where('email', 'user@repairhub.id')->firstOrFail();
        $item = Item::firstOrFail();

        Sanctum::actingAs($customer);

        $tx1 = $this->post('/api/transactions', [
            'device_brand' => 'Lenovo',
            'device_model' => 'IdeaPad',
            'problem_description' => 'Mati total',
            'device_photo' => UploadedFile::fake()->image('lenovo.jpg'),
            'items' => [['item_id' => $item->id, 'quantity' => 1]],
        ], ['Accept' => 'application/json'])->assertCreated()->json('data.id');

        $tx2 = $this->post('/api/transactions', [
            'device_brand' => 'Acer',
            'device_model' => 'Aspire 5',
            'problem_description' => 'Keyboard macet',
            'device_photo' => UploadedFile::fake()->image('acer.jpg'),
            'items' => [['item_id' => $item->id, 'quantity' => 1]],
        ], ['Accept' => 'application/json'])->assertCreated()->json('data.id');

        // Customer cancels tx1
        $this->postJson("/api/transactions/{$tx1}/cancel")
            ->assertOk()
            ->assertJsonPath('data.status', Transaction::STATUS_CANCELLED);

        // Admin rejects tx2 (must provide reason)
        Sanctum::actingAs($admin);
        $this->postJson("/api/transactions/{$tx2}/reject", [])->assertStatus(422);

        $this->postJson("/api/transactions/{$tx2}/reject", [
            'rejection_reason' => 'Suku cadang tidak tersedia saat ini.',
        ])->assertOk()
            ->assertJsonPath('data.status', Transaction::STATUS_REJECTED)
            ->assertJsonPath('data.rejection_reason', 'Suku cadang tidak tersedia saat ini.');

        // Cannot transition out of rejected
        $this->postJson("/api/transactions/{$tx2}/accept")->assertStatus(422);

        // Admin search & filter by transaction code and status
        $rejectedCode = Transaction::findOrFail($tx2)->transaction_code;
        $this->getJson("/api/transactions?search={$rejectedCode}&status=rejected")
            ->assertOk()
            ->assertJsonCount(1, 'data');
    }
}
