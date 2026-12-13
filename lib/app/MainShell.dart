import 'package:flutter/material.dart';
import 'package:find_job_app/core/config/EnvConfig.dart';
import 'package:find_job_app/core/di/InjectionContainer.dart';
import 'package:find_job_app/features/auth/domain/repositories/AuthRepository.dart';
import 'package:find_job_app/app/AuthNavigation.dart';
import 'package:find_job_app/app/FindJobNavigationBar.dart';
import 'package:find_job_app/features/auth/presentation/pages/AuthPage.dart';
import 'package:find_job_app/features/home/presentation/pages/HomePage.dart';
import 'package:find_job_app/features/orders/presentation/pages/OrdersPage.dart';
import 'package:find_job_app/features/profile/presentation/pages/ProfilePage.dart';
import 'package:find_job_app/features/vacancies/presentation/pages/VacanciesPage.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key, this.initialPreviewEmail});

  final String? initialPreviewEmail;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell>
    with SingleTickerProviderStateMixin {
  int _index = 0;
  late String? _previewEmail = widget.initialPreviewEmail;
  late final _tabMotion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 250),
    value: 1,
  );
  late final _tabEntrance = _tabMotion.drive(
    CurveTween(curve: Curves.easeOutCubic),
  );

  void _selectTab(int index) {
    if (index == _index) return;
    setState(() => _index = index);
    if (!MediaQuery.disableAnimationsOf(context)) {
      _tabMotion.forward(from: 0);
    } else {
      _tabMotion.value = 1;
    }
  }

  @override
  void dispose() {
    _tabMotion.dispose();
    super.dispose();
  }

  Future<void> _openAccount() async {
    final email = await Navigator.of(
      context,
    ).push<String>(MaterialPageRoute(builder: (_) => const AuthPage()));
    if (mounted && email != null) setState(() => _previewEmail = email);
  }

  void _openAssistant() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('ИИ-помощник пока недоступен.')),
      );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: FadeTransition(
      opacity: _tabEntrance,
      child: IndexedStack(
        index: _index,
        children: [
          HomePage(onOpenTab: _selectTab),
          const VacanciesPage(),
          const OrdersPage(),
          ProfilePage(
            previewEmail: _previewEmail,
            onOpenAccount: _openAccount,
            onExitPreview: () async {
              try {
                await sl<AuthRepository>().logout();
                EnvConfig.currentUserId = 0;
                requireLogin();
              } catch (_) {
                if (context.mounted)
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Не удалось выйти. Проверьте соединение.'),
                    ),
                  );
              }
            },
          ),
        ],
      ),
    ),
    bottomNavigationBar: FindJobNavigationBar(
      selectedIndex: _index,
      onDestinationSelected: _selectTab,
      onAssistantPressed: _openAssistant,
    ),
  );
}
