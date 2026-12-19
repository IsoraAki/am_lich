import 'dart:ui' show SemanticsAction;

import 'package:am_lich/main.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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
                  'hasWidget': true,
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
              ? {
                  'hasWidget': true,
                  'batteryOptimized': false,
                  'backgroundRestricted': true,
                }
              : true;
        });
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(find.text('Mở tối ưu pin'), findsNothing);
    await tester.tap(find.text('Mở cài đặt chạy nền'));
    await tester.pumpAndSettle();
    expect(calls, [
      'getWidgetPowerStatus',
      'getWidgetPowerStatus',
      'openAppBackgroundSettings',
    ]);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('background reminder can be deferred', (tester) async {
    final calls = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call.method);
          return call.method == 'getWidgetPowerStatus'
              ? {
                  'hasWidget': true,
                  'batteryOptimized': true,
                  'backgroundRestricted': false,
                }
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

  testWidgets(
    'unknown or exempt battery status does not open settings automatically',
    (tester) async {
      final calls = <String>[];
      bool? batteryOptimized;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call.method);
            return call.method == 'getWidgetPowerStatus'
                ? {'hasWidget': true, 'batteryOptimized': batteryOptimized}
                : true;
          });
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);

      await tester.tap(find.byTooltip('Cài đặt'));
      await tester.pumpAndSettle();
      batteryOptimized = false;
      await tester.tap(find.text('Tối ưu pin'));
      await tester.pumpAndSettle();
      expect(
        find.text('Android đã miễn tối ưu pin cho Âm Lịch.'),
        findsOneWidget,
      );
      expect(calls, isNot(contains('openBatteryOptimizationSettings')));
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('background status dialog stays open until dismissed', (
    tester,
  ) async {
    final calls = <String>[];
    var backgroundRestricted = false;
    var manufacturer = 'asus';
    Object? backgroundArguments;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call.method);
          if (call.method == 'openAppBackgroundSettings') {
            backgroundArguments = call.arguments;
            backgroundRestricted = true;
          }
          return call.method == 'getWidgetPowerStatus'
              ? {
                  'backgroundRestricted': backgroundRestricted,
                  'manufacturer': manufacturer,
                }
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
    expect(find.textContaining('Mức sử dụng pin của ứng dụng'), findsOneWidget);
    expect(
      find.textContaining('Cho phép sử dụng ở chế độ nền'),
      findsOneWidget,
    );
    expect(
      find.text('Android không báo hạn chế chạy nền cho Âm Lịch.'),
      findsNothing,
    );
    expect(calls, isNot(contains('openAppBackgroundSettings')));
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    await tester.pump(const Duration(seconds: 10));
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(find.text('Đóng'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(calls, isNot(contains('openAppBackgroundSettings')));

    manufacturer = 'xiaomi';
    await tester.tap(background);
    await tester.pumpAndSettle();
    expect(find.textContaining('Không hạn chế'), findsOneWidget);
    await tester.tap(find.text('Mở cài đặt chạy nền'));
    await tester.pumpAndSettle();
    expect(calls.last, 'openAppBackgroundSettings');
    expect(backgroundArguments, isNull);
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

  testWidgets('widget instructions stay available when the launcher fails', (
    tester,
  ) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          throw PlatformException(code: 'launcher_unavailable');
        });
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2)),
        child: app(),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Cài đặt'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Thêm tiện ích màn hình chính'));
    await tester.pumpAndSettle();
    expect(find.text('Âm lịch trên màn hình chính'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('Chạm widget để mở ứng dụng'),
      160,
      scrollable: find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(Scrollable),
      ),
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('home shows lunar day and month toggles keep selected date', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    expect(find.text('01'), findsOneWidget);
    expect(find.text('Tháng 1 âm lịch · 2024'), findsOneWidget);
    final daySheet = find
        .ancestor(of: find.text('01'), matching: find.byType(Material))
        .first;
    expect(
      find.descendant(of: daySheet, matching: find.text('10/02/2024')),
      findsNothing,
    );
    expect(find.text('10/02/2024'), findsOneWidget);
    expect(find.text('Mùng 1 Tết Nguyên đán'), findsOneWidget);

    Color dayHeaderColor(String weekday) => tester
        .widget<ColoredBox>(
          find
              .ancestor(
                of: find.text(weekday),
                matching: find.byType(ColoredBox),
              )
              .first,
        )
        .color;

    const restDayColor = Color(0xFFAD5039);
    expect(dayHeaderColor('Thứ Bảy'), restDayColor);
    await tester.tap(find.byTooltip('Sau'));
    await tester.pumpAndSettle();
    expect(dayHeaderColor('Chủ nhật'), restDayColor);
    await tester.tap(find.byTooltip('Sau'));
    await tester.pumpAndSettle();
    expect(dayHeaderColor('Thứ Hai'), restDayColor);
    await tester.tap(find.byTooltip('Sau'));
    await tester.pumpAndSettle();
    expect(dayHeaderColor('Thứ Ba'), const Color(0xFF606B73));
    await tester.tap(find.widgetWithText(TextButton, 'Hôm nay'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Lịch tháng'));
    await tester.pumpAndSettle();
    expect(find.text('Tháng 1 · 2024'), findsOneWidget);
    expect(find.byIcon(Icons.flag_rounded), findsAtLeastNWidgets(2));
    expect(find.text('10/\u200B2'), findsOneWidget);

    final secondDay = find.bySemanticsLabel(
      RegExp(r'^11/02/2024, âm lịch 2/1'),
    );
    final semantics = tester.ensureSemantics();
    await tester.pump();
    final node = tester.getSemantics(secondDay);
    expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
    await tester.tap(secondDay);
    semantics.dispose();
    await tester.pumpAndSettle();
    final selectedSolarDate = find.text('11/02/2024');
    await tester.scrollUntilVisible(
      selectedSolarDate,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('2/1'), findsOneWidget);
    expect(find.text('Mùng 2 Tết Nguyên đán'), findsOneWidget);
    await tester.tap(selectedSolarDate);
    await tester.pumpAndSettle();
    expect(find.text('11/02/2024'), findsOneWidget);
    await tester.tap(find.text('Lịch tháng'));
    await tester.pumpAndSettle();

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
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: app(),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Lịch tháng'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('10/02/2024'),
        240,
        scrollable: find.byType(Scrollable).first,
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('Cài đặt'));
      await tester.pumpAndSettle();
      expect(find.text('Thêm tiện ích màn hình chính'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    }
  });
}
