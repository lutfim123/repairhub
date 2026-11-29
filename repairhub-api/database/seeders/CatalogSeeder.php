<?php

namespace Database\Seeders;

use App\Models\Category;
use App\Models\Item;
use Illuminate\Database\Seeder;

class CatalogSeeder extends Seeder
{
    /**
     * Seed electronic categories and repair service items.
     */
    public function run(): void
    {
        $catalog = [
            [
                'name' => 'Smartphone / HP',
                'description' => 'Perbaikan perangkat ponsel Android & iOS (layar, baterai, konektor, software).',
                'items' => [
                    [
                        'name' => 'Ganti LCD / Touchscreen',
                        'description' => 'Penggantian modul layar retak, bergaris, atau tidak responsif beserta kalibrasi.',
                        'estimated_price' => 450000,
                        'estimated_duration' => '1 - 2 Hari',
                    ],
                    [
                        'name' => 'Ganti Baterai Smartphone',
                        'description' => 'Penggantian baterai bocor, kembung, atau drop dengan garansi servis.',
                        'estimated_price' => 200000,
                        'estimated_duration' => '2 - 4 Jam',
                    ],
                    [
                        'name' => 'Perbaikan Port Charging',
                        'description' => 'Pembersihan atau penggantian konektor USB-C / Lightning yang longgar atau mati.',
                        'estimated_price' => 150000,
                        'estimated_duration' => '3 - 5 Jam',
                    ],
                ],
            ],
            [
                'name' => 'Laptop',
                'description' => 'Servis laptop hardware maupun software termasuk pembersihan termal dan komponen.',
                'items' => [
                    [
                        'name' => 'Cleaning & Ganti Thermal Paste',
                        'description' => 'Pembersihan debu kipas, heatsink, serta penggantian thermal paste prosesor/GPU.',
                        'estimated_price' => 175000,
                        'estimated_duration' => '2 - 3 Jam',
                    ],
                    [
                        'name' => 'Ganti Keyboard Laptop',
                        'description' => 'Penggantian keyboard laptop error, macet, atau beberapa tombol tidak berfungsi.',
                        'estimated_price' => 350000,
                        'estimated_duration' => '1 Hari',
                    ],
                    [
                        'name' => 'Install Ulang OS & Optimasi Sistem',
                        'description' => 'Instalasi sistem operasi bersih, driver resmi, dan pengecekan kesehatan SSD/HDD.',
                        'estimated_price' => 125000,
                        'estimated_duration' => '3 - 4 Jam',
                    ],
                ],
            ],
            [
                'name' => 'Televisi',
                'description' => 'Layanan perbaikan LED/LCD/Smart TV untuk kerusakan daya, backlight, maupun panel.',
                'items' => [
                    [
                        'name' => 'Perbaikan Power Supply TV',
                        'description' => 'Pengecekan dan perbaikan modul PSU untuk TV mati total atau standby berkedip.',
                        'estimated_price' => 320000,
                        'estimated_duration' => '2 - 3 Hari',
                    ],
                    [
                        'name' => 'Ganti Lampu Backlight LED TV',
                        'description' => 'Penggantian strip backlight untuk TV ada suara namun layar gelap.',
                        'estimated_price' => 400000,
                        'estimated_duration' => '2 Hari',
                    ],
                ],
            ],
            [
                'name' => 'AC',
                'description' => 'Perawatan berkala, cuci unit indoor/outdoor, dan perbaikan kebocoran AC.',
                'items' => [
                    [
                        'name' => 'Cuci AC & Pengecekan Tekanan Freon',
                        'description' => 'Pembersihan evaporator, filter, kondensor, serta pengecekan arus dan freon.',
                        'estimated_price' => 100000,
                        'estimated_duration' => '1 - 2 Jam',
                    ],
                    [
                        'name' => 'Isi Freon & Perbaikan Kebocoran Pipa',
                        'description' => 'Deteksi titik bocor, las sambungan pipa, vakum sistem, dan isi ulang freon.',
                        'estimated_price' => 275000,
                        'estimated_duration' => '2 - 4 Jam',
                    ],
                ],
            ],
        ];

        foreach ($catalog as $categoryData) {
            $category = Category::updateOrCreate(
                ['name' => $categoryData['name']],
                ['description' => $categoryData['description']]
            );

            foreach ($categoryData['items'] as $itemData) {
                Item::updateOrCreate(
                    [
                        'category_id' => $category->id,
                        'name' => $itemData['name'],
                    ],
                    [
                        'description' => $itemData['description'],
                        'estimated_price' => $itemData['estimated_price'],
                        'estimated_duration' => $itemData['estimated_duration'],
                        'is_active' => true,
                    ]
                );
            }
        }
    }
}
