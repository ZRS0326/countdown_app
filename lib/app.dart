// lib/app.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_theme.dart';
import 'data/services/widget_click_service.dart';
import 'presentation/pages/home/home_page.dart';
import 'presentation/pages/event_detail/event_detail_page.dart';
import 'presentation/providers/event_providers.dart';

class CountdownApp extends ConsumerStatefulWidget {
  const CountdownApp({super.key});

  @override
  ConsumerState<CountdownApp> createState() => _CountdownAppState();
}

class _CountdownAppState extends ConsumerState<CountdownApp> {
  StreamSubscription<String?>? _widgetClickSub;

  @override
  void initState() {
    super.initState();
    _checkWidgetLaunch();
    _listenWidgetClicks();
  }

  @override
  void dispose() {
    _widgetClickSub?.cancel();
    super.dispose();
  }

  /// 冷启动时从 widget 获取目标事件 ID，首帧完成后 push 到详情页，
  /// 确保导航栈始终是 HomePage -> EventDetailPage，返回时回到主页。
  Future<void> _checkWidgetLaunch() async {
    final eventId = await WidgetClickService.getInitialEventId();
    if (eventId != null && eventId.isNotEmpty && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => EventDetailPage(eventId: eventId),
          ),
        );
      });
    }
  }

  void _listenWidgetClicks() {
    _widgetClickSub = WidgetClickService.widgetClickedStream.listen((eventId) {
      if (eventId != null && eventId.isNotEmpty && mounted) {
        _navigateToEvent(eventId);
      }
    });
  }

  /// App 已运行时收到 widget 点击：清空旧栈，回到主页后再 push 详情页
  void _navigateToEvent(String eventId) {
    final navigator = Navigator.of(context, rootNavigator: true);
    navigator.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const HomePage()),
      (route) => false,
    );
    navigator.push(
      MaterialPageRoute(builder: (_) => EventDetailPage(eventId: eventId)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeModeAsync = ref.watch(themeModeProvider);
    final themeMode = themeModeAsync.when(
      data: AppTheme.fromString,
      loading: () => ThemeMode.system,
      error: (_, __) => ThemeMode.system,
    );

    return MaterialApp(
      title: '倒数日',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      home: const HomePage(),
    );
  }
}
