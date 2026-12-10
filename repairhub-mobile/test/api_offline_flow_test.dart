import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:repairhub_mobile/app.dart';
import 'package:repairhub_mobile/core/network/repairhub_api_client.dart';
import 'package:repairhub_mobile/state/repairhub_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('id_ID');
  });

  Future<void> setPhoneSurface(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
  }

  testWidgets(
      'API mode handles negative 401 login, positive login, and offline warning banner',
      (WidgetTester tester) async {
    await setPhoneSurface(tester);
    SharedPreferences.setMockInitialValues(<String, Object>{});

    bool simulateOffline = false;

    final mockClient = MockClient((http.Request request) async {
      if (simulateOffline) {
        throw const SocketException('Network unreachable');
      }

      final path = request.url.path;

      if (path.endsWith('/login') && request.method == 'POST') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        if (body['password'] != 'User123!') {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'success': false,
              'message': 'Email atau password salah.',
            }),
            401,
          );
        }
        return http.Response(
          jsonEncode(<String, dynamic>{
            'success': true,
            'message': 'Login berhasil.',
            'data': <String, dynamic>{
              'token': 'sanctum-test-token-123',
              'token_type': 'Bearer',
              'user': <String, dynamic>{
                'id': 2,
                'name': 'Sari Wulandari',
                'email': 'sari@repairhub.id',
                'role': 'user',
                'phone': '0812-7777-8888',
                'address': 'Jl. Pahlawan No. 10, Surabaya',
              },
            },
          }),
          200,
        );
      }

      if (path.endsWith('/profile')) {
        return http.Response(
          jsonEncode(<String, dynamic>{
            'success': true,
            'data': <String, dynamic>{
              'id': 2,
              'name': 'Sari Wulandari',
              'email': 'sari@repairhub.id',
              'role': 'user',
              'phone': '0812-7777-8888',
              'address': 'Jl. Pahlawan No. 10, Surabaya',
            },
          }),
          200,
        );
      }

      if (path.endsWith('/categories')) {
        return http.Response(
          jsonEncode(<String, dynamic>{
            'success': true,
            'data': <Map<String, dynamic>>[
              <String, dynamic>{
                'id': 1,
                'name': 'Smartphone / HP',
                'items_count': 1,
              },
            ],
          }),
          200,
        );
      }

      if (path.endsWith('/items')) {
        return http.Response(
          jsonEncode(<String, dynamic>{
            'success': true,
            'data': <Map<String, dynamic>>[
              <String, dynamic>{
                'id': 1,
                'category_id': 1,
                'name': 'Ganti LCD iPhone 11',
                'estimated_price': '450000.00',
                'estimated_duration': '1 - 2 Hari',
                'is_active': true,
              },
            ],
          }),
          200,
        );
      }

      if (path.endsWith('/transactions')) {
        return http.Response(
          jsonEncode(<String, dynamic>{
            'success': true,
            'data': const <Map<String, dynamic>>[],
          }),
          200,
        );
      }

      if (path.endsWith('/notifications')) {
        return http.Response(
          jsonEncode(<String, dynamic>{
            'success': true,
            'data': const <Map<String, dynamic>>[],
            'meta': <String, dynamic>{'unread_count': 0},
          }),
          200,
        );
      }

      return http.Response(jsonEncode(<String, dynamic>{'success': true}), 200);
    });

    final store = RepairHubStore(
      useApi: true,
      apiClient: RepairHubApiClient(
        httpClient: mockClient,
        baseUrl: 'https://repairhub-demo.koyeb.app/api',
      ),
    );

    await tester.pumpWidget(RepairHubApp(store: store));
    await tester.pumpAndSettle();

    // 1. Negative Login (wrong password -> 401 message shown, no crash)
    final textFields = find.byType(TextField);
    await tester.enterText(textFields.at(0), 'sari@repairhub.id');
    await tester.enterText(textFields.at(1), 'SalahPassword');
    await tester.tap(find.text('Masuk').last);
    await tester.pumpAndSettle();

    expect(find.text('Email atau password salah.'), findsOneWidget);

    // 2. Positive Login -> transitions to Home with API user & decimal price parsed
    await tester.enterText(textFields.at(1), 'User123!');
    await tester.tap(find.text('Masuk').last);
    await tester.pumpAndSettle();

    expect(find.text('Sari'), findsOneWidget);
    expect(find.text('Ganti LCD iPhone 11'), findsOneWidget);

    // 3. Offline condition -> shows "Tidak ada koneksi" banner, then recovers on "Coba lagi"
    simulateOffline = true;
    await store.refreshAll();
    await tester.pumpAndSettle();

    expect(find.text('Tidak ada koneksi'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);

    simulateOffline = false;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(find.text('Tidak ada koneksi'), findsNothing);
  });
}
