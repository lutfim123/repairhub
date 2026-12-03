import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:repairhub_mobile/core/motion/app_motion.dart';
import 'package:repairhub_mobile/core/motion/progress_rail.dart';
import 'package:repairhub_mobile/core/motion/rupiah_text.dart';
import 'package:repairhub_mobile/core/motion/status_pill.dart';
import 'package:repairhub_mobile/core/theme/app_theme.dart';
import 'package:repairhub_mobile/models/transaction_model.dart';

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('id_ID');
  });

  Widget wrap(Widget child, {bool disableAnimations = false}) {
    return MaterialApp(
      theme: AppTheme.light(),
      home: MediaQuery(
        data: MediaQueryData(
          size: const Size(390, 844),
          disableAnimations: disableAnimations,
        ),
        child: Scaffold(body: Center(child: child)),
      ),
    );
  }

  testWidgets('StatusPill transitions status and updates liveRegion label',
      (WidgetTester tester) async {
    RepairStatus status = RepairStatus.pending;

    await tester.pumpWidget(
      StatefulBuilder(
        builder: (BuildContext context, StateSetter setState) {
          return wrap(
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                StatusPill(status: status),
                TextButton(
                  onPressed: () =>
                      setState(() => status = RepairStatus.accepted),
                  child: const Text('Update'),
                ),
              ],
            ),
          );
        },
      ),
    );

    expect(find.text('MENUNGGU KONFIRMASI'), findsOneWidget);

    await tester.tap(find.text('Update'));
    await tester.pump();
    await tester.pump();
    await tester.pump(AppMotion.stateChangeDuration);
    await tester.pumpAndSettle();

    expect(find.text('DITERIMA'), findsOneWidget);
    expect(find.text('MENUNGGU KONFIRMASI'), findsNothing);
  });

  testWidgets(
      'ProgressRail step 3 to 4 animates only segment 4 left-to-right',
      (WidgetTester tester) async {
    int step = 3;

    await tester.pumpWidget(
      StatefulBuilder(
        builder: (BuildContext context, StateSetter setState) {
          return wrap(
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 300,
                  child: ProgressRail(currentStep: step),
                ),
                TextButton(
                  onPressed: () => setState(() => step = 4),
                  child: const Text('Advance'),
                ),
              ],
            ),
          );
        },
      ),
    );

    // Initial build has no active progressive fill widget (already settled).
    expect(
      find.byKey(const ValueKey<String>('progress_segment_4_fill')),
      findsNothing,
    );

    await tester.tap(find.text('Advance'));
    await tester.pump();
    await tester.pump(const Duration(microseconds: 60000));

    // Only segment 4 animates via left-to-right fill fraction.
    expect(
      find.byKey(const ValueKey<String>('progress_segment_4_fill')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('progress_segment_1_fill')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey<String>('progress_segment_2_fill')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey<String>('progress_segment_5_fill')),
      findsNothing,
    );

    await tester.pump(AppMotion.stateChangeDuration);
    expect(
      find.byKey(const ValueKey<String>('progress_segment_4_fill')),
      findsNothing,
    );
  });

  testWidgets('RupiahText formats dot separators with tabular numerals',
      (WidgetTester tester) async {
    num price = 450000;

    await tester.pumpWidget(
      StatefulBuilder(
        builder: (BuildContext context, StateSetter setState) {
          return wrap(
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                RupiahText(amount: price, emphasized: true),
                TextButton(
                  onPressed: () => setState(() => price = 650000),
                  child: const Text('Add'),
                ),
              ],
            ),
          );
        },
      ),
    );

    final textWidget = tester.widget<Text>(find.text('Rp 450.000'));
    expect(
      textWidget.style?.fontFeatures,
      contains(const FontFeature.tabularFigures()),
    );

    await tester.tap(find.text('Add'));
    await tester.pump();
    await tester.pump(AppMotion.expandDuration);
    expect(find.text('Rp 650.000'), findsOneWidget);
  });

  testWidgets('Reduced motion sets all motion durations to Duration.zero',
      (WidgetTester tester) async {
    late MotionSpec capturedMotion;
    int step = 3;

    await tester.pumpWidget(
      StatefulBuilder(
        builder: (BuildContext context, StateSetter setState) {
          return wrap(
            disableAnimations: true,
            Builder(
              builder: (BuildContext innerCtx) {
                capturedMotion = AppMotion.of(innerCtx);
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 300,
                      child: ProgressRail(currentStep: step),
                    ),
                    TextButton(
                      onPressed: () => setState(() => step = 4),
                      child: const Text('Advance'),
                    ),
                  ],
                );
              },
            ),
          );
        },
      ),
    );

    expect(capturedMotion.reducedMotion, isTrue);
    expect(capturedMotion.press, Duration.zero);
    expect(capturedMotion.stateChange, Duration.zero);
    expect(capturedMotion.expand, Duration.zero);
    expect(capturedMotion.sheetEnter, Duration.zero);
    expect(capturedMotion.sheetExit, Duration.zero);

    await tester.tap(find.text('Advance'));
    await tester.pump();
    expect(
      find.byKey(const ValueKey<String>('progress_segment_4_fill')),
      findsNothing,
    );
  });
}
