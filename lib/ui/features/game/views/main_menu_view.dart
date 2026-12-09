import 'package:flutter/material.dart';

import '../../../../data/services/pwa_install_service.dart';
import '../../../../data/services/settings_service.dart';
import '../../../core/app_theme.dart';
import 'pwa_install_sheet.dart';

class MainMenuView extends StatelessWidget {
  const MainMenuView({
    super.key,
    required this.settingsService,
    required this.pwaService,
    required this.hasSavedSession,
    required this.onSinglePlayer,
    required this.onMultiplayer,
    required this.onOpenSettings,
  });

  final SettingsService settingsService;
  final PwaInstallService pwaService;
  final bool hasSavedSession;
  final VoidCallback onSinglePlayer;
  final VoidCallback onMultiplayer;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.45),
            radius: 1.25,
            colors: <Color>[Color(0xFF172A46), AppTheme.bgDark],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    _buildBrandCrest(),
                    const SizedBox(height: 16),
                    ListenableBuilder(
                      listenable: settingsService,
                      builder: (context, _) {
                        return InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: onOpenSettings,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceElevated,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: const Color(0x4438BDF8),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                const Icon(
                                  Icons.person_rounded,
                                  size: 17,
                                  color: AppTheme.goldLight,
                                ),
                                const SizedBox(width: 7),
                                Flexible(
                                  child: Text(
                                    'Игрок: ${settingsService.nickname}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13.5,
                                      color: AppTheme.ivory,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Icon(
                                  Icons.edit_rounded,
                                  size: 14,
                                  color: AppTheme.mutedText,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 24),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            SizedBox(
                              height: 54,
                              child: FilledButton.icon(
                                onPressed: onSinglePlayer,
                                icon: const Icon(Icons.play_arrow_rounded,
                                    size: 24),
                                label: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    const Flexible(
                                      child: Text(
                                        'Одиночная игра',
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                    if (hasSavedSession) ...<Widget>[
                                      const SizedBox(width: 8),
                                      Container(
                                        width: 8,
                                        height: 8,
                                        decoration: const BoxDecoration(
                                          color: Color(0xFF06131F),
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              height: 52,
                              child: OutlinedButton.icon(
                                onPressed: onMultiplayer,
                                icon: const Icon(Icons.public_rounded),
                                label: const Text('Сетевая игра'),
                              ),
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              height: 52,
                              child: OutlinedButton.icon(
                                onPressed: onOpenSettings,
                                icon: const Icon(Icons.settings_rounded),
                                label: const Text('Настройки'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    ListenableBuilder(
                      listenable: pwaService,
                      builder: (context, _) {
                        if (pwaService.isInstalled) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 14),
                          child: _buildCompactPwaCard(context),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBrandCrest() {
    return Column(
      children: <Widget>[
        Container(
          width: 82,
          height: 82,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[Color(0xFF162A45), Color(0xFF0F1C2E)],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppTheme.gold, width: 3),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: Colors.black45,
                blurRadius: 22,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: const Icon(
            Icons.location_city_rounded,
            size: 46,
            color: AppTheme.goldLight,
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'БЕЛЫЙ • МОНОПОЛИЯ',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 27,
            fontWeight: FontWeight.w900,
            letterSpacing: 2.2,
            color: AppTheme.ivory,
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          'Тверская область • Современная экономика города',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppTheme.mutedText,
            fontSize: 13.5,
          ),
        ),
      ],
    );
  }

  Widget _buildCompactPwaCard(BuildContext context) {
    final direct = pwaService.canPromptInstall;
    return Card(
      color: AppTheme.surfaceElevated,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: <Widget>[
            const Icon(
              Icons.install_mobile_rounded,
              color: AppTheme.gold,
              size: 24,
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Установить как приложение (PWA)',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
            TextButton(
              onPressed: () => showPwaInstallGuideSheet(context, pwaService),
              child: Text(direct ? 'Установить' : 'Как?'),
            ),
          ],
        ),
      ),
    );
  }
}
