<?php

namespace Database\Seeders;

use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;

class UserSeeder extends Seeder
{
    /**
     * Seed initial Admin and Customer accounts.
     */
    public function run(): void
    {
        $admin = User::firstOrNew(['email' => 'admin@repairhub.id']);
        $admin->fill([
            'name' => 'Admin RepairHub',
            'password' => Hash::make('Admin123!'),
            'phone' => '081234567890',
            'address' => 'Jl. Teknologi No. 8, Bandung',
        ]);
        $admin->role = User::ROLE_ADMIN;
        $admin->save();

        $user1 = User::firstOrNew(['email' => 'user@repairhub.id']);
        $user1->fill([
            'name' => 'Muhammad Lutfi Maulana',
            'password' => Hash::make('User123!'),
            'phone' => '081298765432',
            'address' => 'Jl. Merdeka No. 15, Bandung',
        ]);
        $user1->role = User::ROLE_USER;
        $user1->save();

        $user2 = User::firstOrNew(['email' => 'faizal@repairhub.id']);
        $user2->fill([
            'name' => 'Ahmad Faizal Bahri',
            'password' => Hash::make('User123!'),
            'phone' => '081355551234',
            'address' => 'Jl. Ahmad Yani No. 21, Bandung',
        ]);
        $user2->role = User::ROLE_USER;
        $user2->save();
    }
}
