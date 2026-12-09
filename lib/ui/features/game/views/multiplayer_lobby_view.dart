import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../data/services/multiplayer_service.dart';
import '../../../../data/services/settings_service.dart';
import '../../../../domain/models/multiplayer_models.dart';
import '../../../../domain/models/player.dart';
import '../../../core/app_theme.dart';

class MultiplayerLobbyView extends StatefulWidget {
  const MultiplayerLobbyView({
    super.key,
    required this.multiplayerService,
    required this.settingsService,
    required this.onBackToMainMenu,
  });

  final MultiplayerService multiplayerService;
  final SettingsService settingsService;
  final VoidCallback onBackToMainMenu;

  @override
  State<MultiplayerLobbyView> createState() => _MultiplayerLobbyViewState();
}

class _MultiplayerLobbyViewState extends State<MultiplayerLobbyView> {
  final TextEditingController _codeController = TextEditingController();
  int _initialMaxPlayers = 4;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _handleCreateRoom() async {
    await widget.multiplayerService.createRoom(
      hostNickname: widget.settingsService.nickname,
      initialMaxPlayers: _initialMaxPlayers,
    );
  }

  Future<void> _handleJoinRoom() async {
    FocusScope.of(context).unfocus();
    await widget.multiplayerService.joinRoom(
      code: _codeController.text,
      nickname: widget.settingsService.nickname,
    );
  }

  Future<void> _handleBack() async {
    final status = widget.multiplayerService.status;
    if (status == MultiplayerStatus.inLobby ||
        status == MultiplayerStatus.connecting) {
      await widget.multiplayerService.leaveRoom();
      return;
    }
    widget.multiplayerService.clearError();
    widget.onBackToMainMenu();
  }

  String _formatSixDigitCode(String code) {
    if (code.length == 6) {
      return '${code.substring(0, 3)} ${code.substring(3)}';
    }
    return code;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[
        widget.multiplayerService,
        widget.settingsService,
      ]),
      builder: (context, _) {
        final mp = widget.multiplayerService;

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
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          TextButton.icon(
                            onPressed: _handleBack,
                            icon:
                                const Icon(Icons.arrow_back_rounded, size: 20),
                            label: Text(
                              mp.status == MultiplayerStatus.inLobby
                                  ? 'Покинуть комнату'
                                  : 'Главное меню',
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.surfaceElevated,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    const Icon(
                                      Icons.person_rounded,
                                      size: 15,
                                      color: AppTheme.goldLight,
                                    ),
                                    const SizedBox(width: 5),
                                    Flexible(
                                      child: Text(
                                        widget.settingsService.nickname,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (mp.status == MultiplayerStatus.connecting)
                        _buildConnectingCard(mp)
                      else if (mp.status == MultiplayerStatus.inLobby)
                        _buildActiveRoomLobby(context, mp)
                      else
                        _buildCreateOrJoinSelection(context, mp),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildConnectingCard(MultiplayerService mp) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 36),
        child: Column(
          children: <Widget>[
            const CircularProgressIndicator(),
            const SizedBox(height: 18),
            Text(
              mp.isHost
                  ? 'Создание сетевой комнаты...'
                  : 'Подключение к комнате ${mp.roomCode ?? ""}...',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Подключаемся по защищённому каналу (порт 443 + резервные узлы)',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.mutedText, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCreateOrJoinSelection(
    BuildContext context,
    MultiplayerService mp,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(Icons.public_rounded, color: AppTheme.gold, size: 28),
            SizedBox(width: 10),
            Flexible(
              child: Text(
                'СЕТЕВАЯ ИГРА',
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        const Text(
          'Создайте комнату с 6-значным кодом или введите код друга на любом телефоне или ПК',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppTheme.mutedText, fontSize: 13),
        ),
        const SizedBox(height: 16),
        if (mp.errorMessage != null) ...<Widget>[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0x33E53935),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.redAccent),
            ),
            child: Row(
              children: <Widget>[
                const Icon(Icons.error_outline_rounded,
                    color: Colors.redAccent),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    mp.errorMessage!,
                    style: const TextStyle(
                      color: Color(0xFFFFCDD2),
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: mp.clearError,
                  icon: const Icon(Icons.close_rounded, size: 18),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Row(
                  children: <Widget>[
                    Icon(Icons.add_circle_outline_rounded,
                        color: AppTheme.gold),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Создать новую комнату',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Сгенерируется уникальный 6-значный код. Внутри комнаты вы сможете менять число мест и добавлять ботов.',
                  style: TextStyle(
                    color: AppTheme.mutedText,
                    fontSize: 12.8,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: <Widget>[
                    const Text(
                      'Макс. игроков:',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SegmentedButton<int>(
                        showSelectedIcon: false,
                        segments: const <ButtonSegment<int>>[
                          ButtonSegment<int>(value: 2, label: Text('2')),
                          ButtonSegment<int>(value: 3, label: Text('3')),
                          ButtonSegment<int>(value: 4, label: Text('4')),
                        ],
                        selected: <int>{_initialMaxPlayers},
                        onSelectionChanged: (sel) {
                          setState(() => _initialMaxPlayers = sel.first);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _handleCreateRoom,
                    icon: const Icon(Icons.meeting_room_rounded),
                    label: const Text('Создать игру'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Row(
                  children: <Widget>[
                    Icon(Icons.login_rounded, color: AppTheme.goldLight),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Присоединиться к игре',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Введите 6-значный код комнаты, который сообщил создатель игры:',
                  style: TextStyle(
                    color: AppTheme.mutedText,
                    fontSize: 12.8,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _codeController,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  maxLength: 6,
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                  onSubmitted: (_) => _handleJoinRoom(),
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 8,
                    color: AppTheme.goldLight,
                  ),
                  decoration: InputDecoration(
                    hintText: '000000',
                    counterText: '',
                    filled: true,
                    fillColor: AppTheme.surfaceElevated,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _handleJoinRoom,
                    icon: const Icon(Icons.group_add_rounded),
                    label: const Text('Присоединиться к комнате'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActiveRoomLobby(
    BuildContext context,
    MultiplayerService mp,
  ) {
    final code = mp.roomCode ?? '------';
    final emptySlotsCount = (mp.maxPlayers - mp.slots.length).clamp(0, 4);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // 6-digit code banner
        Card(
          color: const Color(0xFF162C4A),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: <Widget>[
                const Text(
                  'КОД КОМНАТЫ ДЛЯ ПОДКЛЮЧЕНИЯ',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.3,
                    color: AppTheme.mutedText,
                  ),
                ),
                const SizedBox(height: 8),
                SelectableText(
                  _formatSixDigitCode(code),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 4,
                    color: AppTheme.goldLight,
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: code));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Код комнаты $code скопирован'),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  },
                  icon: const Icon(Icons.copy_rounded, size: 17),
                  label: const Text('Скопировать 6-значный код'),
                ),
                const SizedBox(height: 10),
                _buildConnectionStatusBadge(mp),
                if (mp.isHost) ...<Widget>[
                  const SizedBox(height: 8),
                  const Text(
                    'Держите эту вкладку открытой на экране, пока гости входят по коду',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.mutedText,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Host controls for max players & bots
        if (mp.isHost) ...<Widget>[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'Настройки комнаты (ведущий)',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: <Widget>[
                      const Text(
                        'Макс. игроков:',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: SegmentedButton<int>(
                          showSelectedIcon: false,
                          segments: const <ButtonSegment<int>>[
                            ButtonSegment<int>(value: 2, label: Text('2')),
                            ButtonSegment<int>(value: 3, label: Text('3')),
                            ButtonSegment<int>(value: 4, label: Text('4')),
                          ],
                          selected: <int>{mp.maxPlayers},
                          onSelectionChanged: (sel) =>
                              mp.setMaxPlayers(sel.first),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: mp.canAddBot ? mp.addBot : null,
                      icon: const Icon(Icons.smart_toy_outlined, size: 19),
                      label: Text(
                        mp.canAddBot
                            ? 'Добавить ИИ-бота в свободный слот'
                            : 'Все места в комнате заняты (${mp.slots.length}/${mp.maxPlayers})',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],

        // Participants list
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'Участники комнаты (${mp.slots.length}/${mp.maxPlayers})',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15.5,
                        ),
                      ),
                    ),
                    if (!mp.isHost)
                      const Chip(
                        visualDensity: VisualDensity.compact,
                        label: Text(
                          'Гость',
                          style: TextStyle(fontSize: 11.5),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                for (final slot in mp.slots) _buildSlotRow(mp, slot),
                for (var i = 0; i < emptySlotsCount; i++)
                  _buildEmptyWaitingSlot(),
                const SizedBox(height: 14),
                if (mp.isHost)
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: mp.canStartMatch ? mp.startMatch : null,
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: Text(
                        mp.canStartMatch
                            ? 'Начать сетевую партию (${mp.slots.length} уч.)'
                            : 'Нужно минимум 2 участника (добавьте друга или бота)',
                      ),
                    ),
                  )
                else
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceElevated,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2.2),
                        ),
                        SizedBox(width: 12),
                        Flexible(
                          child: Text(
                            'Ожидание старта игры создателем комнаты...',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSlotRow(MultiplayerService mp, LobbySlot slot) {
    final isMe = slot.peerId != null && slot.peerId == mp.peerId;
    final roleLabel = slot.isBot
        ? 'ИИ-соперник'
        : slot.isHost
            ? (isMe ? 'Создатель (это вы)' : 'Создатель комнаты')
            : (isMe ? 'Это вы (онлайн)' : 'Игрок онлайн');

    final avatar = CircleAvatar(
      radius: 19,
      backgroundColor: slot.color,
      child: Icon(slot.token.icon, color: Colors.white, size: 19),
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isMe ? AppTheme.gold : slot.color.withValues(alpha: 0.55),
          width: isMe ? 1.8 : 1.2,
        ),
      ),
      child: Row(
        children: <Widget>[
          if (isMe)
            PopupMenuButton<TokenKind>(
              tooltip: 'Сменить свою фишку',
              onSelected: mp.updateMyToken,
              itemBuilder: (context) => TokenKind.values
                  .map(
                    (tk) => PopupMenuItem<TokenKind>(
                      value: tk,
                      child: Row(
                        children: <Widget>[
                          Icon(tk.icon, size: 19),
                          const SizedBox(width: 8),
                          Text(tk.label),
                        ],
                      ),
                    ),
                  )
                  .toList(),
              child: avatar,
            )
          else
            avatar,
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  slot.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                  ),
                ),
                Text(
                  '$roleLabel • Фишка: ${slot.token.label}',
                  style: const TextStyle(
                    color: AppTheme.mutedText,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          if (mp.isHost && !slot.isHost)
            IconButton(
              tooltip: slot.isBot ? 'Убрать бота' : 'Исключить игрока',
              visualDensity: VisualDensity.compact,
              onPressed: () => mp.removeSlot(slot.slotId),
              icon: const Icon(
                Icons.close_rounded,
                color: Colors.redAccent,
                size: 20,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildConnectionStatusBadge(MultiplayerService mp) {
    final online = mp.isTransportConnected;
    final relays = mp.connectedRelayCount;
    final color = online ? const Color(0xFF81C784) : const Color(0xFFFFB74D);

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: mp.resumeConnection,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withValues(alpha: 0.5)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              online ? Icons.wifi_tethering_rounded : Icons.sync_problem_rounded,
              size: 15,
              color: color,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                online
                    ? 'Сеть активна (каналов: $relays)'
                    : 'Переподключение... (нажмите, чтобы обновить)',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyWaitingSlot() {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.bgDark.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12),
      ),
      child: const Row(
        children: <Widget>[
          CircleAvatar(
            radius: 17,
            backgroundColor: Colors.white10,
            child: Icon(
              Icons.hourglass_empty_rounded,
              size: 16,
              color: Colors.white38,
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Свободный слот — ожидание игрока по коду...',
              style: TextStyle(
                color: Colors.white54,
                fontSize: 13,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
