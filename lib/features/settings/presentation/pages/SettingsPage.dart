import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:find_job_app/core/widgets/FindJobAppBar.dart';
import 'package:find_job_app/core/widgets/PlaceholderView.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.onSignOut});

  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const FindJobAppBar(title: 'Настройки', icon: Symbols.settings),
      body: !kIsWeb && defaultTargetPlatform == TargetPlatform.android
          ? const _DemoNotificationsSettings()
          : const PlaceholderView(
              icon: Symbols.settings,
              title: 'Настройки',
              subtitle:
                  'Скоро здесь можно будет выбрать тему и другие параметры',
            ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: ListTile(
          leading: const Icon(Icons.logout_rounded),
          title: const Text('Выйти из аккаунта'),
          onTap: onSignOut,
        ),
      ),
    );
  }
}

class _DemoNotificationsSettings extends StatefulWidget {
  const _DemoNotificationsSettings();

  @override
  State<_DemoNotificationsSettings> createState() =>
      _DemoNotificationsSettingsState();
}

class _DemoNotificationsSettingsState
    extends State<_DemoNotificationsSettings> {
  static const _channel = MethodChannel('findjob/demo_notifications');
  bool _enabled = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _run(() async {
      _enabled = await _channel.invokeMethod<bool>('isScheduled') ?? false;
    });
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } on PlatformException {
      _message(
        'Не удалось настроить демо-уведомления. Проверьте разрешения Android.',
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _send(String method) async {
    final allowed = await _channel.invokeMethod<bool>('requestNotifications');
    if (!mounted) return;
    if (allowed != true) {
      _message(
        'Разрешите FindJob показывать уведомления в настройках Android.',
      );
      return;
    }
    final status = await _channel.invokeMethod<String>(method);
    if (!mounted) return;
    switch (status) {
      case 'scheduled':
        _enabled = true;
        _message('Первое демо-уведомление запланировано через 5 минут.');
      case 'exactAlarmRequired':
        final open = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Разрешите точные напоминания'),
            content: const Text(
              'Включите «Будильники и напоминания» для FindJob, '
              'затем вернитесь сюда и включите деморежим.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Отмена'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Открыть настройки'),
              ),
            ],
          ),
        );
        if (open == true) {
          await _channel.invokeMethod<void>('openAlarmSettings');
        }
      case 'notificationsDisabled':
        _message(
          'Разрешите FindJob показывать уведомления в настройках Android.',
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SwitchListTile(
          title: const Text('Демо-уведомления'),
          subtitle: const Text('Тестовое уведомление каждые 5 минут'),
          value: _enabled,
          onChanged: _busy
              ? null
              : (enabled) => _run(() async {
                  if (enabled) {
                    await _send('start');
                  } else {
                    await _channel.invokeMethod<void>('stop');
                    _enabled = false;
                  }
                }),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _busy ? null : () => _run(() => _send('showNow')),
          icon: const Icon(Icons.notifications_outlined),
          label: const Text('Показать сейчас'),
        ),
      ],
    );
  }
}
