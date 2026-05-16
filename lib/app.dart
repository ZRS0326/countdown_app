// lib/app.dart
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
  String? _pendingEventId;

  @override
  void initState() {
    super.initState();
    _checkWidgetLaunch();
  }

  Future<void> _checkWidgetLaunch() async {
    final eventId = await WidgetClickService.getInitialEventId();
    if (eventId != null && eventId.isNotEmpty && mounted) {
      setState(() => _pendingEventId = eventId);
    }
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
      home: _pendingEventId != null
          ? EventDetailPage(eventId: _pendingEventId!)
          : const HomePage(),
    );
  }
}
