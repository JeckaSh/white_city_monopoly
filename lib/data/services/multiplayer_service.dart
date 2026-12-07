import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../domain/models/multiplayer_models.dart';
import '../../domain/models/player.dart';
import '../../ui/features/game/view_models/game_view_model.dart';
import 'room_transport.dart';

class MultiplayerService extends ChangeNotifier {
  MultiplayerService({
    RoomTransportFactory? transportFactory,
    Random? random,
    this.joinTimeout = const Duration(seconds: 6),
  })  : _transportFactory = transportFactory ?? MqttWsRoomTransport.new,
        _random = random ?? Random() {
    peerId = 'peer_${_generateHexId(10)}';
  }

  static const List<int> _palette = <int>[
    0xFFE53935,
    0xFF1E88E5,
    0xFF43A047,
    0xFFFB8C00,
  ];

  static const List<String> _botNames = <String>[
    'Купец Богомолов',
    'Воевода Бельский',
    'Мастер с Обши',
    'Староста Вала',
  ];

  final RoomTransportFactory _transportFactory;
  final Random _random;
  final Duration joinTimeout;

  late final String peerId;

  RoomTransport? _transport;
  StreamSubscription<Map<String, dynamic>>? _transportSub;
  Timer? _lobbyHeartbeatTimer;
  Completer<bool>? _joinCompleter;

  GameViewModel? _attachedViewModel;

  MultiplayerStatus _status = MultiplayerStatus.idle;
  MultiplayerStatus get status => _status;

  bool _isHost = false;
  bool get isHost => _isHost;

  String? _roomCode;
  String? get roomCode => _roomCode;

  int _maxPlayers = 4;
  int get maxPlayers => _maxPlayers;

  List<LobbySlot> _slots = <LobbySlot>[];
  List<LobbySlot> get slots => List<LobbySlot>.unmodifiable(_slots);

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  final Map<String, String> _peerToPlayerId = <String, String>{};
  int _nextSlotCounter = 1;
  bool _disposed = false;

  bool get canAddBot =>
      _isHost &&
      _status == MultiplayerStatus.inLobby &&
      _slots.length < _maxPlayers;

  bool get canStartMatch =>
      _isHost &&
      _status == MultiplayerStatus.inLobby &&
      _slots.length >= 2 &&
      _slots.length <= _maxPlayers;

  void attachViewModel(GameViewModel viewModel) {
    _attachedViewModel = viewModel;
  }

  void clearError() {
    if (_errorMessage != null || _status == MultiplayerStatus.error) {
      _errorMessage = null;
      if (_status == MultiplayerStatus.error) {
        _status = MultiplayerStatus.idle;
      }
      _safeNotify();
    }
  }

  String _generateSixDigitCode() {
    final code = 100000 + _random.nextInt(900000);
    return code.toString();
  }

  String _generateHexId(int length) {
    const chars = '0123456789abcdef';
    return List<String>.generate(
      length,
      (_) => chars[_random.nextInt(chars.length)],
    ).join();
  }

  Future<String?> createRoom({
    required String hostNickname,
    int initialMaxPlayers = 4,
    String? fixedRoomCodeForTest,
  }) async {
    await leaveRoom(silent: true);

    final code = fixedRoomCodeForTest ?? _generateSixDigitCode();
    _status = MultiplayerStatus.connecting;
    _isHost = true;
    _roomCode = code;
    _maxPlayers = initialMaxPlayers.clamp(2, 4);
    _errorMessage = null;
    _safeNotify();

    final transport = _transportFactory();
    _transport = transport;

    try {
      await transport.connect(code);
      _transportSub = transport.messages.listen(_onMessageReceived);

      _nextSlotCounter = 1;
      _slots = <LobbySlot>[
        LobbySlot(
          slotId: 'slot_0',
          peerId: peerId,
          name: hostNickname.trim().isEmpty ? 'Игрок' : hostNickname.trim(),
          isBot: false,
          isHost: true,
          colorValue: _palette[0],
          token: TokenKind.fortress,
        ),
      ];

      _status = MultiplayerStatus.inLobby;
      _broadcastLobbyState();
      _startLobbyHeartbeat();
      _safeNotify();
      return code;
    } catch (e) {
      await _cleanupTransport();
      _status = MultiplayerStatus.error;
      _errorMessage = 'Не удалось создать комнату: проверьте интернет-соединение.';
      _safeNotify();
      return null;
    }
  }

  Future<bool> joinRoom({
    required String code,
    required String nickname,
  }) async {
    final normalized = code.replaceAll(RegExp(r'\s+|-'), '');
    if (!RegExp(r'^\d{6}$').hasMatch(normalized)) {
      _status = MultiplayerStatus.error;
      _errorMessage = 'Введите корректный 6-значный код комнаты.';
      _safeNotify();
      return false;
    }

    await leaveRoom(silent: true);

    _status = MultiplayerStatus.connecting;
    _isHost = false;
    _roomCode = normalized;
    _errorMessage = null;
    _slots = <LobbySlot>[];
    _safeNotify();

    final transport = _transportFactory();
    _transport = transport;

    try {
      await transport.connect(normalized);
      _transportSub = transport.messages.listen(_onMessageReceived);

      final completer = Completer<bool>();
      _joinCompleter = completer;

      final cleanedName = nickname.trim().isEmpty ? 'Игрок' : nickname.trim();
      _sendJoinRequest(cleanedName);

      // Second join request retry in case first frame arrived right during broker subscribe
      final retryTimer = Timer(const Duration(milliseconds: 1400), () {
        if (!completer.isCompleted && _transport?.isConnected == true) {
          _sendJoinRequest(cleanedName);
        }
      });

      final joined = await completer.future.timeout(
        joinTimeout,
        onTimeout: () => false,
      );
      retryTimer.cancel();

      if (!joined) {
        final msg = _errorMessage ??
            'Комната $normalized не найдена или ведущий уже закрыл её.';
        await _cleanupTransport();
        _status = MultiplayerStatus.error;
        _errorMessage = msg;
        _safeNotify();
        return false;
      }

      return true;
    } catch (_) {
      await _cleanupTransport();
      _status = MultiplayerStatus.error;
      _errorMessage =
          'Не удалось подключиться к серверу комнат. Проверьте сеть.';
      _safeNotify();
      return false;
    } finally {
      _joinCompleter = null;
    }
  }

  void _sendJoinRequest(String nickname) {
    _transport?.send(<String, dynamic>{
      'type': 'join_request',
      'senderPeerId': peerId,
      'nickname': nickname,
    });
  }

  void setMaxPlayers(int value) {
    if (!_isHost || _status != MultiplayerStatus.inLobby) return;
    final clamped = value.clamp(2, 4);
    if (_maxPlayers == clamped) return;
    _maxPlayers = clamped;

    // Trim bots first if current slots exceed new maxPlayers
    while (_slots.length > _maxPlayers) {
      final lastBotIdx = _slots.lastIndexWhere((s) => s.isBot);
      if (lastBotIdx != -1) {
        _slots = List<LobbySlot>.of(_slots)..removeAt(lastBotIdx);
      } else {
        final removed = _slots.last;
        _slots = List<LobbySlot>.of(_slots)..removeLast();
        if (removed.peerId != null) {
          _transport?.send(<String, dynamic>{
            'type': 'slot_removed',
            'targetPeerId': removed.peerId,
            'reason': 'Ведущий уменьшил лимит игроков в комнате.',
          });
        }
      }
    }

    _reassignColors();
    _broadcastLobbyState();
    _safeNotify();
  }

  bool addBot() {
    if (!canAddBot) return false;
    final usedNames = _slots.map((s) => s.name).toSet();
    final botName = _botNames.firstWhere(
      (n) => !usedNames.contains(n),
      orElse: () => 'ИИ-купец ${_slots.length}',
    );
    final token = _pickAvailableToken();
    final color = _pickAvailableColor();

    _slots = <LobbySlot>[
      ..._slots,
      LobbySlot(
        slotId: 'slot_${_nextSlotCounter++}',
        name: botName,
        isBot: true,
        isHost: false,
        colorValue: color,
        token: token,
      ),
    ];

    _broadcastLobbyState();
    _safeNotify();
    return true;
  }

  void removeSlot(String slotId) {
    if (!_isHost || _status != MultiplayerStatus.inLobby) return;
    final idx = _slots.indexWhere((s) => s.slotId == slotId);
    if (idx == -1 || _slots[idx].isHost) return;
    final removed = _slots[idx];
    _slots = List<LobbySlot>.of(_slots)..removeAt(idx);
    _reassignColors();

    if (removed.peerId != null) {
      _transport?.send(<String, dynamic>{
        'type': 'slot_removed',
        'targetPeerId': removed.peerId,
        'reason': 'Ведущий освободил место в комнате.',
      });
    }

    _broadcastLobbyState();
    _safeNotify();
  }

  void updateMyToken(TokenKind token) {
    if (_status != MultiplayerStatus.inLobby) return;
    if (_isHost) {
      _applyTokenChange(peerId, token);
      _broadcastLobbyState();
      _safeNotify();
    } else {
      _transport?.send(<String, dynamic>{
        'type': 'update_token',
        'senderPeerId': peerId,
        'token': token.index,
      });
    }
  }

  void updateMyNickname(String newNickname) {
    final cleaned = newNickname.trim();
    if (cleaned.isEmpty || _status != MultiplayerStatus.inLobby) return;
    if (_isHost) {
      final idx = _slots.indexWhere((s) => s.peerId == peerId);
      if (idx != -1) {
        _slots = List<LobbySlot>.of(_slots)
          ..[idx] = _slots[idx].copyWith(name: cleaned);
        _broadcastLobbyState();
        _safeNotify();
      }
    } else {
      _transport?.send(<String, dynamic>{
        'type': 'update_name',
        'senderPeerId': peerId,
        'nickname': cleaned,
      });
    }
  }

  Future<bool> startMatch() async {
    final vm = _attachedViewModel;
    if (!canStartMatch || vm == null || _roomCode == null) return false;

    _lobbyHeartbeatTimer?.cancel();
    _peerToPlayerId.clear();

    final configs = <PlayerConfig>[];
    for (var i = 0; i < _slots.length; i++) {
      final slot = _slots[i];
      final pid = 'p_$i';
      if (slot.peerId != null) {
        _peerToPlayerId[slot.peerId!] = pid;
      }
      configs.add(
        PlayerConfig(
          name: slot.name,
          isBot: slot.isBot,
          colorValue: slot.colorValue,
          token: slot.token,
        ),
      );
    }

    _status = MultiplayerStatus.inMatch;
    final myPlayerId = _peerToPlayerId[peerId] ?? 'p_0';

    // Capture initial snapshot while also wiring ongoing snapshot broadcasts
    await vm.startMultiplayerHostGame(
      configs: configs,
      roomCode: _roomCode!,
      localPlayerId: myPlayerId,
      onBroadcastSnapshot: _broadcastGameSnapshot,
    );

    final initialSnapshot = vm.exportMultiplayerSnapshot();
    _transport?.send(<String, dynamic>{
      'type': 'match_started',
      'senderPeerId': peerId,
      'peerToPlayerId': Map<String, String>.of(_peerToPlayerId),
      'snapshot': initialSnapshot,
    });

    _safeNotify();
    return true;
  }

  void _broadcastGameSnapshot(Map<String, dynamic> snapshot) {
    if (!_isHost || _status != MultiplayerStatus.inMatch) return;
    _transport?.send(<String, dynamic>{
      'type': 'game_snapshot',
      'senderPeerId': peerId,
      'snapshot': snapshot,
    });
  }

  void _sendRemoteActionToHost(RemotePlayerAction action) {
    if (_isHost || _status != MultiplayerStatus.inMatch) return;
    _transport?.send(<String, dynamic>{
      'type': 'player_action',
      'senderPeerId': peerId,
      ...action.toJson(),
    });
  }

  void _onMessageReceived(Map<String, dynamic> msg) {
    final type = msg['type'] as String?;
    final sender = msg['senderPeerId'] as String?;
    if (type == null || sender == peerId) return;

    if (_isHost) {
      _handleMessageOnHost(type, sender, msg);
    } else {
      _handleMessageOnGuest(type, sender, msg);
    }
  }

  void _handleMessageOnHost(
    String type,
    String? sender,
    Map<String, dynamic> msg,
  ) {
    switch (type) {
      case 'join_request':
        if (sender == null) return;
        if (_status == MultiplayerStatus.inMatch) {
          // Allow seamless reconnect if this peer was already in the match!
          final existingPid = _peerToPlayerId[sender];
          final vm = _attachedViewModel;
          if (existingPid != null && vm != null) {
            _transport?.send(<String, dynamic>{
              'type': 'match_started',
              'senderPeerId': peerId,
              'peerToPlayerId': Map<String, String>.of(_peerToPlayerId),
              'snapshot': vm.exportMultiplayerSnapshot(),
            });
          } else {
            _transport?.send(<String, dynamic>{
              'type': 'join_rejected',
              'targetPeerId': sender,
              'reason': 'Партия в этой комнате уже началась.',
            });
          }
          return;
        }

        if (_status != MultiplayerStatus.inLobby) return;

        // Already in slots? Just re-broadcast lobby state
        final existingIdx = _slots.indexWhere((s) => s.peerId == sender);
        if (existingIdx != -1) {
          _broadcastLobbyState();
          return;
        }

        if (_slots.length >= _maxPlayers) {
          _transport?.send(<String, dynamic>{
            'type': 'join_rejected',
            'targetPeerId': sender,
            'reason': 'Комната заполнена ($_maxPlayers/$_maxPlayers).',
          });
          return;
        }

        final rawName = (msg['nickname'] as String?)?.trim() ?? 'Гость';
        final uniqueName = _ensureUniqueName(rawName);
        _slots = <LobbySlot>[
          ..._slots,
          LobbySlot(
            slotId: 'slot_${_nextSlotCounter++}',
            peerId: sender,
            name: uniqueName,
            isBot: false,
            isHost: false,
            colorValue: _pickAvailableColor(),
            token: _pickAvailableToken(),
          ),
        ];
        _broadcastLobbyState();
        _safeNotify();

      case 'update_token':
        if (sender == null || _status != MultiplayerStatus.inLobby) return;
        final tokenIdx = (msg['token'] as int?) ?? 0;
        final tk =
            TokenKind.values[tokenIdx.clamp(0, TokenKind.values.length - 1)];
        _applyTokenChange(sender, tk);
        _broadcastLobbyState();
        _safeNotify();

      case 'update_name':
        if (sender == null || _status != MultiplayerStatus.inLobby) return;
        final newName = (msg['nickname'] as String?)?.trim();
        if (newName == null || newName.isEmpty) return;
        final idx = _slots.indexWhere((s) => s.peerId == sender);
        if (idx != -1) {
          _slots = List<LobbySlot>.of(_slots)
            ..[idx] = _slots[idx].copyWith(name: newName);
          _broadcastLobbyState();
          _safeNotify();
        }

      case 'peer_left':
        if (sender == null) return;
        if (_status == MultiplayerStatus.inLobby) {
          _slots = _slots.where((s) => s.peerId != sender).toList();
          _reassignColors();
          _broadcastLobbyState();
          _safeNotify();
        } else if (_status == MultiplayerStatus.inMatch) {
          final pid = _peerToPlayerId[sender];
          if (pid != null) {
            _attachedViewModel?.convertDisconnectedPlayerToBot(pid);
          }
        }

      case 'player_action':
        if (sender == null || _status != MultiplayerStatus.inMatch) return;
        final pid = _peerToPlayerId[sender];
        if (pid == null) return;
        final action = RemotePlayerAction.fromJson(msg);
        _attachedViewModel?.handleAuthorizedRemoteAction(pid, action);
    }
  }

  void _handleMessageOnGuest(
    String type,
    String? sender,
    Map<String, dynamic> msg,
  ) {
    switch (type) {
      case 'lobby_state':
        final rawSlots = (msg['slots'] as List<dynamic>? ?? <dynamic>[])
            .cast<Map<String, dynamic>>();
        final parsedSlots = rawSlots.map(LobbySlot.fromJson).toList();
        final amInRoom = parsedSlots.any((s) => s.peerId == peerId);
        if (!amInRoom) return;

        _maxPlayers = ((msg['maxPlayers'] as int?) ?? 4).clamp(2, 4);
        _slots = parsedSlots;
        _status = MultiplayerStatus.inLobby;
        if (_joinCompleter != null && !_joinCompleter!.isCompleted) {
          _joinCompleter!.complete(true);
        }
        _safeNotify();

      case 'join_rejected':
        final target = msg['targetPeerId'] as String?;
        if (target != peerId) return;
        _errorMessage =
            (msg['reason'] as String?) ?? 'Вход в комнату отклонён.';
        if (_joinCompleter != null && !_joinCompleter!.isCompleted) {
          _joinCompleter!.complete(false);
        }

      case 'slot_removed':
        final target = msg['targetPeerId'] as String?;
        if (target != peerId) return;
        final reason =
            (msg['reason'] as String?) ?? 'Вы были исключены из комнаты.';
        leaveRoom(silent: true).then((_) {
          _status = MultiplayerStatus.error;
          _errorMessage = reason;
          _safeNotify();
        });

      case 'host_closed':
        final vm = _attachedViewModel;
        leaveRoom(silent: true).then((_) async {
          if (vm != null && vm.phase != TurnPhase.setup) {
            await vm.returnToSetup();
          }
          _status = MultiplayerStatus.error;
          _errorMessage = 'Ведущий закрыл комнату.';
          _safeNotify();
        });

      case 'match_started':
        final rawMap =
            (msg['peerToPlayerId'] as Map<String, dynamic>? ?? <String, dynamic>{});
        final myPid = rawMap[peerId] as String?;
        if (myPid == null) return;
        final snapshot = msg['snapshot'] as Map<String, dynamic>?;
        _status = MultiplayerStatus.inMatch;
        if (_joinCompleter != null && !_joinCompleter!.isCompleted) {
          _joinCompleter!.complete(true);
        }
        _attachedViewModel?.configureMultiplayerClient(
          roomCode: _roomCode ?? '',
          localPlayerId: myPid,
          onSendRemoteAction: _sendRemoteActionToHost,
          initialSnapshot: snapshot,
        );
        _safeNotify();

      case 'game_snapshot':
        if (_status != MultiplayerStatus.inMatch) return;
        final snapshot = msg['snapshot'] as Map<String, dynamic>?;
        if (snapshot != null) {
          _attachedViewModel?.applyMultiplayerSnapshot(snapshot);
        }
    }
  }

  void _applyTokenChange(String targetPeerId, TokenKind desiredToken) {
    final idx = _slots.indexWhere((s) => s.peerId == targetPeerId);
    if (idx == -1) return;
    _slots = List<LobbySlot>.of(_slots)
      ..[idx] = _slots[idx].copyWith(token: desiredToken);
  }

  String _ensureUniqueName(String candidate) {
    final existing = _slots.map((s) => s.name).toSet();
    if (!existing.contains(candidate)) return candidate;
    var suffix = 2;
    while (existing.contains('$candidate $suffix')) {
      suffix++;
    }
    return '$candidate $suffix';
  }

  int _pickAvailableColor() {
    final used = _slots.map((s) => s.colorValue).toSet();
    for (final c in _palette) {
      if (!used.contains(c)) return c;
    }
    return _palette[_slots.length % _palette.length];
  }

  TokenKind _pickAvailableToken() {
    final used = _slots.map((s) => s.token).toSet();
    for (final tk in TokenKind.values) {
      if (!used.contains(tk)) return tk;
    }
    return TokenKind.values[_slots.length % TokenKind.values.length];
  }

  void _reassignColors() {
    _slots = <LobbySlot>[
      for (var i = 0; i < _slots.length; i++)
        _slots[i].copyWith(colorValue: _palette[i % _palette.length]),
    ];
  }

  void _broadcastLobbyState() {
    if (!_isHost || _status != MultiplayerStatus.inLobby) return;
    _transport?.send(<String, dynamic>{
      'type': 'lobby_state',
      'senderPeerId': peerId,
      'maxPlayers': _maxPlayers,
      'slots': _slots.map((s) => s.toJson()).toList(),
    });
  }

  void _startLobbyHeartbeat() {
    _lobbyHeartbeatTimer?.cancel();
    _lobbyHeartbeatTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (_isHost && _status == MultiplayerStatus.inLobby) {
        _broadcastLobbyState();
      }
    });
  }

  Future<void> leaveRoom({bool silent = false}) async {
    _lobbyHeartbeatTimer?.cancel();
    _lobbyHeartbeatTimer = null;

    if (_transport != null && _transport!.isConnected) {
      if (_isHost &&
          (_status == MultiplayerStatus.inLobby ||
              _status == MultiplayerStatus.inMatch)) {
        _transport!.send(<String, dynamic>{
          'type': 'host_closed',
          'senderPeerId': peerId,
        });
      } else if (!_isHost &&
          (_status == MultiplayerStatus.inLobby ||
              _status == MultiplayerStatus.inMatch)) {
        _transport!.send(<String, dynamic>{
          'type': 'peer_left',
          'senderPeerId': peerId,
        });
      }
    }

    await _cleanupTransport();

    _status = MultiplayerStatus.idle;
    _isHost = false;
    _roomCode = null;
    _slots = <LobbySlot>[];
    _peerToPlayerId.clear();
    _errorMessage = null;

    if (!silent) {
      _safeNotify();
    }
  }

  Future<void> _cleanupTransport() async {
    await _transportSub?.cancel();
    _transportSub = null;
    final t = _transport;
    _transport = null;
    if (t != null) {
      await t.disconnect();
      t.dispose();
    }
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _lobbyHeartbeatTimer?.cancel();
    _transportSub?.cancel();
    _transport?.dispose();
    super.dispose();
  }
}
