import 'package:flutter/material.dart';

import '../../../../data/services/settings_service.dart';
import '../../../core/app_theme.dart';

class SettingsView extends StatefulWidget {
  const SettingsView({
    super.key,
    required this.settingsService,
    required this.onBack,
  });

  final SettingsService settingsService;
  final VoidCallback onBack;

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  late final TextEditingController _nicknameController;
  bool _savedBannerVisible = false;

  @override
  void initState() {
    super.initState();
    _nicknameController = TextEditingController(
      text: widget.settingsService.nickname,
    );
  }

  @override
  void dispose() {
    _nicknameController.dispose();
    super.dispose();
  }

  Future<void> _saveNickname() async {
    await widget.settingsService.setNickname(_nicknameController.text);
    if (!mounted) return;
    _nicknameController.text = widget.settingsService.nickname;
    setState(() {
      _savedBannerVisible = true;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Никнейм «${widget.settingsService.nickname}» сохранён',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.5),
            radius: 1.25,
            colors: <Color>[Color(0xFF172A46), AppTheme.bgDark],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      IconButton(
                        tooltip: 'Назад в главное меню',
                        onPressed: widget.onBack,
                        icon: const Icon(Icons.arrow_back_rounded),
                      ),
                      const SizedBox(width: 6),
                      const Expanded(
                        child: Text(
                          'Настройки',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const Row(
                            children: <Widget>[
                              Icon(
                                Icons.badge_rounded,
                                color: AppTheme.gold,
                                size: 22,
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Профиль игрока',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Укажите свой никнейм — он будет отображаться на игровом поле, в списке участников и в журнале событий.',
                            style: TextStyle(
                              color: AppTheme.mutedText,
                              fontSize: 13,
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: _nicknameController,
                            maxLength: 22,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _saveNickname(),
                            onChanged: (_) {
                              if (_savedBannerVisible) {
                                setState(() => _savedBannerVisible = false);
                              }
                            },
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                            decoration: InputDecoration(
                              labelText: 'Ваш никнейм',
                              hintText: 'Например, Инвестор Бельский',
                              filled: true,
                              fillColor: AppTheme.surfaceElevated,
                              prefixIcon: const Icon(Icons.person_rounded),
                              suffixIcon: IconButton(
                                tooltip: 'Очистить',
                                onPressed: () {
                                  _nicknameController.clear();
                                  setState(() => _savedBannerVisible = false);
                                },
                                icon: const Icon(Icons.clear_rounded, size: 19),
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: _saveNickname,
                              icon: const Icon(Icons.check_rounded),
                              label: const Text('Сохранить никнейм'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: widget.onBack,
                      icon: const Icon(Icons.arrow_back_rounded),
                      label: const Text('Вернуться в главное меню'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
