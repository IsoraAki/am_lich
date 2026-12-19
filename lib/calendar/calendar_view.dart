import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'calendar_cubit.dart';
import 'calendar_day.dart';

const _paper = Color(0xFFF7F8FA);
const _ink = Color(0xFF263039);
const _red = Color(0xFFAD5039);
const _muted = Color(0xFF606B73);
const _gold = Color(0xFF956615);
const _weekday = _ink;
const _widgetChannel = MethodChannel('am_lich/widget');

Future<T?> _invokeWidget<T>(String method, [Object? arguments]) async {
  try {
    return await _widgetChannel.invokeMethod<T>(method, arguments);
  } on MissingPluginException {
    return null;
  } on PlatformException {
    return null;
  }
}

enum _BackgroundSettings { battery, appInfo }

String _backgroundInstructions(Object? manufacturer) => switch (manufacturer) {
  'asus' =>
    'Trong Thông tin ứng dụng, mở Mức sử dụng pin của ứng dụng để kiểm tra '
        'công tắc Cho phép sử dụng ở chế độ nền.',
  'xiaomi' => 'Trong Chi tiết pin của Âm Lịch, kiểm tra mục Không hạn chế.',
  _ => 'Trong Thông tin ứng dụng của Âm Lịch, mở mục Pin để kiểm tra chạy nền.',
};

Future<void> _showBackgroundSettings(
  BuildContext context, {
  required _BackgroundSettings setting,
  required Map<Object?, Object?>? status,
}) async {
  final battery = setting == _BackgroundSettings.battery;
  final currentStatus = battery
      ? switch (status?['batteryOptimized']) {
          true => 'Android đang bật tối ưu pin.',
          false => 'Android đã tắt tối ưu pin.',
          _ => 'Chưa xác định được trạng thái tối ưu pin của Android.',
        }
      : switch (status?['backgroundRestricted']) {
          true => 'Android đang hạn chế chạy nền.',
          false => 'Android không báo hạn chế chạy nền.',
          _ => 'Chưa xác định được trạng thái chạy nền.',
        };
  final instructions = battery
      ? 'Trong Chi tiết pin, chọn Không hạn chế. Nếu thấy danh sách ứng dụng, '
            'chọn Âm Lịch rồi chọn Không tối ưu hóa. Cài đặt này giúp widget '
            'cập nhật ngày khi đóng ứng dụng.'
      : _backgroundInstructions(status?['manufacturer']);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      title: Text(
        battery ? 'Tối ưu pin cho Âm Lịch' : 'Cho phép Âm Lịch chạy nền',
      ),
      content: Text('$currentStatus\n\n$instructions'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Để sau'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(battery ? 'Mở tối ưu pin' : 'Mở cài đặt chạy nền'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;
  await _openBackgroundSettings(context, setting);
}

Future<void> _openBackgroundSettings(
  BuildContext context,
  _BackgroundSettings setting,
) async {
  final status = await _invokeWidget<Map<Object?, Object?>>(
    'getWidgetPowerStatus',
  );
  if (!context.mounted) return;
  final battery = setting == _BackgroundSettings.battery;
  if (battery && status?['batteryOptimized'] == false) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Android đã miễn tối ưu pin cho Âm Lịch.')),
    );
    return;
  }
  if (!battery && status?['backgroundRestricted'] == false) {
    final openSettings = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Chạy nền'),
        content: Text(
          'Android không báo hạn chế chạy nền.\n\n'
          '${_backgroundInstructions(status?['manufacturer'])}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Đóng'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Mở cài đặt chạy nền'),
          ),
        ],
      ),
    );
    if (openSettings == true && context.mounted) {
      await _launchBackgroundSettings(context, setting);
    }
    return;
  }
  await _launchBackgroundSettings(context, setting);
}

Future<void> _launchBackgroundSettings(
  BuildContext context,
  _BackgroundSettings setting,
) async {
  final method = setting == _BackgroundSettings.battery
      ? 'openBatteryOptimizationSettings'
      : 'openAppBackgroundSettings';
  final opened = await _invokeWidget<bool>(method);
  if (opened != true && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Hãy mở Cài đặt → Ứng dụng → Âm Lịch → Pin để cho phép chạy nền.',
        ),
      ),
    );
  }
}

Color _monthDayColor(DateTime date) =>
    date.weekday >= DateTime.saturday ? _red : _weekday;

ThemeData calendarTheme() => ThemeData(
  useMaterial3: true,
  fontFamily: 'BeVietnamPro',
  scaffoldBackgroundColor: _paper,
  colorScheme: ColorScheme.fromSeed(seedColor: _red, surface: _paper),
  textTheme: const TextTheme(
    bodyMedium: TextStyle(color: _ink, height: 1.5),
    titleLarge: TextStyle(color: _ink, fontWeight: FontWeight.w600),
  ),
  dividerColor: const Color(0xFFE5E9ED),
  navigationBarTheme: NavigationBarThemeData(
    height: 72,
    backgroundColor: Colors.white,
    surfaceTintColor: Colors.transparent,
    indicatorColor: _red.withValues(alpha: 0.12),
    iconTheme: WidgetStateProperty.resolveWith(
      (states) => IconThemeData(
        color: states.contains(WidgetState.selected) ? _red : _muted,
        size: 23,
      ),
    ),
    labelTextStyle: WidgetStateProperty.resolveWith(
      (states) => TextStyle(
        fontFamily: 'BeVietnamPro',
        fontSize: 11,
        fontWeight: states.contains(WidgetState.selected)
            ? FontWeight.w600
            : FontWeight.normal,
        color: states.contains(WidgetState.selected) ? _red : _muted,
      ),
    ),
  ),
  segmentedButtonTheme: SegmentedButtonThemeData(
    style: ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? _red : Colors.white,
      ),
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) ? Colors.white : _muted,
      ),
      side: const WidgetStatePropertyAll(BorderSide.none),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 28, vertical: 14),
      ),
      textStyle: const WidgetStatePropertyAll(
        TextStyle(
          fontFamily: 'BeVietnamPro',
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
      ),
    ),
  ),
);

class CalendarView extends StatefulWidget {
  const CalendarView({super.key});

  @override
  State<CalendarView> createState() => _CalendarViewState();
}

class _CalendarViewState extends State<CalendarView>
    with WidgetsBindingObserver {
  final _shownReminders = <_BackgroundSettings>{};
  bool _checkingBackgroundSettings = false;

  Future<void> _checkBackgroundSettings() async {
    if (kIsWeb ||
        defaultTargetPlatform != TargetPlatform.android ||
        _checkingBackgroundSettings) {
      return;
    }
    _checkingBackgroundSettings = true;
    try {
      final status = await _invokeWidget<Map<Object?, Object?>>(
        'getWidgetPowerStatus',
      );
      if (!mounted ||
          status?['hasWidget'] != true ||
          ModalRoute.of(context)?.isCurrent != true) {
        return;
      }
      final pending = [
        if (status?['batteryOptimized'] == true) _BackgroundSettings.battery,
        if (status?['backgroundRestricted'] == true)
          _BackgroundSettings.appInfo,
      ];
      for (final reminder in pending) {
        if (_shownReminders.add(reminder)) {
          await _showBackgroundSettings(
            context,
            setting: reminder,
            status: status,
          );
          break;
        }
      }
    } finally {
      _checkingBackgroundSettings = false;
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _checkBackgroundSettings();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<CalendarCubit>().refreshToday();
      _checkBackgroundSettings();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<CalendarCubit, CalendarState>(
    builder: (context, state) {
      final cubit = context.read<CalendarCubit>();
      final reduceMotion = MediaQuery.disableAnimationsOf(context);
      final compactToday =
          MediaQuery.sizeOf(context).width < 480 &&
          MediaQuery.textScalerOf(context).scale(14) >= 23;
      return Scaffold(
        appBar: AppBar(
          backgroundColor: _paper,
          surfaceTintColor: Colors.transparent,
          systemOverlayStyle: SystemUiOverlayStyle.dark.copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: Colors.white,
          ),
          title: const Text(
            'Âm Lịch',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              letterSpacing: -0.8,
              fontSize: 24,
            ),
          ),
          actions: [
            if (compactToday)
              IconButton(
                onPressed: cubit.goToday,
                tooltip: 'Về hôm nay',
                icon: const Icon(Icons.today_outlined),
                style: IconButton.styleFrom(foregroundColor: _red),
              )
            else
              TextButton.icon(
                onPressed: cubit.goToday,
                icon: const Icon(Icons.today_outlined, size: 18),
                label: const Text('Hôm nay'),
                style: TextButton.styleFrom(
                  foregroundColor: _red,
                  backgroundColor: _red.withValues(alpha: 0.08),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
              ),
            const SizedBox(width: 4),
            IconButton(
              tooltip: 'Cài đặt',
              icon: const Icon(Icons.settings_outlined),
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) =>
                      InheritedTheme.captureAll(context, const _SettingsPage()),
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: AnimatedSwitcher(
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 220),
                child: state.page == CalendarPage.day
                    ? _DayPage(key: const ValueKey('day'), state: state)
                    : _MonthPage(key: const ValueKey('month'), state: state),
              ),
            ),
          ),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: state.page.index,
          onDestinationSelected: (index) =>
              cubit.show(CalendarPage.values[index]),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.wb_sunny_outlined),
              selectedIcon: Icon(Icons.wb_sunny),
              label: 'Lịch ngày',
            ),
            NavigationDestination(
              icon: Icon(Icons.calendar_month_outlined),
              selectedIcon: Icon(Icons.calendar_month),
              label: 'Lịch tháng',
            ),
          ],
        ),
      );
    },
  );
}

class _DayPage extends StatelessWidget {
  const _DayPage({super.key, required this.state});
  final CalendarState state;

  @override
  Widget build(BuildContext context) {
    final day = state.selected;
    final cubit = context.read<CalendarCubit>();
    final holidays = day.holidays;
    final dayColor =
        day.solar.weekday >= DateTime.saturday || holidays.isNotEmpty
        ? _red
        : _muted;
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
      children: [
        _DateNavigation(
          title: day.solar == state.today ? 'Hôm nay' : 'Lịch ngày',
          previous: day.solar.isAfter(CalendarCubit.firstDay)
              ? () => cubit.changeDay(-1)
              : null,
          next: day.solar.isBefore(CalendarCubit.lastDay)
              ? () => cubit.changeDay(1)
              : null,
        ),
        const SizedBox(height: 12),
        Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: dayColor.withValues(alpha: 0.24)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ColoredBox(
                color: dayColor,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    day.weekday,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
                child: Column(
                  children: [
                    AnimatedSwitcher(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 180),
                      child: FittedBox(
                        key: ValueKey(day.solar),
                        fit: BoxFit.scaleDown,
                        child: Text(
                          twoDigits(day.day),
                          semanticsLabel: 'Ngày ${day.day} âm lịch',
                          softWrap: false,
                          style: TextStyle(
                            fontSize: 100,
                            height: 1.08,
                            color: dayColor,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -5,
                          ),
                        ),
                      ),
                    ),
                    Text(
                      '${day.lunarMonth} âm lịch · ${day.year}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Năm ${day.yearCanChi}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 13, color: _muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 4,
          children: [
            const Text(
              'Dương lịch',
              style: TextStyle(color: _muted, fontSize: 13),
            ),
            Text(
              day.solarLabel,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        for (final holiday in holidays)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(
              children: [
                const Icon(Icons.flag_rounded, size: 20, color: _red),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    holiday,
                    style: const TextStyle(
                      color: _red,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 16),
        const Divider(),
        const SizedBox(height: 16),
        Wrap(
          spacing: 24,
          runSpacing: 12,
          children: [
            _Detail(label: 'Can Chi ngày', value: day.dayCanChi),
            _Detail(label: 'Can Chi tháng', value: day.monthCanChi),
            _Detail(
              label: 'Tính chất ngày',
              value: day.dayType,
              color: day.isAuspicious ? _gold : _muted,
            ),
          ],
        ),
        const SizedBox(height: 24),
        const Text(
          'Giờ hoàng đạo',
          style: TextStyle(
            color: _ink,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 16,
          runSpacing: 8,
          children: [
            for (final hour in day.auspiciousHours)
              Text(hour, style: const TextStyle(color: _ink, fontSize: 13)),
          ],
        ),
        const SizedBox(height: 28),
        const Divider(),
        const SizedBox(height: 8),
        const Text(
          'Âm lịch Việt Nam · UTC+7\nHoàng đạo, hắc đạo theo lịch pháp truyền thống.',
          textAlign: TextAlign.center,
          style: TextStyle(color: _muted, fontSize: 11),
        ),
      ],
    );
  }
}

class _SettingsPage extends StatelessWidget {
  const _SettingsPage();

  Future<void> _addWidget(BuildContext context) async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      final requested = await _invokeWidget<bool>('requestPin');
      if (requested == true || !context.mounted) return;
    }
    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => const SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(24, 8, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Âm lịch trên màn hình chính',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
              ),
              SizedBox(height: 16),
              Text(
                'Android\nNhấn giữ màn hình chính → Tiện ích → Âm Lịch, rồi kéo tiện ích ra màn hình.',
              ),
              SizedBox(height: 16),
              Text(
                'iPhone\nNhấn giữ màn hình chính → Sửa → Thêm tiện ích → Âm Lịch.',
              ),
              SizedBox(height: 16),
              Text(
                'Widget tự hiển thị ngày hiện tại theo giờ Việt Nam. Chạm widget để mở ứng dụng.',
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final android = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    final primary = Theme.of(context).colorScheme.primary;
    return Scaffold(
      appBar: AppBar(title: const Text('Cài đặt')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                Card(
                  margin: EdgeInsets.zero,
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.widgets_outlined),
                        title: const Text('Thêm tiện ích màn hình chính'),
                        trailing: const Icon(Icons.chevron_right),
                        iconColor: primary,
                        onTap: () => _addWidget(context),
                      ),
                      if (android) ...[
                        const Divider(height: 1),
                        ListTile(
                          leading: const Icon(Icons.battery_saver_outlined),
                          title: const Text('Tối ưu pin'),
                          trailing: const Icon(Icons.chevron_right),
                          iconColor: primary,
                          onTap: () => _openBackgroundSettings(
                            context,
                            _BackgroundSettings.battery,
                          ),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: const Icon(Icons.settings_outlined),
                          title: const Text('Chạy nền'),
                          trailing: const Icon(Icons.chevron_right),
                          iconColor: primary,
                          onTap: () => _openBackgroundSettings(
                            context,
                            _BackgroundSettings.appInfo,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail({
    required this.label,
    required this.value,
    this.color = _ink,
    this.centered = false,
  });
  final String label;
  final String value;
  final Color color;
  final bool centered;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: centered
        ? CrossAxisAlignment.center
        : CrossAxisAlignment.start,
    children: [
      Text(
        label,
        textAlign: centered ? TextAlign.center : TextAlign.start,
        style: const TextStyle(color: _muted, fontSize: 11),
      ),
      const SizedBox(height: 6),
      Text(
        value,
        textAlign: centered ? TextAlign.center : TextAlign.start,
        style: TextStyle(
          color: color,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
    ],
  );
}

class _DateNavigation extends StatelessWidget {
  const _DateNavigation({
    required this.title,
    required this.previous,
    required this.next,
    this.foreground,
  });
  final String title;
  final VoidCallback? previous;
  final VoidCallback? next;
  final Color? foreground;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      IconButton(
        tooltip: 'Trước',
        onPressed: previous,
        color: foreground,
        icon: const Icon(Icons.chevron_left),
      ),
      Expanded(
        child: Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: foreground,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      IconButton(
        tooltip: 'Sau',
        onPressed: next,
        color: foreground,
        icon: const Icon(Icons.chevron_right),
      ),
    ],
  );
}

class _MonthPage extends StatelessWidget {
  const _MonthPage({super.key, required this.state});
  final CalendarState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CalendarCubit>();
    final selected = state.selected;
    final lunar = state.lunarPrimary;
    final start = selected.monthStart(lunar: lunar);
    final end = selected.nextMonth(lunar: lunar);
    final offset = start.weekday - 1;
    final count = end.difference(start).inDays;
    final cells = ((count + offset) / 7).ceil() * 7;
    final textScaler = MediaQuery.textScalerOf(context);
    final secondarySize = textScaler.scale(11);
    final cellHeight =
        textScaler.scale(18) * 1.15 +
        secondarySize * (secondarySize > 14 ? 2.3 : 1.15) +
        30;

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
      children: [
        Align(
          child: SegmentedButton<bool>(
            expandedInsets: EdgeInsets.zero,
            segments: const [
              ButtonSegment(
                value: true,
                label: Text('Âm lịch', textAlign: TextAlign.center),
              ),
              ButtonSegment(
                value: false,
                label: Text('Dương lịch', textAlign: TextAlign.center),
              ),
            ],
            selected: {lunar},
            onSelectionChanged: (_) => cubit.toggleMode(),
            showSelectedIcon: false,
          ),
        ),
        const SizedBox(height: 12),
        DecoratedBox(
          decoration: BoxDecoration(
            color: _red,
            borderRadius: BorderRadius.circular(10),
          ),
          child: _DateNavigation(
            title: lunar
                ? '${selected.lunarMonth} · ${selected.year}'
                : 'Tháng ${selected.solar.month} · ${selected.solar.year}',
            previous: start.isAfter(CalendarCubit.firstDay)
                ? () => cubit.changeMonth(-1)
                : null,
            next: !end.isAfter(CalendarCubit.lastDay)
                ? () => cubit.changeMonth(1)
                : null,
            foreground: Colors.white,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          lunar
              ? 'Năm ${selected.yearCanChi} · Ngày dương bên dưới'
              : 'Ngày âm bên dưới',
          textAlign: TextAlign.center,
          style: const TextStyle(color: _muted, fontSize: 13),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            for (final name in ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'])
              Expanded(
                child: Text(
                  name,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: name == 'T7' || name == 'CN' ? _red : _muted,
                    fontSize: 12,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        const Divider(height: 1),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: cells,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisExtent: cellHeight,
          ),
          itemBuilder: (context, index) {
            final number = index - offset;
            if (number < 0 || number >= count) {
              return const SizedBox.shrink();
            }
            final date = start.add(Duration(days: number));
            if (date.isBefore(CalendarCubit.firstDay) ||
                date.isAfter(CalendarCubit.lastDay)) {
              return const SizedBox.shrink();
            }
            final day = CalendarDay(date);
            return _DayCell(
              day: day,
              lunar: lunar,
              firstInGrid: number == 0,
              selected: date == selected.solar,
              today: date == state.today,
              onTap: () => cubit.select(date),
            );
          },
        ),
        const SizedBox(height: 14),
        const Wrap(
          alignment: WrapAlignment.center,
          spacing: 20,
          runSpacing: 8,
          children: [
            _Legend(icon: Icons.star_rounded, color: _gold, label: 'Hoàng đạo'),
            _Legend(
              icon: Icons.circle_outlined,
              color: _muted,
              label: 'Hắc đạo',
            ),
            _Legend(icon: Icons.flag_rounded, color: _red, label: 'Ngày lễ'),
          ],
        ),
        const SizedBox(height: 12),
        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          clipBehavior: Clip.antiAlias,
          child: Semantics(
            button: true,
            hint: 'Mở chi tiết ngày',
            child: InkWell(
              onTap: () => cubit.select(selected.solar, openDay: true),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    const Icon(Icons.chevron_left, size: 24, color: _muted),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        children: [
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 24,
                            runSpacing: 8,
                            children: [
                              _Detail(
                                label: 'Âm lịch',
                                centered: true,
                                value:
                                    '${selected.day}/${selected.month}'
                                    '${selected.leap ? ' (nhuận)' : ''}',
                              ),
                              _Detail(
                                label: 'Dương lịch',
                                centered: true,
                                value: selected.solarLabel,
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${selected.weekday} · ${selected.dayCanChi} · '
                            '${selected.dayType}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: _muted, fontSize: 13),
                          ),
                          for (final holiday in selected.holidays)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                holiday,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: _red,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 32),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.lunar,
    required this.firstInGrid,
    required this.selected,
    required this.today,
    required this.onTap,
  });
  final CalendarDay day;
  final bool lunar;
  final bool firstInGrid;
  final bool selected;
  final bool today;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dateColor = _monthDayColor(day.solar);
    final holidays = day.holidays;
    final primary = lunar ? day.day : day.solar.day;
    final secondaryDay = lunar ? day.solar.day : day.day;
    final secondaryMonth = lunar ? day.solar.month : day.month;
    final secondary = firstInGrid || secondaryDay == 1
        ? '$secondaryDay/$secondaryMonth'
        : '$secondaryDay';
    return Semantics(
      label:
          '${day.solarLabel}, âm lịch ${day.day}/${day.month}'
          '${day.leap ? ' nhuận' : ''}, ${day.dayType}${today ? ', hôm nay' : ''}'
          '${holidays.isEmpty ? '' : ', ${holidays.join(', ')}'}',
      selected: selected,
      button: true,
      onTap: onTap,
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
          child: AnimatedContainer(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 160),
            decoration: BoxDecoration(
              color: selected ? _red : dateColor.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: onTap,
                child: Column(
                  children: [
                    const SizedBox(height: 5),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '$primary',
                        softWrap: false,
                        style: TextStyle(
                          fontSize: 18,
                          height: 1.15,
                          fontWeight: FontWeight.w600,
                          color: selected ? Colors.white : dateColor,
                          decoration: today ? TextDecoration.underline : null,
                          decorationColor: selected ? Colors.white : _red,
                        ),
                      ),
                    ),
                    Text(
                      secondary.replaceFirst('/', '/\u200B'),
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        height: 1.15,
                        color: selected ? Colors.white : _muted,
                      ),
                    ),
                    const Spacer(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          day.isAuspicious
                              ? Icons.star_rounded
                              : Icons.circle_outlined,
                          size: 10,
                          color: selected
                              ? Colors.white
                              : (day.isAuspicious ? _gold : _muted),
                        ),
                        if (holidays.isNotEmpty) ...[
                          const SizedBox(width: 3),
                          Icon(
                            Icons.flag_rounded,
                            size: 10,
                            color: selected ? Colors.white : _red,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.icon, required this.color, required this.label});
  final IconData icon;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 12, color: color),
      const SizedBox(width: 8),
      Text(label, style: const TextStyle(color: _muted, fontSize: 11)),
    ],
  );
}
