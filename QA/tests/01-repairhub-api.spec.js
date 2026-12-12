// @ts-check
// Pengujian QA Otomatis REST API RepairHub (Non-Destructive / Production-Safe)
// Mengikuti konvensi QA/CLAUDE.md: fixture lib/fixtures.js, metadata tc(), kredensial dari .env.
const { test, expect } = require('../lib/fixtures');
const { BASE_URL, credentials } = require('../lib/env');

const API_BASE = `${BASE_URL}/api`;

test.describe('RepairHub Live REST API QA Suite', () => {
  test('TC-API-01 Health check server Laravel aktif', async ({ request, tc }) => {
    tc({
      module: 'ENV',
      feature: 'ENV-01',
      featureName: 'HEALTH_CHECK',
      requirement: 'Server Railway online',
      role: 'PUBLIC',
      type: 'Environment',
      priority: 'Critical',
      expected: 'Endpoint /up merespons HTTP 200 OK',
    });

    const res = await request.get(`${BASE_URL}/up`);
    expect(res.status()).toBe(200);
  });

  test('TC-API-02 Katalog kategori perangkat publik tersedia', async ({ request, tc }) => {
    tc({
      module: 'MOD-03',
      feature: 'CAT-01',
      featureName: 'CATEGORIES_LIST',
      requirement: 'Target 72 Katalog Kategori',
      role: 'PUBLIC',
      type: 'Positive',
      priority: 'High',
      expected: 'GET /api/categories mengembalikan 200 OK dan 4 kategori perangkat',
    });

    const res = await request.get(`${API_BASE}/categories`, {
      headers: { Accept: 'application/json' },
    });
    expect(res.status()).toBe(200);
    const body = await res.json();
    expect(body.success).toBe(true);
    expect(Array.isArray(body.data)).toBe(true);
    expect(body.data.length).toBeGreaterThanOrEqual(4);
  });

  test('TC-API-03 Katalog layanan servis publik & pencarian berfungsi', async ({ request, tc }) => {
    tc({
      module: 'MOD-03',
      feature: 'ITEM-01',
      featureName: 'ITEMS_CATALOG',
      requirement: 'Target 74 Katalog & Pencarian Layanan',
      role: 'PUBLIC',
      type: 'Positive',
      priority: 'High',
      expected: 'GET /api/items mengembalikan 200 OK beserta daftar layanan dengan harga estimasi',
    });

    const res = await request.get(`${API_BASE}/items`, {
      headers: { Accept: 'application/json' },
    });
    expect(res.status()).toBe(200);
    const body = await res.json();
    expect(body.success).toBe(true);
    expect(Array.isArray(body.data)).toBe(true);
    expect(body.data.length).toBeGreaterThan(0);
    expect(body.data[0]).toHaveProperty('name');
    expect(body.data[0]).toHaveProperty('estimated_price');
  });

  test('TC-API-04 Login negatif ditolak saat kata sandi salah', async ({ request, tc }) => {
    tc({
      module: 'MOD-01',
      feature: 'AUTH-02',
      featureName: 'LOGIN_NEGATIVE_WRONG_PASSWORD',
      requirement: 'Target 70 Autentikasi',
      role: 'PUBLIC',
      type: 'Negative',
      priority: 'Critical',
      expected: 'POST /api/login dengan password salah merespons 401/422 tanpa token',
    });

    const { user } = credentials('USER');
    const res = await request.post(`${API_BASE}/login`, {
      headers: { Accept: 'application/json' },
      data: { email: user, password: 'WrongPassword!999' },
    });
    expect([401, 422]).toContain(res.status());
    const body = await res.json();
    expect(body.success).toBe(false);
    expect(body?.data?.token).toBeFalsy();
  });

  test('TC-API-05 Login negatif ditolak saat input kosong (validasi 422)', async ({ request, tc }) => {
    tc({
      module: 'MOD-01',
      feature: 'AUTH-03',
      featureName: 'LOGIN_NEGATIVE_EMPTY',
      requirement: 'Target 70 Validasi Login',
      role: 'PUBLIC',
      type: 'Negative',
      priority: 'High',
      expected: 'POST /api/login dengan payload kosong mengembalikan HTTP 422',
    });

    const res = await request.post(`${API_BASE}/login`, {
      headers: { Accept: 'application/json' },
      data: { email: '', password: '' },
    });
    expect(res.status()).toBe(422);
  });

  test('TC-API-06 Endpoint terproteksi menolak akses tanpa Bearer token', async ({ request, tc }) => {
    tc({
      module: 'MOD-01',
      feature: 'AUTH-04',
      featureName: 'AUTH_GUARD',
      requirement: 'Proteksi Laravel Sanctum',
      role: 'PUBLIC',
      type: 'Security',
      priority: 'Critical',
      expected: 'GET /api/dashboard tanpa token mengembalikan HTTP 401 Unauthorized',
    });

    const res = await request.get(`${API_BASE}/dashboard`, {
      headers: { Accept: 'application/json' },
    });
    expect(res.status()).toBe(401);
  });

  test('TC-API-07 Alur Pelanggan (Login, Dashboard, Transaksi, Profil, Role Guard, Logout)', async ({ request, tc }) => {
    tc({
      module: 'MOD-02',
      feature: 'CUST-FLOW',
      featureName: 'CUSTOMER_READ_AND_ROLE_GUARD',
      requirement: 'Target 70, 71, 74, 78, 79 & Pemisahan Peran',
      role: 'USER',
      type: 'Positive',
      priority: 'Critical',
      expected: 'Pelanggan dapat mengakses dashboard/transaksi/notifikasi/profil, ditolak di /admin/dashboard (403), dan logout sukses',
    });

    const { user, pass } = credentials('USER');
    const loginRes = await request.post(`${API_BASE}/login`, {
      headers: { Accept: 'application/json' },
      data: { email: user, password: pass },
    });
    expect(loginRes.status()).toBe(200);
    const loginBody = await loginRes.json();
    expect(loginBody.success).toBe(true);
    const token = loginBody?.data?.token;
    expect(typeof token).toBe('string');

    const authHeaders = {
      Accept: 'application/json',
      Authorization: `Bearer ${token}`,
    };

    try {
      const dashRes = await request.get(`${API_BASE}/dashboard`, { headers: authHeaders });
      expect(dashRes.status()).toBe(200);

      const txRes = await request.get(`${API_BASE}/transactions`, { headers: authHeaders });
      expect(txRes.status()).toBe(200);

      const notifRes = await request.get(`${API_BASE}/notifications`, { headers: authHeaders });
      expect(notifRes.status()).toBe(200);

      const profileRes = await request.get(`${API_BASE}/profile`, { headers: authHeaders });
      expect(profileRes.status()).toBe(200);

      // Role guard: Pelanggan tidak boleh mengakses endpoint Admin
      const adminGuardRes = await request.get(`${API_BASE}/admin/dashboard`, { headers: authHeaders });
      expect(adminGuardRes.status()).toBe(403);
    } finally {
      const logoutRes = await request.post(`${API_BASE}/logout`, { headers: authHeaders });
      expect(logoutRes.status()).toBe(200);
    }
  });

  test('TC-API-08 Alur Admin/Teknisi (Login, Admin Dashboard, Daftar Antrean, Logout)', async ({ request, tc }) => {
    tc({
      module: 'MOD-05',
      feature: 'ADMIN-FLOW',
      featureName: 'ADMIN_READ_FLOW',
      requirement: 'Target 71 & 76 Panel Admin',
      role: 'ADMIN',
      type: 'Positive',
      priority: 'Critical',
      expected: 'Admin dapat login, mengakses /api/admin/dashboard dan /api/transactions (200 OK), lalu logout',
    });

    const { user, pass } = credentials('ADMIN');
    const loginRes = await request.post(`${API_BASE}/login`, {
      headers: { Accept: 'application/json' },
      data: { email: user, password: pass },
    });
    expect(loginRes.status()).toBe(200);
    const loginBody = await loginRes.json();
    expect(loginBody.success).toBe(true);
    expect(loginBody?.data?.user?.role).toBe('admin');
    const token = loginBody?.data?.token;
    expect(typeof token).toBe('string');

    const authHeaders = {
      Accept: 'application/json',
      Authorization: `Bearer ${token}`,
    };

    try {
      const adminDashRes = await request.get(`${API_BASE}/admin/dashboard`, { headers: authHeaders });
      expect(adminDashRes.status()).toBe(200);

      const txRes = await request.get(`${API_BASE}/transactions`, { headers: authHeaders });
      expect(txRes.status()).toBe(200);
    } finally {
      const logoutRes = await request.post(`${API_BASE}/logout`, { headers: authHeaders });
      expect(logoutRes.status()).toBe(200);
    }
  });
});
