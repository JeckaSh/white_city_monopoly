import 'package:flutter/material.dart';

import '../../../../data/services/pwa_install_service.dart';
import '../../../../data/services/settings_service.dart';
import '../../../../domain/models/player.dart';
import '../../../core/app_theme.dart';
import '../view_models/game_view_model.dart';
import 'pwa_install_sheet.dart';

class SetupLobbyView extends StatefulWidget {
  const SetupLobbyView({
    super.key,
    required this.viewModel,
    required this.pwaService,
    required this.settingsService,
    required this.onBackToMainMenu,
  });

  final GameViewModel viewModel;
  final PwaInstallService pwaService;
  final SettingsService settingsService;
  final VoidCallback onBackToMainMenu;

  @override
  State<SetupLobbyView> createState() => _SetupLobbyViewState();
}

class _SetupLobbyViewState extends State<SetupLobbyView> {
  static const List<int> _palette = <int>[
    0xFFE53935,
    0xFF1E88E5,
    0xFF43A047,
    0xFFFB8C00,
  ];

  static const List<String> _defaultBotNames = <String>[
    'Игрок',
    'Девелопер Бельский',
    'Логист с Обши',
    'Фермер Тверской',
  ];

  int _playerCount = 2;
  late final List<TextEditingController> _controllers;
  final List<bool> _isBot = <bool>[false, true, true, true];
  final List<TokenKind> _tokens = <TokenKind>[
    TokenKind.car,
    TokenKind.business,
    TokenKind.boat,
    TokenKind.gadget,
  ];

  @override
  void initState() {
    super.initState();
    _controllers = List<TextEditingController>.generate(
      4,
      (index) => TextEditingController(
        text: index == 0
            ? widget.settingsService.nickname
            : _defaultBotNames[index],
      ),
    );
    widget.settingsService.addListener(_syncFirstPlayerNickname);
  }

  void _syncFirstPlayerNickname() {
    if (!mounted) return;
    if (!_isBot[0]) {
      _controllers[0].text = widget.settingsService.nickname;
    }
  }

  @override
  void dispose() {
    widget.settingsService.removeListener(_syncFirstPlayerNickname);
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _applyPreset({required int count, required List<bool> bots}) {
    setState(() {
      _playerCount = count;
      for (var i = 0; i < 4; i++) {
        _isBot[i] = bots[i];
        if (i == 0 && !_isBot[0]) {
          _controllers[0].text = widget.settingsService.nickname;
        } else if (!_isBot[i] &&
            i > 0 &&
            _controllers[i].text == _defaultBotNames[i]) {
          _controllers[i].text = 'Игрок ${i + 1}';
        } else if (_isBot[i] && _controllers[i].text.startsWith('Игрок')) {
          _controllers[i].text = _defaultBotNames[i];
        }
      }
    });
  }

  void _startMatch() {
    if (!_isBot[0] && _controllers[0].text.trim().isNotEmpty) {
      widget.settingsService.setNickname(_controllers[0].text);
    }
    final configs = List<PlayerConfig>.generate(
      _playerCount,
      (i) => PlayerConfig(
        name: _controllers[i].text,
        isBot: _isBot[i],
        colorValue: _palette[i],
        token: _tokens[i],
      ),
    );
    widget.viewModel.startNewGame(configs);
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
              constraints: const BoxConstraints(maxWidth: 620),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
                children: <Widget>[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: widget.onBackToMainMenu,
                      icon: const Icon(Icons.arrow_back_rounded, size: 20),
                      label: const Text('Главное меню'),
                    ),
                  ),
                  const SizedBox(height: 4),
                  _buildHeader(context),
                  const SizedBox(height: 16),
                  ListenableBuilder(
                    listenable: widget.pwaService,
                    builder: (context, _) {
                      if (widget.pwaService.isInstalled) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: _buildPwaBanner(context),
                      );
                    },
                  ),
                  if (widget.viewModel.hasSavedSession) ...<Widget>[
                    _buildResumeCard(),
                    const SizedBox(height: 14),
                  ],
                  _buildSetupCard(),
                  const SizedBox(height: 16),
                  _buildCityHighlightsCard(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Column(
      children: <Widget>[
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[Color(0xFF162A45), Color(0xFF0F1C2E)],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.gold, width: 2.8),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: Colors.black45,
                blurRadius: 18,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: const Icon(
            Icons.location_city_rounded,
            size: 40,
            color: AppTheme.goldLight,
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'БЕЛЫЙ • МОНОПОЛИЯ',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w900,
            letterSpacing: 2.2,
            color: AppTheme.ivory,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Тверская область • Городская бизнес-стратегия наших дней',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppTheme.mutedText,
            fontSize: 13.5,
          ),
        ),
      ],
    );
  }

  Widget _buildPwaBanner(BuildContext context) {
    final directPrompt = widget.pwaService.canPromptInstall;
    return Card(
      color: AppTheme.surfaceElevated,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: <Widget>[
            const Icon(Icons.install_mobile_rounded,
                color: AppTheme.gold, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'Установить как приложение на телефон',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    directPrompt
                        ? 'Доступна быстрая PWA-установка в одно нажатие'
                        : 'Полноэкранный режим на Android и iPhone без магазина',
                    style: const TextStyle(
                      color: AppTheme.mutedText,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: () =>
                  showPwaInstallGuideSheet(context, widget.pwaService),
              child: Text(directPrompt ? 'Установить' : 'Как?'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResumeCard() {
    return Card(
      color: const Color(0xFF162C4A),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: <Widget>[
            const Icon(Icons.restore_rounded,
                color: AppTheme.goldLight, size: 30),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Найдена незавершённая партия',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Вернитесь к своим активам, филиалам и сделкам в г. Белый',
                    style: TextStyle(color: AppTheme.mutedText, fontSize: 12.5),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: () => widget.viewModel.resumeSavedGame(),
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Продолжить'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSetupCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text(
              'Новая партия',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                ActionChip(
                  avatar: const Icon(Icons.smart_toy_outlined, size: 17),
                  label: const Text('1 на 1 с ИИ'),
                  onPressed: () => _applyPreset(
                    count: 2,
                    bots: <bool>[false, true, true, true],
                  ),
                ),
                ActionChip(
                  avatar: const Icon(Icons.groups_2_outlined, size: 17),
                  label: const Text('Против 3 ИИ'),
                  onPressed: () => _applyPreset(
                    count: 4,
                    bots: <bool>[false, true, true, true],
                  ),
                ),
                ActionChip(
                  avatar: const Icon(Icons.smartphone_rounded, size: 17),
                  label: const Text('Вдвоём на телефоне'),
                  onPressed: () => _applyPreset(
                    count: 2,
                    bots: <bool>[false, false, true, true],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                const Text(
                  'Участников:',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SegmentedButton<int>(
                    showSelectedIcon: false,
                    segments: const <ButtonSegment<int>>[
                      ButtonSegment<int>(value: 2, label: Text('2')),
                      ButtonSegment<int>(value: 3, label: Text('3')),
                      ButtonSegment<int>(value: 4, label: Text('4')),
                    ],
                    selected: <int>{_playerCount},
                    onSelectionChanged: (selection) {
                      setState(() {
                        _playerCount = selection.first;
                      });
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            for (var i = 0; i < _playerCount; i++) _buildPlayerRow(i),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _startMatch,
                icon: const Icon(Icons.casino_rounded),
                label: const Text('Начать игру в городе Белый'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlayerRow(int index) {
    final color = Color(_palette[index]);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.6), width: 1.4),
      ),
      child: Row(
        children: <Widget>[
          PopupMenuButton<TokenKind>(
            tooltip: 'Выбрать фишку',
            onSelected: (token) => setState(() => _tokens[index] = token),
            itemBuilder: (context) => TokenKind.values
                .map(
                  (tk) => PopupMenuItem<TokenKind>(
                    value: tk,
                    child: Row(
                      children: <Widget>[
                        Icon(tk.icon, size: 20),
                        const SizedBox(width: 8),
                        Text(tk.label),
                      ],
                    ),
                  ),
                )
                .toList(),
            child: CircleAvatar(
              radius: 18,
              backgroundColor: color,
              child: Icon(_tokens[index].icon, color: Colors.white, size: 19),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _controllers[index],
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: 'Игрок ${index + 1}',
              ),
            ),
          ),
          ChoiceChip(
            label: Text(_isBot[index] ? 'ИИ' : 'Человек'),
            selected: !_isBot[index],
            onSelected: (_) {
              setState(() {
                _isBot[index] = !_isBot[index];
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCityHighlightsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Row(
              children: <Widget>[
                Icon(Icons.place_rounded, color: AppTheme.gold, size: 20),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Локации современного города на поле',
                    style:
                        TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Площадь К. Маркса и ул. Ленина • Автостанция и Мост Патона • '
              'Торговый центр, Центр культуры и городской парк у Обши • '
              'Соборная гора, Краеведческий музей, Танк Т-34 и Мемориал в Плоском. '
              'Нажимайте на любую клетку во время игры, чтобы открыть карточку локации и управлять филиалами!',
              style: TextStyle(
                color: AppTheme.mutedText.withValues(alpha: 0.95),
                fontSize: 12.5,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
