import 'package:am_lich/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const channel = MethodChannel('am_lich/widget');
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (_) async => <String, bool>{});
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  Widget app({DateTime? date}) => CalendarApp(
    lunarPrimary: true,
    saveMode: (_) async {},
    clock: () => date ?? DateTime.utc(2024, 2, 10, 5),
  );

  testWidgets('background reminder opens settings only after confirmation', (
    tester,
  ) async {
    final calls = <String>[];
    var batteryOptimized = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call.method);
          if (call.method == 'openBatteryOptimizationSettings') {
            batteryOptimized = false;
          }
          return call.method == 'getWidgetPowerStatus'
              ? {
                  'batteryOptimized': batteryOptimized,
                  'backgroundRestricted': true,
                }
              : true;
        });
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(find.text('Tối ưu pin cho Âm Lịch'), findsOneWidget);
    expect(calls, isNot(contains('openBatteryOptimizationSettings')));

    await tester.tap(find.text('Mở tối ưu pin'));
    await tester.pumpAndSettle();
    expect(
      calls
          .where((method) => method == 'openBatteryOptimizationSettings')
          .length,
      1,
    );

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('Tối ưu pin cho Âm Lịch'), findsNothing);
    expect(find.text('Cho phép Âm Lịch chạy nền'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('background reminder can open app settings directly', (
    tester,
  ) async {
    final calls = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call.method);
          return call.method == 'getWidgetPowerStatus'
              ? {'batteryOptimized': false, 'backgroundRestricted': true}
              : true;
        });
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(find.text('Mở tối ưu pin'), findsNothing);
    await tester.tap(find.text('Mở cài đặt chạy nền'));
    await tester.pumpAndSettle();
    expect(calls, ['getWidgetPowerStatus', 'openAppBackgroundSettings']);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('background reminder can be deferred', (tester) async {
    final calls = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call.method);
          return call.method == 'getWidgetPowerStatus'
              ? {'batteryOptimized': true, 'backgroundRestricted': false}
              : true;
        });
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Để sau'));
    await tester.pumpAndSettle();
    expect(find.text('Tối ưu pin cho Âm Lịch'), findsNothing);
    expect(calls, isNot(contains('openBatteryOptimizationSettings')));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('settings opens Android actions without confirmation dialogs', (
    tester,
  ) async {
    final calls = <String>[];
    var backgroundRestricted = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call.method);
          if (call.method == 'openAppBackgroundSettings') {
            backgroundRestricted = true;
          }
          return call.method == 'getWidgetPowerStatus'
              ? {'backgroundRestricted': backgroundRestricted}
              : true;
        });
    await tester.pumpWidget(app());
    final battery = find.text('Tối ưu pin');
    final background = find.text('Chạy nền');
    final widget = find.text('Thêm tiện ích màn hình chính');
    expect(battery, findsNothing);
    expect(background, findsNothing);
    expect(widget, findsNothing);

    await tester.tap(find.text('Lịch tháng'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Sau'));
    await tester.pumpAndSettle();
    final monthTitle = find.text('Tháng 2 · 2024');
    expect(monthTitle, findsOneWidget);

    await tester.tap(find.byTooltip('Cài đặt'));
    await tester.pumpAndSettle();
    expect(find.text('Cài đặt'), findsOneWidget);
    await tester.tap(widget);
    await tester.pumpAndSettle();
    expect(calls, contains('requestPin'));

    await tester.tap(battery);
    await tester.pumpAndSettle();
    expect(calls.last, 'openBatteryOptimizationSettings');
    expect(find.byType(AlertDialog), findsNothing);

    await tester.tap(background);
    await tester.pumpAndSettle();
    expect(calls.last, 'openAppBackgroundSettings');
    expect(find.byType(AlertDialog), findsNothing);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(monthTitle, findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('home shows lunar day and month toggles keep selected date', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    expect(find.text('01'), findsOneWidget);
    expect(find.text('THÁNG 1 · 2024'), findsOneWidget);
    expect(find.text('10/02/2024'), findsOneWidget);
    expect(find.text('Mùng 1 Tết Nguyên đán'), findsOneWidget);

    await tester.tap(find.text('Lịch tháng'));
    await tester.pumpAndSettle();
    expect(find.text('Tháng 1 · 2024'), findsOneWidget);
    expect(find.byIcon(Icons.flag_rounded), findsAtLeastNWidgets(2));

    await tester.tap(find.text('Dương lịch'));
    await tester.pumpAndSettle();
    expect(find.text('Tháng 2 · 2024'), findsOneWidget);
    expect(find.byIcon(Icons.flag_rounded), findsAtLeastNWidgets(2));

    await tester.tap(find.byTooltip('Sau'));
    await tester.pumpAndSettle();
    expect(find.text('Tháng 3 · 2024'), findsOneWidget);

    await tester.tap(find.text('Hôm nay'));
    await tester.pumpAndSettle();
    expect(find.text('Tháng 2 · 2024'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('calendar supports small, large text and tablet viewports', (
    tester,
  ) async {
    for (final size in [const Size(320, 568), const Size(834, 1194)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
          child: app(),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Lịch tháng'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('Cài đặt'));
      await tester.pumpAndSettle();
      expect(find.text('Thêm tiện ích màn hình chính'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    }
  });
}
