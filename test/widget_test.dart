import 'package:calculator_flutter/basic_pad.dart';
import 'package:calculator_flutter/converter_screen.dart';
import 'package:calculator_flutter/evaluator.dart';
import 'package:calculator_flutter/history_drawer.dart';
import 'package:calculator_flutter/jelly_button.dart';
import 'package:calculator_flutter/main.dart';
import 'package:calculator_flutter/mode_menu.dart';
import 'package:calculator_flutter/scientific_pad.dart';
import 'package:calculator_flutter/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
      expect(find.text('About Us'), findsOneWidget);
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

      // Verify About Us invokes the native link channel with the VKR website URL
      const linksChannel = MethodChannel('com.vkr.calculator/links');
      final openedUrls = <String?>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        linksChannel,
        (call) async {
          if (call.method == 'openUrl') {
            final args = call.arguments as Map<dynamic, dynamic>?;
            openedUrls.add(args?['url'] as String?);
            return true;
          }
          return false;
        },
      );
      addTearDown(() {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          linksChannel,
          null,
        );
      });

      await tester.tap(find.byType(ModeCalcIcon));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('About Us'));
      await tester.pumpAndSettle();
      expect(openedUrls, ['https://vkr-softworks.web.app']);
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

        // Rotate back to landscape and verify Scientific, Convert, Settings, About Us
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
        expect(find.text('About Us'), findsOneWidget);
        await tester.tap(find.text('About Us'));
        await tester.pumpAndSettle();

        expect(errors, isEmpty);
      } finally {
        FlutterError.onError = prevOnError;
      }
    });
  });

  group('Comprehensive Math & Converter Verification', () {
    test('Evaluator covers precedence, roots, trig, hyperbolic, logs, factorials, and EE', () {
      // Precedence & implicit multiplication
      expect(Evaluator.evaluate('10−3×2'), '4');
      expect(Evaluator.evaluate('6÷2(1+2)'), '9');
      expect(Evaluator.evaluate('−3^2'), '-9');
      expect(Evaluator.evaluate('(−3)^2'), '9');
      expect(Evaluator.evaluate('2^3^2'), '512');
      expect(Evaluator.evaluate('2^(3+1)'), '16');
      expect(Evaluator.evaluate('2π'), Evaluator.formatNumber(2 * 3.141592653589793));

      // Trig in Degrees & Radians + domain limits
      expect(Evaluator.evaluate('sin(90)', isDeg: true), '1');
      expect(Evaluator.evaluate('cos(90)', isDeg: true), '0');
      expect(Evaluator.evaluate('tan(45)', isDeg: true), '1');
      expect(Evaluator.evaluate('tan(90)', isDeg: true), 'Error');
      expect(Evaluator.evaluate('asin(0.5)', isDeg: true), '30');
      expect(Evaluator.evaluate('acos(0.5)', isDeg: true), '60');
      expect(Evaluator.evaluate('atan(1)', isDeg: true), '45');
      expect(Evaluator.evaluate('asin(2)', isDeg: true), 'Error');
      expect(Evaluator.evaluate('sin(π÷2)', isDeg: false), '1');
      expect(Evaluator.evaluate('cos(π)', isDeg: false), '-1');

      // Hyperbolic + large/negative stability
      expect(Evaluator.evaluate('sinh(0)'), '0');
      expect(Evaluator.evaluate('cosh(0)'), '1');
      expect(Evaluator.evaluate('tanh(0)'), '0');
      expect(Evaluator.evaluate('tanh(1000)'), '1');
      expect(Evaluator.evaluate('tanh(−1000)'), '-1');
      expect(Evaluator.evaluate('asinh(0)'), '0');
      expect(Evaluator.evaluate('asinh(−1000000000)') != 'Error', isTrue);
      expect(Evaluator.evaluate('acosh(1)'), '0');
      expect(Evaluator.evaluate('acosh(0.5)'), 'Error');
      expect(Evaluator.evaluate('atanh(0)'), '0');
      expect(Evaluator.evaluate('atanh(1)'), 'Error');

      // Logs, powers, roots, factorials, EE
      expect(Evaluator.evaluate('ln(e)'), '1');
      expect(Evaluator.evaluate('log(1000)'), '3');
      expect(Evaluator.evaluate('log2(1024)'), '10');
      expect(Evaluator.evaluate('27log_3'), '3');
      expect(Evaluator.evaluate('81ʸ√4'), '3');
      expect(Evaluator.evaluate('(−8)ʸ√3'), '-2');
      expect(Evaluator.evaluate('³√(−27)'), '-3');
      expect(Evaluator.evaluate('√(−4)'), 'Error');
      expect(Evaluator.evaluate('0!'), '1');
      expect(Evaluator.evaluate('6!'), '720');
      expect(Evaluator.evaluate('(−1)!'), 'Error');
      expect(Evaluator.evaluate('2E−3'), '0.002');
      expect(Evaluator.evaluate('2E−8'), '2E-8');
      expect(Evaluator.evaluate('2×10^(3)'), '2000');

      // Thousands formatting preserves negative Unicode minus exponents
      expect(Evaluator.formatDisplay('1000E−1000'), '1,000E−1000');
    });

    testWidgets('Scientific UI keypad 10^x, 1/x, Rad toggle, 2nd, and Memory work properly',
        (tester) async {
      tester.view.physicalSize = const Size(480, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      Finder btn(String label) => find.byWidgetPredicate(
            (w) => w is CalcButton && w.label == label,
          );
      Finder sciDisplay(String val) => find.byWidgetPredicate(
            (w) => w is Text && w.data == val && w.style?.fontSize == 56,
          );

      await tester.pumpWidget(const CalculatorApp());
      await tester.pumpAndSettle();

      // Switch to Scientific mode
      await tester.tap(find.byType(ModeCalcIcon));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Scientific'));
      await tester.pumpAndSettle();

      // 2 then 10^x then 3 -> 2×10^(3) = 2000 (no digit fusion '210^')
      await tester.tap(btn('2'));
      await tester.tap(
        find.descendant(
          of: find.byType(ScientificPad),
          matching: find.byWidgetPredicate(
            (w) => w is RichText && w.text.toPlainText() == '10\uFFFC',
          ),
        ),
      );
      await tester.tap(btn('3'));
      await tester.tap(btn('='));
      await tester.pumpAndSettle();
      expect(sciDisplay('2,000'), findsOneWidget);

      // 2 + 4 then 1/x -> 2+1÷(4) = 2.25
      await tester.tap(btn('C'));
      await tester.pumpAndSettle();
      await tester.tap(btn('2'));
      await tester.tap(btn('+'));
      await tester.tap(btn('4'));
      await tester.tap(find.ancestor(
        of: find.text('/'),
        matching: find.byType(CalcButton),
      ));
      await tester.tap(btn('='));
      await tester.pumpAndSettle();
      expect(sciDisplay('2.25'), findsOneWidget);

      // Memory m+, mr, mc: store 5 -> m+ -> clear -> 2 then mr -> 2×5 = 10 -> mc
      await tester.tap(btn('C'));
      await tester.pumpAndSettle();
      await tester.tap(btn('5'));
      await tester.pump();
      await tester.tap(find.text('m+'));
      await tester.pump();
      await tester.tap(btn('C'));
      await tester.pumpAndSettle();
      await tester.tap(btn('2'));
      await tester.tap(find.text('mr'));
      await tester.tap(btn('='));
      await tester.pumpAndSettle();
      expect(sciDisplay('10'), findsOneWidget);
      await tester.tap(find.text('mc'));
      await tester.pump();

      // Deg/Rad toggle + sin(π ÷ 2) = 1 in Rad
      await tester.tap(btn('C'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rad'));
      await tester.pumpAndSettle();
      expect(find.text('Deg'), findsOneWidget);
      await tester.tap(find.text('sin'));
      await tester.tap(find.text('π'));
      await tester.tap(btn('÷'));
      await tester.tap(btn('2'));
      await tester.tap(btn('='));
      await tester.pumpAndSettle();
      expect(sciDisplay('1'), findsOneWidget);

      // 2nd key toggles 2^x (2^(4) = 16)
      await tester.tap(btn('C'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2nd'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(ScientificPad),
          matching: find.byWidgetPredicate(
            (w) =>
                w is RichText &&
                w.text.toPlainText() == '2\uFFFC',
          ),
        ),
      );
      await tester.tap(btn('4'));
      await tester.tap(btn('='));
      await tester.pumpAndSettle();
      expect(sciDisplay('16'), findsOneWidget);
    });

    testWidgets('Converter calculates Temperature on switch/clear, Swap, and exact unit rates',
        (tester) async {
      tester.view.physicalSize = const Size(480, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      Finder convBtn(String label) => find.descendant(
            of: find.byType(ConverterScreen),
            matching: find.byWidgetPredicate(
              (w) => w is CalcButton && w.label == label,
            ),
          );
      Finder convValue(String val) => find.descendant(
            of: find.byType(ConverterScreen),
            matching: find.byWidgetPredicate(
              (w) => w is Text && w.data == val && w.style?.fontSize == 28,
            ),
          );

      await tester.pumpWidget(const CalculatorApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byType(ModeCalcIcon));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Convert'));
      await tester.pumpAndSettle();

      // Switch to Temperature: 0°C must immediately show 32°F
      await tester.tap(find.text('Temperature'));
      await tester.pumpAndSettle();
      expect(convValue('32'), findsOneWidget);

      // Type 100°C -> 212°F
      await tester.tap(convBtn('1'));
      await tester.tap(convBtn('0'));
      await tester.tap(convBtn('0'));
      await tester.pumpAndSettle();
      expect(convValue('212'), findsOneWidget);

      // Clear resets 0°C -> 32°F (not 0°F)
      await tester.tap(convBtn('AC'));
      await tester.pumpAndSettle();
      expect(convValue('32'), findsOneWidget);

      // Swap Fahrenheit <-> Celsius: type 32 -> 0
      await tester.tap(find.byType(ConvertArrowsIcon));
      await tester.pumpAndSettle();
      await tester.tap(convBtn('3'));
      await tester.tap(convBtn('2'));
      await tester.pumpAndSettle();
      expect(convValue('32'), findsOneWidget);
      expect(convValue('0'), findsOneWidget);

      // Exact Length check: Yards -> Feet (1 -> 3)
      await tester.tap(find.text('Length'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Meters'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yards').last);
      await tester.pumpAndSettle();
      await tester.tap(convBtn('1'));
      await tester.pumpAndSettle();
      expect(convValue('3'), findsOneWidget);

      // Weight check: Pounds -> Ounces (1 -> 16)
      await tester.tap(find.text('Weight'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pounds'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ounces').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kilograms'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pounds').last);
      await tester.pumpAndSettle();
      await tester.tap(convBtn('1'));
      await tester.pumpAndSettle();
      expect(convValue('16'), findsOneWidget);

      // Data tiny conversion check: 1 Byte -> Gigabytes != '0'
      await tester.dragUntilVisible(
        find.text('Data'),
        find.byType(ListView).first,
        const Offset(-120, 0),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Data'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Megabytes'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bytes').last);
      await tester.pumpAndSettle();
      await tester.tap(convBtn('1'));
      await tester.pumpAndSettle();
      expect(convValue('0'), findsNothing);
    });

    testWidgets('History, Settings, and Memory persist across simulated app restart',
        (tester) async {
      tester.view.physicalSize = const Size(480, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      const storageChannel = MethodChannel('com.vkr.calculator/storage');
      String? savedJson;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        storageChannel,
        (call) async {
          if (call.method == 'load') {
            return savedJson;
          }
          if (call.method == 'save') {
            final args = call.arguments as Map<dynamic, dynamic>?;
            savedJson = args?['state'] as String?;
            return null;
          }
          return null;
        },
      );
      addTearDown(() {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          storageChannel,
          null,
        );
      });

      Finder btn(String label) => find.byWidgetPredicate(
            (w) => w is CalcButton && w.label == label,
          );

      // First session: compute 12×12=144, save 5 to Memory, enable White Mode
      await tester.pumpWidget(const CalculatorApp());
      await tester.pumpAndSettle();

      await tester.tap(btn('1'));
      await tester.tap(btn('2'));
      await tester.tap(btn('×'));
      await tester.tap(btn('1'));
      await tester.tap(btn('2'));
      await tester.tap(btn('='));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(ModeCalcIcon));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(LiquidGlassToggle).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(ModeCalcIcon));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Scientific'));
      await tester.pumpAndSettle();
      await tester.tap(btn('5'));
      await tester.pump();
      await tester.tap(find.text('m+'));
      await tester.pumpAndSettle();
      expect(savedJson, isNotNull);

      // Simulate closing & reopening the app (fresh widget state)
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await tester.pumpWidget(const CalculatorApp());
      await tester.pumpAndSettle();

      // White Mode persisted
      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.backgroundColor, CalcThemeColors.light.background);

      // History persisted
      await tester.tap(find.byType(HistoryClockIcon));
      await tester.pumpAndSettle();
      expect(find.text('12×12'), findsOneWidget);
      expect(find.text('144'), findsOneWidget);

      // Clear History and verify empty state persists on next launch
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clear'));
      await tester.pumpAndSettle();
      expect(find.text('No History'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      // Memory persisted (switch to Scientific -> tap mr -> displays 5)
      await tester.tap(find.byType(ModeCalcIcon));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Scientific'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('mr'));
      await tester.pumpAndSettle();
      expect(
        find.byWidgetPredicate(
          (w) => w is Text && w.data == '5' && w.style?.fontSize == 56,
        ),
        findsOneWidget,
      );

      // Third launch confirms cleared History stayed empty
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await tester.pumpWidget(const CalculatorApp());
      await tester.pumpAndSettle();
      await tester.tap(find.byType(HistoryClockIcon));
      await tester.pumpAndSettle();
      expect(find.text('No History'), findsOneWidget);
    });
  });
}
