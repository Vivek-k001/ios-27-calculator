import 'package:calculator_flutter/basic_pad.dart';
import 'package:calculator_flutter/evaluator.dart';
import 'package:calculator_flutter/history_drawer.dart';
import 'package:calculator_flutter/jelly_button.dart';
import 'package:calculator_flutter/main.dart';
import 'package:calculator_flutter/mode_menu.dart';
import 'package:calculator_flutter/scientific_pad.dart';
import 'package:calculator_flutter/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Evaluator', () {
    test('evaluates basic arithmetic and percentages', () {
      expect(Evaluator.evaluate('12×12'), '144');
      expect(Evaluator.evaluate('964−140'), '824');
      expect(Evaluator.evaluate('2026−2015'), '11');
      expect(Evaluator.evaluate('50%'), '0.5');
      expect(Evaluator.evaluate('10÷0'), 'Error');
    });

    test('evaluates scientific expressions', () {
      expect(Evaluator.evaluate('sin(30)', isDeg: true), '0.5');
      expect(Evaluator.evaluate('cos(0)', isDeg: true), '1');
      expect(Evaluator.evaluate('log(100)'), '2');
      expect(Evaluator.evaluate('log2(8)'), '3');
      expect(Evaluator.evaluate('5!'), '120');
      expect(Evaluator.evaluate('2E3'), '2000');
      expect(Evaluator.evaluate('8ʸ√3'), '2');
      expect(Evaluator.evaluate('√(81)'), '9');
      expect(Evaluator.evaluate('³√(27)'), '3');
    });

    test('formats thousands separators without breaking exponents', () {
      expect(Evaluator.formatDisplay('2026−2015'), '2,026−2,015');
      expect(Evaluator.formatDisplay('1000E5'), '1,000E5');
      expect(Evaluator.formatDisplay('1000E-5'), '1,000E-5');
    });
  });

  group('Calculator UI', () {
    testWidgets('Basic mode matches circle layout, colors, and computes 12×12',
        (tester) async {
      tester.view.physicalSize = const Size(480, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const CalculatorApp());
      await tester.pumpAndSettle();

      // Basic pad buttons exist and are circular
      expect(find.byType(BasicPad), findsOneWidget);
      expect(find.text('AC'), findsOneWidget);
      expect(find.text('%'), findsOneWidget);
      expect(find.text('÷'), findsOneWidget);
      expect(find.text('+/-'), findsOneWidget);

      final acSize = tester.getSize(
        find.ancestor(
          of: find.text('AC'),
          matching: find.byType(CalcButton),
        ),
      );
      expect((acSize.width - acSize.height).abs(), lessThan(0.5));

      final acWidget = tester.widget<CalcButton>(
        find.ancestor(of: find.text('AC'), matching: find.byType(CalcButton)),
      );
      final divWidget = tester.widget<CalcButton>(
        find.ancestor(of: find.text('÷'), matching: find.byType(CalcButton)),
      );
      expect(acWidget.bgColor, AppColors.darkBtn);
      expect(divWidget.bgColor, AppColors.orange);

      // Compute 12 × 12 = 144
      await tester.tap(find.text('1'));
      await tester.tap(find.text('2'));
      await tester.tap(find.text('×'));
      await tester.tap(find.text('1'));
      await tester.tap(find.text('2'));
      await tester.tap(find.text('='));
      await tester.pumpAndSettle();

      expect(find.text('144'), findsOneWidget);

      // Tapping 11 then +/- wraps as (−11) and tapping +/- again unwraps to 11
      await tester.tap(find.text('C'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('1'));
      await tester.tap(find.text('1'));
      await tester.tap(find.text('+/-'));
      await tester.pumpAndSettle();
      expect(find.text('(−11)'), findsOneWidget);

      await tester.tap(find.text('+/-'));
      await tester.pumpAndSettle();
      expect(find.text('11'), findsOneWidget);
    });

    testWidgets('Mode menu matches 4 items and opens Scientific pill+circle pad',
        (tester) async {
      tester.view.physicalSize = const Size(480, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const CalculatorApp());
      await tester.pumpAndSettle();

      // Open Mode Menu via top-right icon
      await tester.tap(find.byType(ModeCalcIcon));
      await tester.pumpAndSettle();

      expect(find.text('Basic'), findsOneWidget);
      expect(find.text('Scientific'), findsOneWidget);
      expect(find.text('Convert'), findsOneWidget);
      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('f(x)'), findsOneWidget);

      // Switch to Scientific
      await tester.tap(find.text('Scientific'));
      await tester.pumpAndSettle();

      expect(find.byType(ScientificPad), findsOneWidget);
      expect(find.text('mc'), findsOneWidget);
      expect(find.text('2nd'), findsOneWidget);
      expect(find.text('EE'), findsOneWidget);
      expect(find.text('Rand'), findsOneWidget);
      expect(find.text('Rad'), findsOneWidget);

      // Upper scientific buttons are circular; lower basic buttons are pills (width > height)
      final mcSize = tester.getSize(
        find.ancestor(of: find.text('mc'), matching: find.byType(CalcButton)),
      );
      final sevenSize = tester.getSize(
        find.ancestor(of: find.text('7'), matching: find.byType(CalcButton)),
      );
      expect((mcSize.width - mcSize.height).abs(), lessThan(0.5));
      expect(sevenSize.width, greaterThan(sevenSize.height));

      // Top-right calculator icon turns orange in Scientific mode
      final modeIcon = tester.widget<ModeCalcIcon>(find.byType(ModeCalcIcon));
      expect(modeIcon.color, AppColors.orange);

      // Toggle 2nd swaps trig labels
      await tester.tap(find.text('2nd'));
      await tester.pumpAndSettle();
      expect(find.text('−1'), findsNWidgets(6));
    });

    testWidgets('History sheet opens with Edit pill, close X, and left-aligned items',
        (tester) async {
      tester.view.physicalSize = const Size(480, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const CalculatorApp());
      await tester.pumpAndSettle();

      // Record one calculation: 12 × 12 = 144
      await tester.tap(find.text('1'));
      await tester.tap(find.text('2'));
      await tester.tap(find.text('×'));
      await tester.tap(find.text('1'));
      await tester.tap(find.text('2'));
      await tester.tap(find.text('='));
      await tester.pumpAndSettle();

      // Open History sheet via top-left clock icon
      await tester.tap(find.byType(HistoryClockIcon));
      await tester.pumpAndSettle();

      expect(find.byType(HistorySheet), findsOneWidget);
      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('12×12'), findsNWidgets(2)); // Display + History row
      expect(find.text('144'), findsNWidgets(2));

      // Tap Edit -> Clear
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(find.text('Done'), findsOneWidget);
      expect(find.text('Clear'), findsOneWidget);

      await tester.tap(find.text('Clear'));
      await tester.pumpAndSettle();
      expect(find.text('No History'), findsOneWidget);

      // Close sheet via X
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();
      expect(find.text('No History'), findsNothing);
    });

    testWidgets('Convert and Settings work cleanly from Mode menu',
        (tester) async {
      tester.view.physicalSize = const Size(480, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const CalculatorApp());
      await tester.pumpAndSettle();

      // Open Mode Menu -> Convert
      await tester.tap(find.byType(ModeCalcIcon));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Convert'));
      await tester.pumpAndSettle();

      expect(find.text('Length'), findsOneWidget);
      expect(find.text('Weight'), findsOneWidget);
      expect(find.text('Temperature'), findsOneWidget);
      await tester.drag(find.byType(ListView).first, const Offset(-180, 0));
      await tester.pumpAndSettle();
      expect(find.text('Volume'), findsOneWidget);

      // Open Mode Menu -> Settings
      await tester.tap(find.byType(ModeCalcIcon));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();

      expect(find.text('White Mode'), findsOneWidget);
      expect(find.text('Display 2'), findsOneWidget);
      expect(find.text('Thousands Separator'), findsOneWidget);
      expect(find.text('Angle Unit'), findsOneWidget);
      expect(find.text('Maths Notes'), findsOneWidget);
      expect(find.byType(LiquidGlassToggle), findsNWidgets(3));

      // Toggle White Mode via LiquidGlassToggle and verify light palette updates
      final whiteToggle = find.byType(LiquidGlassToggle).first;
      await tester.tap(whiteToggle);
      await tester.pumpAndSettle();
      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.backgroundColor, CalcThemeColors.light.background);

      // Vertical escape drag cancels toggle safely (White Mode stays ON)
      final toggleCenter = tester.getCenter(whiteToggle);
      final escapeGesture = await tester.startGesture(toggleCenter);
      await tester.pump(const Duration(milliseconds: 30));
      await escapeGesture.moveBy(const Offset(0, 75));
      await tester.pump(const Duration(milliseconds: 30));
      await escapeGesture.up();
      await tester.pumpAndSettle();
      final scaffoldAfterEscape = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffoldAfterEscape.backgroundColor, CalcThemeColors.light.background);

      // Horizontal scrub back to OFF switches back to Dark Mode
      final scrubBack = await tester.startGesture(toggleCenter);
      await tester.pump(const Duration(milliseconds: 30));
      await scrubBack.moveBy(const Offset(-28, 0));
      await tester.pump(const Duration(milliseconds: 30));
      await scrubBack.up();
      await tester.pumpAndSettle();
      final scaffoldDark = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffoldDark.backgroundColor, CalcThemeColors.dark.background);

      // Toggle Display 2 ON and verify rounded display box renders cleanly without 'Basic' label
      await tester.tap(find.byType(LiquidGlassToggle).at(1));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      // Switch to Basic mode and confirm no 'Basic' badge text inside Display 2
      await tester.tap(find.byType(ModeCalcIcon));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(ModeMenu),
          matching: find.text('Basic'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Basic'), findsNothing);

      // Switch to Scientific mode and confirm zero overflow without mode badge
      await tester.tap(find.byType(ModeCalcIcon));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(ModeMenu),
          matching: find.text('Scientific'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Scientific'), findsNothing);
    });

    testWidgets('Liquid Glass pull stretches and drag-off cancels tap safely',
        (tester) async {
      tester.view.physicalSize = const Size(480, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const CalculatorApp());
      await tester.pumpAndSettle();

      // Off-center touch + tiny 3px jitter stays centered (deadzone prevents accidental stretch)
      final sevenButton = find.ancestor(
        of: find.text('7'),
        matching: find.byType(CalcButton),
      );
      final sevenLabel = find.descendant(
        of: sevenButton,
        matching: find.text('7'),
      );
      final restRect = tester.getRect(sevenButton);
      final offCenterStart = restRect.center + const Offset(16, 10);
      final g0 = await tester.startGesture(offCenterStart);
      await tester.pump(const Duration(milliseconds: 40));
      await g0.moveBy(const Offset(3, 2));
      await tester.pump(const Duration(milliseconds: 40));
      // Visual label must remain unshifted while within 8dp deadzone
      expect(
        (tester.getCenter(sevenLabel) - restRect.center).distance,
        lessThan(0.5),
      );
      await g0.up();
      await tester.pumpAndSettle();
      expect(find.text('7'), findsNWidgets(2)); // Button + display

      // Intentional drag past deadzone stretches within cancel bounds, registers on up, and snaps back
      final g1 = await tester.startGesture(restRect.center);
      await tester.pump(const Duration(milliseconds: 40));
      await g1.moveBy(const Offset(24, -12));
      await tester.pump(const Duration(milliseconds: 40));
      expect(
        (tester.getCenter(sevenLabel) - restRect.center).distance,
        greaterThan(1.0),
      );
      await g1.up();
      await tester.pumpAndSettle();
      expect(find.text('77'), findsOneWidget);
      expect(
        (tester.getCenter(sevenLabel) - restRect.center).distance,
        lessThan(0.5),
      );

      // Drag outside cancel bounds cancels tap cleanly
      final eightCenter = tester.getCenter(find.text('8'));
      final g2 = await tester.startGesture(eightCenter);
      await tester.pump(const Duration(milliseconds: 40));
      await g2.moveBy(const Offset(90, -90));
      await tester.pump(const Duration(milliseconds: 40));
      await g2.up();
      await tester.pumpAndSettle();
      expect(find.text('778'), findsNothing);
      expect(find.text('77'), findsOneWidget);
    });

    testWidgets('Rotation and landscape layouts work with zero overflows or stuck pointers',
        (tester) async {
      tester.view.devicePixelRatio = 2.5;
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.padding = const FakeViewPadding(top: 85, bottom: 60);
      addTearDown(tester.view.reset);

      final errors = <String>[];
      final prevOnError = FlutterError.onError;
      FlutterError.onError = (details) {
        errors.add(details.exceptionAsString());
        prevOnError?.call(details);
      };

      try {
        await tester.pumpWidget(const CalculatorApp());
        await tester.pumpAndSettle();

        // Intermediate & tight sizes during screen rotation must not overflow
        for (final phys in [
          const Size(1400, 1800),
          const Size(2000, 1200),
          const Size(2400, 1080),
          const Size(1400, 650),
        ]) {
          tester.view.physicalSize = phys;
          tester.view.padding = const FakeViewPadding(
            top: 70,
            left: 85,
            right: 60,
            bottom: 60,
          );
          await tester.pump();
        }

        // Native landscape viewport (Moto G64 logical 960x432) accepts button taps
        tester.view.physicalSize = const Size(2400, 1080);
        tester.view.padding = const FakeViewPadding(
          top: 70,
          left: 85,
          right: 60,
          bottom: 40,
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('7'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('8'));
        await tester.pumpAndSettle();
        expect(find.text('78'), findsOneWidget);

        // Touch held across portrait rotation must not call setState after dispose
        final hold = await tester.startGesture(tester.getCenter(find.text('9')));
        await tester.pump(const Duration(milliseconds: 40));
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.padding = const FakeViewPadding(top: 85, bottom: 60);
        await tester.pump();
        await hold.up();
        await tester.pumpAndSettle();

        // Rotate back to landscape and verify Scientific, Convert, Settings, Maths Notes
        tester.view.physicalSize = const Size(2400, 1080);
        tester.view.padding = const FakeViewPadding(
          top: 70,
          left: 85,
          right: 60,
          bottom: 40,
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byType(ModeCalcIcon));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Scientific'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('5'));
        await tester.pumpAndSettle();

        await tester.tap(find.byType(ModeCalcIcon));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Convert'));
        await tester.pumpAndSettle();

        await tester.tap(find.byType(ModeCalcIcon));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Settings'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Maths Notes'));
        await tester.pumpAndSettle();

        expect(errors, isEmpty);
      } finally {
        FlutterError.onError = prevOnError;
      }
    });
  });
}
