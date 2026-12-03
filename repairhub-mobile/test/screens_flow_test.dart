import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:repairhub_mobile/app.dart';
import 'package:repairhub_mobile/core/motion/app_motion.dart';
import 'package:repairhub_mobile/models/user_model.dart';
import 'package:repairhub_mobile/state/repairhub_store.dart';

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('id_ID');
  });

  Future<void> setPhoneSurface(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
  }

  testWidgets('Auth screen toggles Masuk and Daftar with required fields',
      (WidgetTester tester) async {
    await setPhoneSurface(tester);
    final store = RepairHubStore(authenticated: false);
    await tester.pumpWidget(RepairHubApp(store: store));

    expect(find.text('RepairHub'), findsOneWidget);
    expect(find.text('Masuk'), findsNWidgets(2)); // tab + button

    await tester.tap(find.text('Daftar'));
    await tester.pump();
    await tester.pump(AppMotion.expandDuration);

    expect(find.text('NAMA LENGKAP'), findsOneWidget);
    expect(find.text('ALAMAT (OPSIONAL)'), findsOneWidget);
    expect(find.text('Minimal 8 karakter'), findsOneWidget);
    expect(find.text('KONFIRMASI KATA SANDI'), findsOneWidget);
  });

  testWidgets(
      'Customer flows render without overflow at 390x844 and support booking + profile password sheet',
      (WidgetTester tester) async {
    await setPhoneSurface(tester);
    final store = RepairHubStore(
      authenticated: true,
      initialRole: UserRole.user,
    );
    await tester.pumpWidget(RepairHubApp(store: store));

    expect(find.textContaining('Halo, '), findsOneWidget);
    expect(find.text('LAYANAN TERBARU'), findsOneWidget);
    expect(find.text('Ajukan servis baru'), findsOneWidget);

    // Navigate to Layanan tab
    await tester.tap(find.text('LAYANAN'));
    await tester.pump();
    await tester.pump(AppMotion.stateChangeDuration);
    expect(find.text('2 layanan dipilih · '), findsOneWidget);

    // Open Ajukan Servis
    await tester.tap(find.text('Lanjut ajukan'));
    await tester.pumpAndSettle();
    expect(find.text('MEREK PERANGKAT'), findsOneWidget);
    expect(find.text('MODEL / TIPE PERANGKAT'), findsOneWidget);
    expect(find.text('FOTO KERUSAKAN (WAJIB)'), findsOneWidget);

    // Go back and inspect Servis Saya (7 statuses)
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();

    await tester.tap(find.text('SERVIS SAYA'));
    await tester.pump();
    await tester.pump(AppMotion.stateChangeDuration);
    expect(find.text('AKTIF'), findsNWidgets(2));

    await tester.tap(find.text('RIWAYAT').first);
    await tester.pumpAndSettle();
    expect(find.text('DIBATALKAN'), findsOneWidget);

    // Go to Profil and open Ubah kata sandi sheet with keyboard viewInsets
    await tester.tap(find.text('PROFIL'));
    await tester.pump();
    await tester.pump(AppMotion.stateChangeDuration);

    await tester.ensureVisible(find.text('Ubah kata sandi'));
    await tester.tap(find.text('Ubah kata sandi'));
    await tester.pumpAndSettle();
    expect(find.text('Simpan kata sandi'), findsOneWidget);
    expect(find.text('Minimal 8 karakter'), findsOneWidget);

    // Simulate soft keyboard open (Section 8.6)
    tester.view.viewInsets = FakeViewPadding(
      bottom: 300 * tester.view.devicePixelRatio,
    );
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Simpan kata sandi'));
    expect(find.text('Simpan kata sandi'), findsOneWidget);
  });

  testWidgets('Admin flows include Diterima tab, Semua Servis, and Kategori sheet',
      (WidgetTester tester) async {
    await setPhoneSurface(tester);
    final store = RepairHubStore(
      authenticated: true,
      initialRole: UserRole.admin,
    );
    await tester.pumpWidget(RepairHubApp(store: store));

    expect(find.text('Antrean'), findsOneWidget);
    expect(find.text('PENDAPATAN SELESAI'), findsOneWidget);
    expect(find.text('Diterima'), findsOneWidget);

    // Tap Terima on first pending card
    await tester.tap(find.text('Terima').first);
    await tester.pumpAndSettle();

    // Switch to Servis tab (7 statuses)
    await tester.tap(find.text('SERVIS'));
    await tester.pump();
    await tester.pump(AppMotion.stateChangeDuration);
    expect(find.text('Semua Servis'), findsOneWidget);

    // Switch to Layanan tab -> Kategori segment -> open Tambah kategori sheet
    await tester.tap(find.text('LAYANAN'));
    await tester.pump();
    await tester.pump(AppMotion.stateChangeDuration);
    expect(find.text('Kelola Layanan'), findsOneWidget);

    await tester.tap(find.text('Kategori'));
    await tester.pump();
    await tester.pump(AppMotion.stateChangeDuration);

    await tester.tap(find.text('Tambah kategori'));
    await tester.pumpAndSettle();
    expect(find.text('Simpan kategori'), findsOneWidget);
  });
}
