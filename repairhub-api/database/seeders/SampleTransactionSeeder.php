<?php

namespace Database\Seeders;

use App\Models\Item;
use App\Models\Notification;
use App\Models\Transaction;
use App\Models\TransactionDetail;
use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Storage;

class SampleTransactionSeeder extends Seeder
{
    /**
     * Seed sample transactions and notifications across lifecycle states.
     */
    public function run(): void
    {
        if (Transaction::exists()) {
            return;
        }

        $customer = User::where('email', 'user@repairhub.id')->first();
        $admin = User::where('role', User::ROLE_ADMIN)->first();
        if (! $customer || ! $admin) {
            return;
        }

        $samplePhotoPath = 'transactions/devices/sample-device.png';
        if (! Storage::disk('public')->exists($samplePhotoPath)) {
            $tinyPng = base64_decode(
                'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg=='
            );
            Storage::disk('public')->put($samplePhotoPath, $tinyPng);
        }

        $lcdItem = Item::where('name', 'Ganti LCD / Touchscreen')->first();
        $batteryItem = Item::where('name', 'Ganti Baterai Smartphone')->first();
        $cleaningItem = Item::where('name', 'Cleaning & Ganti Thermal Paste')->first();
        if (! $lcdItem || ! $batteryItem || ! $cleaningItem) {
            return;
        }

        $pendingTx = Transaction::create([
            'transaction_code' => 'RH-20261128-0001',
            'user_id' => $customer->id,
            'device_brand' => 'Samsung',
            'device_model' => 'Galaxy A54',
            'problem_description' => 'Layar retak di bagian pojok kanan dan baterai cepat habis.',
            'device_photo' => $samplePhotoPath,
            'status' => Transaction::STATUS_PENDING,
            'estimated_total' => $lcdItem->estimated_price + $batteryItem->estimated_price,
            'submitted_at' => now()->subHours(3),
        ]);

        TransactionDetail::create([
            'transaction_id' => $pendingTx->id,
            'item_id' => $lcdItem->id,
            'quantity' => 1,
            'unit_price' => $lcdItem->estimated_price,
            'subtotal' => $lcdItem->estimated_price,
            'notes' => 'Mohon dicek juga touch bagian bawah.',
        ]);

        TransactionDetail::create([
            'transaction_id' => $pendingTx->id,
            'item_id' => $batteryItem->id,
            'quantity' => 1,
            'unit_price' => $batteryItem->estimated_price,
            'subtotal' => $batteryItem->estimated_price,
            'notes' => null,
        ]);

        Notification::create([
            'user_id' => $customer->id,
            'transaction_id' => $pendingTx->id,
            'title' => 'Pengajuan Servis Dikirim',
            'message' => "Pengajuan servis {$pendingTx->transaction_code} berhasil dikirim dan menunggu konfirmasi admin.",
            'is_read' => false,
        ]);

        Notification::create([
            'user_id' => $admin->id,
            'transaction_id' => $pendingTx->id,
            'title' => 'Permintaan Servis Baru',
            'message' => "Pengajuan servis {$pendingTx->transaction_code} dari {$customer->name} (Samsung Galaxy A54) menunggu verifikasi.",
            'is_read' => false,
        ]);

        $completedTx = Transaction::create([
            'transaction_code' => 'RH-20261125-0001',
            'user_id' => $customer->id,
            'device_brand' => 'Asus',
            'device_model' => 'ROG Zephyrus G14',
            'problem_description' => 'Suhu laptop cepat panas dan kipas berisik saat rendering.',
            'device_photo' => $samplePhotoPath,
            'status' => Transaction::STATUS_COMPLETED,
            'estimated_total' => $cleaningItem->estimated_price,
            'final_cost' => 175000,
            'technician_notes' => 'Debu heatsink sudah dibersihkan dan thermal paste diganti baru.',
            'submitted_at' => now()->subDays(3),
            'completed_at' => now()->subDays(2),
        ]);

        TransactionDetail::create([
            'transaction_id' => $completedTx->id,
            'item_id' => $cleaningItem->id,
            'quantity' => 1,
            'unit_price' => $cleaningItem->estimated_price,
            'subtotal' => $cleaningItem->estimated_price,
            'notes' => null,
        ]);

        Notification::create([
            'user_id' => $customer->id,
            'transaction_id' => $completedTx->id,
            'title' => 'Servis Selesai',
            'message' => "Servis {$completedTx->transaction_code} telah selesai. Total biaya akhir: Rp 175.000.",
            'is_read' => true,
        ]);
    }
}
