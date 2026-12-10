import 'package:flutter/material.dart';

import '../../../../data/services/settings_service.dart';
import '../../../../domain/models/player.dart';
import '../../../core/app_theme.dart';
import '../../../core/widgets/game_ui_kit.dart';
import 'rules_guide_sheet.dart';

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

  void _handleBack() {
    ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
    widget.onBack();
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
        decoration: AppTheme.screenBackdropDecoration,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: ListenableBuilder(
                listenable: widget.settingsService,
                builder: (context, _) {
                  final selectedToken = widget.settingsService.preferredToken;
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(18, 10, 18, 20),
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          IconButton.filledTonal(
                            tooltip: 'Назад в главное меню',
                            onPressed: _handleBack,
                            style: IconButton.styleFrom(
                              backgroundColor: AppTheme.surfaceElevated,
                              foregroundColor: AppTheme.ivory,
                            ),
                            icon: const Icon(Icons.arrow_back_rounded),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  'Настройки',
                                  style: TextStyle(
                                    fontSize: 21,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                Text(
                                  'Профиль игрока и выбор фишки',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.mutedText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () => showRulesGuideSheet(context),
                            icon: const Icon(
                              Icons.menu_book_rounded,
                              size: 17,
                            ),
                            label: const Text('Правила'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      GlassPanel(
                        padding: const EdgeInsets.all(15),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: AppTheme.gold.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color:
                                          AppTheme.gold.withValues(alpha: 0.5),
                                    ),
                                  ),
                                  child: Icon(
                                    selectedToken.icon,
                                    color: AppTheme.goldLight,
                                    size: 23,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      const Text(
                                        'Профиль игрока',
                                        style: TextStyle(
                                          fontSize: 16.5,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                      Text(
                                        'Сейчас: ${widget.settingsService.nickname} • Фишка «${selectedToken.label}»',
                                        style: const TextStyle(
                                          color: AppTheme.goldLight,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Никнейм отображается на игровом столе, в сетевой комнате и в журнале событий.',
                              style: TextStyle(
                                color: AppTheme.mutedText,
                                fontSize: 12.8,
                                height: 1.35,
                              ),
                            ),
                            const SizedBox(height: 14),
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
                                fontWeight: FontWeight.w800,
                                fontSize: 15.5,
                              ),
                              decoration: InputDecoration(
                                labelText: 'Ваш никнейм',
                                hintText: 'Например, Инвестор Бельский',
                                prefixIcon: const Icon(Icons.person_rounded),
                                suffixIcon: IconButton(
                                  tooltip: 'Очистить',
                                  onPressed: () {
                                    _nicknameController.clear();
                                    setState(() => _savedBannerVisible = false);
                                  },
                                  icon: const Icon(
                                    Icons.clear_rounded,
                                    size: 19,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            GameActionButton(
                              label: 'Сохранить никнейм',
                              icon: Icons.check_rounded,
                              variant: GameButtonVariant.primary,
                              expand: true,
                              onPressed: _saveNickname,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      GlassPanel(
                        padding: const EdgeInsets.all(15),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            const Row(
                              children: <Widget>[
                                Icon(
                                  Icons.token_rounded,
                                  color: AppTheme.goldLight,
                                  size: 20,
                                ),
                                SizedBox(width: 9),
                                Expanded(
                                  child: Text(
                                    'Фишка по умолчанию',
                                    style: TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            const Text(
                              'Автоматически выбирается для вас в новых партиях:',
                              style: TextStyle(
                                color: AppTheme.mutedText,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 10),
                            GridView.count(
                              crossAxisCount: 3,
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              mainAxisSpacing: 8,
                              crossAxisSpacing: 8,
                              childAspectRatio: 2.15,
                              children: <Widget>[
                                for (final tk in TokenKind.values)
                                  _TokenChoiceTile(
                                    token: tk,
                                    selected: tk == selectedToken,
                                    onTap: () => widget.settingsService
                                        .setPreferredToken(tk),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      GameActionButton(
                        label: 'Вернуться в главное меню',
                        icon: Icons.arrow_back_rounded,
                        variant: GameButtonVariant.secondary,
                        expand: true,
                        onPressed: _handleBack,
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TokenChoiceTile extends StatelessWidget {
  const _TokenChoiceTile({
    required this.token,
    required this.selected,
    required this.onTap,
  });

  final TokenKind token;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: selected
                ? AppTheme.gold.withValues(alpha: 0.20)
                : AppTheme.surfaceElevated,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppTheme.gold : Colors.white12,
              width: selected ? 1.8 : 1.0,
            ),
          ),
          child: Row(
            children: <Widget>[
              Icon(
                token.icon,
                size: 18,
                color: selected ? AppTheme.goldLight : AppTheme.mutedText,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  token.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                    color: selected ? AppTheme.ivory : AppTheme.mutedText,
                  ),
                ),
              ),
              if (selected)
                const Icon(
                  Icons.check_circle_rounded,
                  size: 17,
                  color: AppTheme.goldLight,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
