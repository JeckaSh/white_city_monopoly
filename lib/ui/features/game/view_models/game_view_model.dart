import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../../data/repositories/bely_board_repository.dart';
import '../../../../data/services/game_storage_service.dart';
import '../../../../domain/models/board_tile.dart';
import '../../../../domain/models/chronicle_entry.dart';
import '../../../../domain/models/event_card.dart';
import '../../../../domain/models/multiplayer_models.dart';
import '../../../../domain/models/player.dart';

enum TurnPhase {
  setup,
  waitingForRoll,
  rolling,
  moving,
  awaitingBuyDecision,
  showingEventCard,
  resolvingDebt,
  readyToEndTurn,
  gameOver,
}

class GameViewModel extends ChangeNotifier {
  GameViewModel({
    BelyBoardRepository? boardRepository,
    GameStorageService? storageService,
    Random? random,
    this.enableAnimations = true,
  })  : _boardRepository = boardRepository ?? const BelyBoardRepository(),
        _storageService = storageService ?? GameStorageService(),
        _random = random ?? Random();

  final BelyBoardRepository _boardRepository;
  final GameStorageService _storageService;
  final Random _random;
  final bool enableAnimations;

  List<BoardTile> get tiles => BelyBoardRepository.tiles;

  TurnPhase _phase = TurnPhase.setup;
  TurnPhase get phase => _phase;

  List<Player> _players = <Player>[];
  List<Player> get players => List<Player>.unmodifiable(_players);

  final Map<int, PropertyState> _properties = <int, PropertyState>{};
  Map<int, PropertyState> get properties =>
      Map<int, PropertyState>.unmodifiable(_properties);

  int _currentPlayerIndex = 0;
  int get currentPlayerIndex => _currentPlayerIndex;

  Player? get currentPlayer =>
      _players.isEmpty ? null : _players[_currentPlayerIndex];

  int _die1 = 1;
  int _die2 = 1;
  int get die1 => _die1;
  int get die2 => _die2;
  int get diceTotal => _die1 + _die2;
  bool get isDoubles => _die1 == _die2;

  int _consecutiveDoubles = 0;
  int get consecutiveDoubles => _consecutiveDoubles;

  bool _extraRollGranted = false;
  bool get extraRollGranted => _extraRollGranted;

  int? _selectedTileIndex;
  int? get selectedTileIndex => _selectedTileIndex;

  EventCard? _activeEventCard;
  EventCard? get activeEventCard => _activeEventCard;

  String? _pendingCreditorId;
  String? get pendingCreditorId => _pendingCreditorId;

  Player? _winner;
  Player? get winner => _winner;

  int _turnNumber = 1;
  int get turnNumber => _turnNumber;

  bool _hasSavedSession = false;
  bool get hasSavedSession => _hasSavedSession;

  bool _cameraFollowActive = false;
  bool get cameraFollowActive => _cameraFollowActive;

  bool _isMultiplayer = false;
  bool get isMultiplayer => _isMultiplayer;

  bool _isMultiplayerHost = false;
  bool get isMultiplayerHost => _isMultiplayerHost;

  String? _roomCode;
  String? get roomCode => _roomCode;

  String? _localPlayerId;
  String? get localPlayerId => _localPlayerId;

  Player? get localPlayer => playerById(_localPlayerId);

  /// True when the human sitting at this device is allowed to control the active turn.
  bool get canControlCurrentTurn {
    final actor = currentPlayer;
    if (actor == null || actor.isBot || actor.isBankrupt) return false;
    if (!_isMultiplayer) return true;
    return actor.id == _localPlayerId;
  }

  void Function(Map<String, dynamic> snapshot)? _onBroadcastSnapshot;
  void Function(RemotePlayerAction action)? _onSendRemoteAction;
  int _snapshotSeq = 0;
  int _lastAppliedSnapshotSeq = -1;

  final List<ChronicleEntry> _chronicle = <ChronicleEntry>[];
  List<ChronicleEntry> get chronicle =>
      List<ChronicleEntry>.unmodifiable(_chronicle);

  final List<EventCard> _chanceDeck = <EventCard>[];
  final List<EventCard> _chestDeck = <EventCard>[];

  int _sessionGeneration = 0;
  bool _disposed = false;

  Future<void> initialize() async {
    _hasSavedSession = await _storageService.hasSavedGame();
    _safeNotify();
  }

  void toggleCameraFollow() {
    _cameraFollowActive = !_cameraFollowActive;
    _safeNotify();
  }

  void selectTile(int? tileIndex) {
    _selectedTileIndex = tileIndex;
    _safeNotify();
  }

  PropertyState propertyStateOf(int tileIndex) {
    return _properties[tileIndex] ?? PropertyState(tileIndex: tileIndex);
  }

  Player? playerById(String? id) {
    if (id == null) return null;
    for (final player in _players) {
      if (player.id == id) return player;
    }
    return null;
  }

  List<BoardTile> ownedPropertiesOf(String playerId) {
    return tiles
        .where((tile) => propertyStateOf(tile.index).ownerId == playerId)
        .toList(growable: false);
  }

  int calculateNetWorth(String playerId) {
    final player = playerById(playerId);
    if (player == null) return 0;
    var total = player.cash;
    for (final tile in tiles) {
      if (!tile.isPurchasable) continue;
      final state = propertyStateOf(tile.index);
      if (state.ownerId == playerId) {
        total += state.isMortgaged ? tile.mortgageValue : tile.price;
        total += state.level * tile.houseCost;
      }
    }
    return total;
  }

  int calculateMaxLiquidatableCash(String playerId) {
    final player = playerById(playerId);
    if (player == null) return 0;
    var total = player.cash;
    for (final tile in tiles) {
      if (!tile.isPurchasable) continue;
      final state = propertyStateOf(tile.index);
      if (state.ownerId == playerId) {
        total += state.level * (tile.houseCost ~/ 2);
        if (!state.isMortgaged) {
          total += tile.mortgageValue;
        }
      }
    }
    return total;
  }

  Future<void> startNewGame(List<PlayerConfig> configs) async {
    _clearMultiplayerBindings();
    _sessionGeneration++;
    _players = <Player>[
      for (var i = 0; i < configs.length; i++)
        Player(
          id: 'p_$i',
          name: configs[i].name.trim().isEmpty
              ? 'Игрок ${i + 1}'
              : configs[i].name.trim(),
          isBot: configs[i].isBot,
          colorValue: configs[i].colorValue,
          token: configs[i].token,
          cash: 1500,
          position: 0,
        ),
    ];

    _properties.clear();
    for (final tile in tiles) {
      if (tile.isPurchasable) {
        _properties[tile.index] = PropertyState(tileIndex: tile.index);
      }
    }

    _chanceDeck
      ..clear()
      ..addAll(BelyBoardRepository.chanceCards)
      ..shuffle(_random);
    _chestDeck
      ..clear()
      ..addAll(BelyBoardRepository.chestCards)
      ..shuffle(_random);

    _currentPlayerIndex = 0;
    _die1 = 1;
    _die2 = 1;
    _consecutiveDoubles = 0;
    _extraRollGranted = false;
    _activeEventCard = null;
    _pendingCreditorId = null;
    _winner = null;
    _selectedTileIndex = 0;
    _turnNumber = 1;
    _chronicle.clear();
    _recordEvent(
      category: ChronicleCategory.system,
      title: 'Начало партии в городе Белый',
      details:
          'Участников: ${_players.length}. Каждый начинает у «Въезда в Белый» со стартовым капиталом 1500 ₽. Первым ходит ${_players.first.name}.',
      tileIndex: 0,
    );
    _phase = TurnPhase.waitingForRoll;

    await _persistState();
    _safeNotify();
    _scheduleBotIfNeeded();
  }

  Future<bool> resumeSavedGame() async {
    _clearMultiplayerBindings();
    final data = await _storageService.loadSavedGame();
    if (data == null) return false;
    try {
      _sessionGeneration++;
      final rawPlayers = (data['players'] as List<dynamic>? ?? <dynamic>[])
          .cast<Map<String, dynamic>>();
      final rawProps = (data['properties'] as List<dynamic>? ?? <dynamic>[])
          .cast<Map<String, dynamic>>();

      if (rawPlayers.length < 2) return false;

      _players = rawPlayers.map(Player.fromJson).toList();
      _properties.clear();
      for (final tile in tiles) {
        if (tile.isPurchasable) {
          _properties[tile.index] = PropertyState(tileIndex: tile.index);
        }
      }
      for (final item in rawProps) {
        final state = PropertyState.fromJson(item);
        _properties[state.tileIndex] = state;
      }

      _chanceDeck
        ..clear()
        ..addAll(BelyBoardRepository.chanceCards)
        ..shuffle(_random);
      _chestDeck
        ..clear()
        ..addAll(BelyBoardRepository.chestCards)
        ..shuffle(_random);

      _currentPlayerIndex = ((data['currentPlayerIndex'] as int?) ?? 0)
          .clamp(0, _players.length - 1);
      _die1 = (data['die1'] as int?) ?? 1;
      _die2 = (data['die2'] as int?) ?? 1;
      _turnNumber = (data['turnNumber'] as int?) ?? 1;
      _consecutiveDoubles = 0;
      _extraRollGranted = false;
      _activeEventCard = null;
      _pendingCreditorId = null;
      _winner = null;
      _selectedTileIndex = currentPlayer?.position ?? 0;

      _chronicle.clear();
      final rawChronicle = data['chronicle'] as List<dynamic>?;
      if (rawChronicle != null && rawChronicle.isNotEmpty) {
        for (final item in rawChronicle) {
          if (item is Map<String, dynamic>) {
            _chronicle.add(ChronicleEntry.fromJson(item));
          }
        }
      }
      if (_chronicle.isEmpty) {
        _recordEvent(
          category: ChronicleCategory.system,
          title: 'Партия продолжена',
          details:
              'Сохранённая игра загружена. Сейчас ход участника ${currentPlayer?.name ?? ""}.',
          tileIndex: _selectedTileIndex,
        );
      }

      final savedPhaseIndex = (data['phase'] as int?) ?? 1;
      final restoredPhase = TurnPhase
          .values[savedPhaseIndex.clamp(0, TurnPhase.values.length - 1)];
      _phase = (restoredPhase == TurnPhase.rolling ||
              restoredPhase == TurnPhase.moving ||
              restoredPhase == TurnPhase.showingEventCard ||
              restoredPhase == TurnPhase.setup ||
              restoredPhase == TurnPhase.gameOver)
          ? TurnPhase.waitingForRoll
          : restoredPhase;

      _safeNotify();
      _scheduleBotIfNeeded();
      return true;
    } catch (_) {
      await _storageService.clearSavedGame();
      _hasSavedSession = false;
      _safeNotify();
      return false;
    }
  }

  Future<void> returnToSetup() async {
    _clearMultiplayerBindings();
    _sessionGeneration++;
    _phase = TurnPhase.setup;
    _activeEventCard = null;
    _hasSavedSession = await _storageService.hasSavedGame();
    _safeNotify();
  }

  void _clearMultiplayerBindings() {
    _isMultiplayer = false;
    _isMultiplayerHost = false;
    _roomCode = null;
    _localPlayerId = null;
    _onBroadcastSnapshot = null;
    _onSendRemoteAction = null;
    _snapshotSeq = 0;
    _lastAppliedSnapshotSeq = -1;
  }

  Future<void> startMultiplayerHostGame({
    required List<PlayerConfig> configs,
    required String roomCode,
    required String localPlayerId,
    required void Function(Map<String, dynamic> snapshot) onBroadcastSnapshot,
  }) async {
    _sessionGeneration++;
    _isMultiplayer = true;
    _isMultiplayerHost = true;
    _roomCode = roomCode;
    _localPlayerId = localPlayerId;
    _onBroadcastSnapshot = onBroadcastSnapshot;
    _onSendRemoteAction = null;
    _snapshotSeq = 0;
    _lastAppliedSnapshotSeq = -1;

    _players = <Player>[
      for (var i = 0; i < configs.length; i++)
        Player(
          id: 'p_$i',
          name: configs[i].name.trim().isEmpty
              ? 'Игрок ${i + 1}'
              : configs[i].name.trim(),
          isBot: configs[i].isBot,
          colorValue: configs[i].colorValue,
          token: configs[i].token,
          cash: 1500,
          position: 0,
        ),
    ];

    _properties.clear();
    for (final tile in tiles) {
      if (tile.isPurchasable) {
        _properties[tile.index] = PropertyState(tileIndex: tile.index);
      }
    }

    _chanceDeck
      ..clear()
      ..addAll(BelyBoardRepository.chanceCards)
      ..shuffle(_random);
    _chestDeck
      ..clear()
      ..addAll(BelyBoardRepository.chestCards)
      ..shuffle(_random);

    _currentPlayerIndex = 0;
    _die1 = 1;
    _die2 = 1;
    _consecutiveDoubles = 0;
    _extraRollGranted = false;
    _activeEventCard = null;
    _pendingCreditorId = null;
    _winner = null;
    _selectedTileIndex = 0;
    _turnNumber = 1;
    _chronicle.clear();
    _recordEvent(
      category: ChronicleCategory.system,
      title: 'Сетевая партия открыта (комната $roomCode)',
      details:
          'Участников: ${_players.length}. Стартовый капитал 1500 ₽. Первым ходит ${_players.first.name}.',
      tileIndex: 0,
    );
    _phase = TurnPhase.waitingForRoll;

    _safeNotify();
    _scheduleBotIfNeeded();
  }

  void configureMultiplayerClient({
    required String roomCode,
    required String localPlayerId,
    required void Function(RemotePlayerAction action) onSendRemoteAction,
    Map<String, dynamic>? initialSnapshot,
  }) {
    _sessionGeneration++;
    _isMultiplayer = true;
    _isMultiplayerHost = false;
    _roomCode = roomCode;
    _localPlayerId = localPlayerId;
    _onBroadcastSnapshot = null;
    _onSendRemoteAction = onSendRemoteAction;
    _lastAppliedSnapshotSeq = -1;
    if (initialSnapshot != null) {
      applyMultiplayerSnapshot(initialSnapshot);
    }
  }

  Map<String, dynamic> exportMultiplayerSnapshot() {
    _snapshotSeq++;
    return <String, dynamic>{
      'seq': _snapshotSeq,
      'players': _players.map((p) => p.toJson()).toList(),
      'properties': _properties.values.map((p) => p.toJson()).toList(),
      'currentPlayerIndex': _currentPlayerIndex,
      'die1': _die1,
      'die2': _die2,
      'consecutiveDoubles': _consecutiveDoubles,
      'extraRollGranted': _extraRollGranted,
      'activeEventCardId': _activeEventCard?.id,
      'pendingCreditorId': _pendingCreditorId,
      'winnerId': _winner?.id,
      'turnNumber': _turnNumber,
      'phase': _phase.index,
      'chronicle': _chronicle.take(45).map((e) => e.toJson()).toList(),
    };
  }

  void applyMultiplayerSnapshot(Map<String, dynamic> snapshot) {
    if (!_isMultiplayer || _isMultiplayerHost) return;
    final seq = (snapshot['seq'] as int?) ?? 0;
    if (seq < _lastAppliedSnapshotSeq) return;
    _lastAppliedSnapshotSeq = seq;

    final prevActivePos = currentPlayer?.position;

    final rawPlayers = (snapshot['players'] as List<dynamic>? ?? <dynamic>[])
        .cast<Map<String, dynamic>>();
    final rawProps = (snapshot['properties'] as List<dynamic>? ?? <dynamic>[])
        .cast<Map<String, dynamic>>();

    _players = rawPlayers.map(Player.fromJson).toList();
    _properties.clear();
    for (final tile in tiles) {
      if (tile.isPurchasable) {
        _properties[tile.index] = PropertyState(tileIndex: tile.index);
      }
    }
    for (final item in rawProps) {
      final state = PropertyState.fromJson(item);
      _properties[state.tileIndex] = state;
    }

    _currentPlayerIndex = ((snapshot['currentPlayerIndex'] as int?) ?? 0)
        .clamp(0, max(0, _players.length - 1));
    _die1 = (snapshot['die1'] as int?) ?? 1;
    _die2 = (snapshot['die2'] as int?) ?? 1;
    _consecutiveDoubles = (snapshot['consecutiveDoubles'] as int?) ?? 0;
    _extraRollGranted = (snapshot['extraRollGranted'] as bool?) ?? false;
    _pendingCreditorId = snapshot['pendingCreditorId'] as String?;
    _turnNumber = (snapshot['turnNumber'] as int?) ?? 1;

    final phaseIdx = (snapshot['phase'] as int?) ?? 1;
    _phase = TurnPhase.values[phaseIdx.clamp(0, TurnPhase.values.length - 1)];

    final cardId = snapshot['activeEventCardId'] as String?;
    _activeEventCard = _findCardById(cardId);

    final winnerId = snapshot['winnerId'] as String?;
    _winner = playerById(winnerId);

    _chronicle.clear();
    final rawChronicle = snapshot['chronicle'] as List<dynamic>? ?? <dynamic>[];
    for (final item in rawChronicle) {
      if (item is Map<String, dynamic>) {
        _chronicle.add(ChronicleEntry.fromJson(item));
      }
    }

    final newActivePos = currentPlayer?.position;
    if (_selectedTileIndex == null || prevActivePos != newActivePos) {
      _selectedTileIndex = newActivePos ?? 0;
    }

    if (!_disposed) {
      notifyListeners();
    }
  }

  EventCard? _findCardById(String? id) {
    if (id == null) return null;
    for (final c in BelyBoardRepository.chanceCards) {
      if (c.id == id) return c;
    }
    for (final c in BelyBoardRepository.chestCards) {
      if (c.id == id) return c;
    }
    return null;
  }

  Future<void> handleAuthorizedRemoteAction(
    String playerId,
    RemotePlayerAction action,
  ) async {
    if (!_isMultiplayer || !_isMultiplayerHost) return;
    if (currentPlayer?.id != playerId) return;

    switch (action.type) {
      case 'roll':
        await rollDiceAndMove();
      case 'buy':
        buyCurrentProperty();
      case 'skip_buy':
        skipBuyingProperty();
      case 'resolve_card':
        await resolveActiveEventCard();
      case 'end_turn':
        endTurn();
      case 'build':
        if (action.tileIndex != null) buildStructure(action.tileIndex!);
      case 'sell_building':
        if (action.tileIndex != null) sellStructure(action.tileIndex!);
      case 'mortgage':
        if (action.tileIndex != null) mortgageProperty(action.tileIndex!);
      case 'unmortgage':
        if (action.tileIndex != null) unmortgageProperty(action.tileIndex!);
      case 'pay_jail_fine':
        payJailFine();
      case 'use_jail_card':
        useJailFreeCard();
      case 'auto_liquidate':
        autoLiquidateToCoverDebt();
      case 'bankrupt':
        declareBankruptcy();
    }
  }

  void convertDisconnectedPlayerToBot(String playerId) {
    if (!_isMultiplayer || !_isMultiplayerHost) return;
    final p = playerById(playerId);
    if (p == null || p.isBot || p.isBankrupt) return;
    final idx = _players.indexWhere((pl) => pl.id == playerId);
    if (idx == -1) return;

    final asBot = Player(
      id: p.id,
      name: '${p.name} (ИИ)',
      isBot: true,
      colorValue: p.colorValue,
      token: p.token,
      cash: p.cash,
      position: p.position,
      inJail: p.inJail,
      jailTurns: p.jailTurns,
      jailFreeCards: p.jailFreeCards,
      isBankrupt: p.isBankrupt,
    );
    _players = List<Player>.of(_players)..[idx] = asBot;
    _recordEvent(
      actor: asBot,
      category: ChronicleCategory.system,
      title: '${p.name} отключился — играет ИИ',
      details: 'Управление владениями участника передано ИИ-купцу.',
      balanceAfter: asBot.cash,
    );
    _safeNotify();
    if (currentPlayer?.id == playerId) {
      if (_phase == TurnPhase.waitingForRoll) {
        _scheduleBotIfNeeded();
      } else if (_phase == TurnPhase.awaitingBuyDecision) {
        _executeBotBuyDecision(asBot, tiles[asBot.position]);
      } else if (_phase == TurnPhase.showingEventCard) {
        resolveActiveEventCard();
      } else if (_phase == TurnPhase.resolvingDebt) {
        _enterDebtOrBankruptcy();
      } else if (_phase == TurnPhase.readyToEndTurn) {
        _scheduleBotEndTurn();
      }
    }
  }

  bool ownsFullDistrict(String playerId, DistrictGroup group) {
    final groupTiles = _boardRepository.tilesInGroup(group);
    return groupTiles.every(
      (tile) => propertyStateOf(tile.index).ownerId == playerId,
    );
  }

  bool districtHasNoMortgages(DistrictGroup group) {
    final groupTiles = _boardRepository.tilesInGroup(group);
    return groupTiles.every((tile) => !propertyStateOf(tile.index).isMortgaged);
  }

  int calculateRent(int tileIndex, {int? diceRoll}) {
    final tile = tiles[tileIndex];
    if (!tile.isPurchasable) return 0;
    final state = propertyStateOf(tileIndex);
    final ownerId = state.ownerId;
    if (ownerId == null || state.isMortgaged) return 0;

    switch (tile.type) {
      case TileType.street:
        if (state.level > 0) {
          return tile.rents[state.level.clamp(0, tile.rents.length - 1)];
        }
        final baseRent = tile.rents.first;
        final group = tile.group;
        if (group != null &&
            ownsFullDistrict(ownerId, group) &&
            districtHasNoMortgages(group)) {
          return baseRent * 2;
        }
        return baseRent;

      case TileType.transport:
        final ownedCount = tiles
            .where(
              (t) =>
                  t.type == TileType.transport &&
                  propertyStateOf(t.index).ownerId == ownerId &&
                  !propertyStateOf(t.index).isMortgaged,
            )
            .length;
        if (ownedCount <= 0) return 0;
        return 25 * (1 << (ownedCount - 1));

      case TileType.utility:
        final ownedCount = tiles
            .where(
              (t) =>
                  t.type == TileType.utility &&
                  propertyStateOf(t.index).ownerId == ownerId &&
                  !propertyStateOf(t.index).isMortgaged,
            )
            .length;
        final roll = diceRoll ?? diceTotal;
        if (ownedCount >= 2) return roll * 10;
        if (ownedCount == 1) return roll * 4;
        return 0;

      default:
        return 0;
    }
  }

  String describeRentCalculation(int tileIndex, {int? diceRoll}) {
    final tile = tiles[tileIndex];
    final state = propertyStateOf(tileIndex);
    final ownerId = state.ownerId;
    if (ownerId == null) return 'Объект свободен.';
    if (state.isMortgaged) return 'Объект в залоге — рента не взимается.';

    final rent = calculateRent(tileIndex, diceRoll: diceRoll);
    switch (tile.type) {
      case TileType.street:
        if (state.level >= 5) {
          return 'Возведён Гостиный двор ★ — ставка ренты $rent ₽.';
        }
        if (state.level > 0) {
          return 'Построено усадеб: ${state.level} — ставка ренты $rent ₽.';
        }
        final group = tile.group;
        if (group != null &&
            ownsFullDistrict(ownerId, group) &&
            districtHasNoMortgages(group)) {
          return 'Владелец собрал весь квартал «${group.title}» — базовая рента удвоена (${tile.rents.first} ₽ × 2 = $rent ₽).';
        }
        return 'Базовая рента участка без построек ($rent ₽).';

      case TileType.transport:
        final ownedCount = tiles
            .where(
              (t) =>
                  t.type == TileType.transport &&
                  propertyStateOf(t.index).ownerId == ownerId &&
                  !propertyStateOf(t.index).isMortgaged,
            )
            .length;
        return 'У владельца $ownedCount из 4 транспортных узлов города — тариф $rent ₽.';

      case TileType.utility:
        final ownedCount = tiles
            .where(
              (t) =>
                  t.type == TileType.utility &&
                  propertyStateOf(t.index).ownerId == ownerId &&
                  !propertyStateOf(t.index).isMortgaged,
            )
            .length;
        final mult = ownedCount >= 2 ? 10 : 4;
        final roll = diceRoll ?? diceTotal;
        return 'У владельца $ownedCount из 2 предприятий — тариф $mult× от суммы кубиков ($roll × $mult = $rent ₽).';

      default:
        return '';
    }
  }

  bool canBuildOn(int tileIndex, [String? forPlayerId]) {
    final actorId = forPlayerId ?? currentPlayer?.id;
    if (actorId == null) return false;
    final actor = playerById(actorId);
    if (actor == null || actor.isBankrupt) return false;

    final tile = tiles[tileIndex];
    if (tile.type != TileType.street || tile.group == null) return false;
    final state = propertyStateOf(tileIndex);
    if (state.ownerId != actorId || state.isMortgaged || state.level >= 5) {
      return false;
    }
    if (actor.cash < tile.houseCost) return false;

    final group = tile.group!;
    if (!ownsFullDistrict(actorId, group) || !districtHasNoMortgages(group)) {
      return false;
    }

    final groupStates = _boardRepository
        .tilesInGroup(group)
        .map((t) => propertyStateOf(t.index).level);
    final minLevel = groupStates.reduce(min);
    return state.level <= minLevel;
  }

  bool canSellBuildingOn(int tileIndex, [String? forPlayerId]) {
    final actorId = forPlayerId ?? currentPlayer?.id;
    if (actorId == null) return false;
    final tile = tiles[tileIndex];
    if (tile.type != TileType.street || tile.group == null) return false;
    final state = propertyStateOf(tileIndex);
    if (state.ownerId != actorId || state.level <= 0) return false;

    final groupStates = _boardRepository
        .tilesInGroup(tile.group!)
        .map((t) => propertyStateOf(t.index).level);
    final maxLevel = groupStates.reduce(max);
    return state.level >= maxLevel;
  }

  bool canMortgage(int tileIndex, [String? forPlayerId]) {
    final actorId = forPlayerId ?? currentPlayer?.id;
    if (actorId == null) return false;
    final tile = tiles[tileIndex];
    if (!tile.isPurchasable) return false;
    final state = propertyStateOf(tileIndex);
    if (state.ownerId != actorId || state.isMortgaged || state.level > 0) {
      return false;
    }
    if (tile.group != null) {
      final anyBuildings = _boardRepository
          .tilesInGroup(tile.group!)
          .any((t) => propertyStateOf(t.index).level > 0);
      if (anyBuildings) return false;
    }
    return true;
  }

  bool canUnmortgage(int tileIndex, [String? forPlayerId]) {
    final actorId = forPlayerId ?? currentPlayer?.id;
    if (actorId == null) return false;
    final actor = playerById(actorId);
    if (actor == null) return false;
    final tile = tiles[tileIndex];
    if (!tile.isPurchasable) return false;
    final state = propertyStateOf(tileIndex);
    return state.ownerId == actorId &&
        state.isMortgaged &&
        actor.cash >= tile.unmortgageCost;
  }

  bool buildStructure(int tileIndex) {
    if (_isMultiplayer && !_isMultiplayerHost) {
      if (!canControlCurrentTurn) return false;
      _onSendRemoteAction?.call(
        RemotePlayerAction(type: 'build', tileIndex: tileIndex),
      );
      return true;
    }
    final actor = currentPlayer;
    if (actor == null || !canBuildOn(tileIndex, actor.id)) return false;
    final tile = tiles[tileIndex];
    final state = propertyStateOf(tileIndex);
    final nextLevel = state.level + 1;
    final updatedActor = actor.copyWith(cash: actor.cash - tile.houseCost);

    _updatePlayer(updatedActor);
    _properties[tileIndex] = state.copyWith(level: nextLevel);

    final newRent = calculateRent(tileIndex);
    final label = nextLevel == 5 ? 'Гостиный двор ★' : 'усадьба №$nextLevel';
    _recordEvent(
      actor: updatedActor,
      category: ChronicleCategory.building,
      title: 'Постройка: $label на «${tile.shortName}»',
      details:
          'Квартал «${tile.group?.title ?? ""}». Теперь рента за посещение «${tile.name}» выросла до $newRent ₽.',
      amountBadge: '-${tile.houseCost} ₽',
      isPositiveAmount: false,
      balanceAfter: updatedActor.cash,
      tileIndex: tileIndex,
    );
    _persistState();
    _safeNotify();
    return true;
  }

  bool sellStructure(int tileIndex) {
    if (_isMultiplayer && !_isMultiplayerHost) {
      if (!canControlCurrentTurn) return false;
      _onSendRemoteAction?.call(
        RemotePlayerAction(type: 'sell_building', tileIndex: tileIndex),
      );
      return true;
    }
    final actor = currentPlayer;
    if (actor == null || !canSellBuildingOn(tileIndex, actor.id)) return false;
    final tile = tiles[tileIndex];
    final state = propertyStateOf(tileIndex);
    final refund = tile.houseCost ~/ 2;
    final updatedActor = actor.copyWith(cash: actor.cash + refund);

    _updatePlayer(updatedActor);
    _properties[tileIndex] = state.copyWith(level: state.level - 1);
    final newRent = calculateRent(tileIndex);

    _recordEvent(
      actor: updatedActor,
      category: ChronicleCategory.building,
      title: 'Продажа постройки: «${tile.shortName}»',
      details:
          'Возвращено 50% стоимости постройки (+$refund ₽). Текущая рента объекта: $newRent ₽.',
      amountBadge: '+$refund ₽',
      isPositiveAmount: true,
      balanceAfter: updatedActor.cash,
      tileIndex: tileIndex,
    );
    _checkDebtClearedIfResolving();
    _persistState();
    _safeNotify();
    return true;
  }

  bool mortgageProperty(int tileIndex) {
    if (_isMultiplayer && !_isMultiplayerHost) {
      if (!canControlCurrentTurn) return false;
      _onSendRemoteAction?.call(
        RemotePlayerAction(type: 'mortgage', tileIndex: tileIndex),
      );
      return true;
    }
    final actor = currentPlayer;
    if (actor == null || !canMortgage(tileIndex, actor.id)) return false;
    final tile = tiles[tileIndex];
    final state = propertyStateOf(tileIndex);
    final updatedActor = actor.copyWith(cash: actor.cash + tile.mortgageValue);

    _updatePlayer(updatedActor);
    _properties[tileIndex] = state.copyWith(isMortgaged: true);

    _recordEvent(
      actor: updatedActor,
      category: ChronicleCategory.purchase,
      title: 'Передача в залог: «${tile.shortName}»',
      details:
          'Получено ${tile.mortgageValue} ₽ от городской казны. Пока объект в залоге, рента с него не взимается (выкуп: ${tile.unmortgageCost} ₽).',
      amountBadge: '+${tile.mortgageValue} ₽',
      isPositiveAmount: true,
      balanceAfter: updatedActor.cash,
      tileIndex: tileIndex,
    );
    _checkDebtClearedIfResolving();
    _persistState();
    _safeNotify();
    return true;
  }

  bool unmortgageProperty(int tileIndex) {
    if (_isMultiplayer && !_isMultiplayerHost) {
      if (!canControlCurrentTurn) return false;
      _onSendRemoteAction?.call(
        RemotePlayerAction(type: 'unmortgage', tileIndex: tileIndex),
      );
      return true;
    }
    final actor = currentPlayer;
    if (actor == null || !canUnmortgage(tileIndex, actor.id)) return false;
    final tile = tiles[tileIndex];
    final state = propertyStateOf(tileIndex);
    final updatedActor = actor.copyWith(cash: actor.cash - tile.unmortgageCost);

    _updatePlayer(updatedActor);
    _properties[tileIndex] = state.copyWith(isMortgaged: false);
    final activeRent = calculateRent(tileIndex);

    _recordEvent(
      actor: updatedActor,
      category: ChronicleCategory.purchase,
      title: 'Выкуп из залога: «${tile.shortName}»',
      details:
          'Оплачен залог с комиссией 10% (${tile.unmortgageCost} ₽). Объект снова приносит ренту ($activeRent ₽).',
      amountBadge: '-${tile.unmortgageCost} ₽',
      isPositiveAmount: false,
      balanceAfter: updatedActor.cash,
      tileIndex: tileIndex,
    );
    _persistState();
    _safeNotify();
    return true;
  }

  bool payJailFine() {
    if (_isMultiplayer && !_isMultiplayerHost) {
      if (!canControlCurrentTurn) return false;
      _onSendRemoteAction?.call(
        const RemotePlayerAction(type: 'pay_jail_fine'),
      );
      return true;
    }
    final actor = currentPlayer;
    if (actor == null ||
        !actor.inJail ||
        _phase != TurnPhase.waitingForRoll ||
        actor.cash < 50) {
      return false;
    }
    final updatedActor = actor.copyWith(
      cash: actor.cash - 50,
      inJail: false,
      jailTurns: 0,
    );
    _updatePlayer(updatedActor);
    _recordEvent(
      actor: updatedActor,
      category: ChronicleCategory.jail,
      title: 'Выход с Гауптвахты под залог',
      details:
          'Оплачен судебный залог 50 ₽ перед броском кубиков. Теперь участник может свободно продолжать путь.',
      amountBadge: '-50 ₽',
      isPositiveAmount: false,
      balanceAfter: updatedActor.cash,
      tileIndex: 10,
    );
    _persistState();
    _safeNotify();
    return true;
  }

  bool useJailFreeCard() {
    if (_isMultiplayer && !_isMultiplayerHost) {
      if (!canControlCurrentTurn) return false;
      _onSendRemoteAction?.call(
        const RemotePlayerAction(type: 'use_jail_card'),
      );
      return true;
    }
    final actor = currentPlayer;
    if (actor == null ||
        !actor.inJail ||
        _phase != TurnPhase.waitingForRoll ||
        actor.jailFreeCards <= 0) {
      return false;
    }
    final updatedActor = actor.copyWith(
      inJail: false,
      jailTurns: 0,
      jailFreeCards: actor.jailFreeCards - 1,
    );
    _updatePlayer(updatedActor);
    _recordEvent(
      actor: updatedActor,
      category: ChronicleCategory.jail,
      title: 'Предъявлена охранная грамота',
      details:
          'Использована грамота освобождения с Уездной гауптвахты (осталось грамот: ${updatedActor.jailFreeCards}).',
      balanceAfter: updatedActor.cash,
      tileIndex: 10,
    );
    _persistState();
    _safeNotify();
    return true;
  }

  Future<void> rollDiceAndMove({int? forcedDie1, int? forcedDie2}) async {
    if (_isMultiplayer && !_isMultiplayerHost) {
      if (!canControlCurrentTurn) return;
      _onSendRemoteAction?.call(const RemotePlayerAction(type: 'roll'));
      return;
    }
    final actor = currentPlayer;
    if (actor == null || _phase != TurnPhase.waitingForRoll) return;
    final gen = _sessionGeneration;

    _phase = TurnPhase.rolling;
    _extraRollGranted = false;
    _safeNotify();

    if (enableAnimations) {
      for (var i = 0; i < 6; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 85));
        if (!_isValidSession(gen)) return;
        _die1 = _random.nextInt(6) + 1;
        _die2 = _random.nextInt(6) + 1;
        _safeNotify();
      }
    }

    _die1 = forcedDie1 ?? (_random.nextInt(6) + 1);
    _die2 = forcedDie2 ?? (_random.nextInt(6) + 1);
    _safeNotify();

    if (enableAnimations) {
      // Brief readable pause after dice settle before token begins moving
      await Future<void>.delayed(const Duration(milliseconds: 280));
      if (!_isValidSession(gen)) return;
    }

    if (actor.inJail) {
      await _handleJailRoll(actor, gen);
      return;
    }

    final startTile = tiles[actor.position];
    final targetIndex = (actor.position + diceTotal) % 40;
    final targetTile = tiles[targetIndex];

    if (isDoubles) {
      _consecutiveDoubles++;
      if (_consecutiveDoubles >= 3) {
        _sendToJail(actor);
        _recordEvent(
          actor: currentPlayer!,
          category: ChronicleCategory.jail,
          title: '3 дубля подряд ($_die1:$_die2) — на Гауптвахту!',
          details:
              'Выпал третий дубль за один ход. По правилам превышения скорости обоз немедленно отправляется на Уездную гауптвахту.',
          balanceAfter: currentPlayer!.cash,
          tileIndex: 10,
        );
        _finishPostLandingPhase();
        return;
      }
      _extraRollGranted = true;
      _recordEvent(
        actor: actor,
        category: ChronicleCategory.move,
        title: 'Дубль $_die1:$_die2 ($diceTotal) → «${targetTile.shortName}»',
        details:
            'Бросок $_die1 + $_die2 = $diceTotal. Переход с «${startTile.shortName}» на «${targetTile.name}». За дубль положен повторный бросок!',
        tileIndex: targetIndex,
      );
    } else {
      _consecutiveDoubles = 0;
      _recordEvent(
        actor: actor,
        category: ChronicleCategory.move,
        title: 'Бросок $_die1 + $_die2 = $diceTotal → «${targetTile.shortName}»',
        details:
            'Перемещение на $diceTotal ${_pluralCells(diceTotal)}: «${startTile.shortName}» → «${targetTile.name}».',
        tileIndex: targetIndex,
      );
    }

    await _moveSteps(diceTotal, gen);
  }

  Future<void> _handleJailRoll(Player actor, int gen) async {
    if (isDoubles) {
      final freed = actor.copyWith(inJail: false, jailTurns: 0);
      _updatePlayer(freed);
      _consecutiveDoubles = 0;
      _extraRollGranted = false;
      final dest = tiles[(freed.position + diceTotal) % 40];
      _recordEvent(
        actor: freed,
        category: ChronicleCategory.jail,
        title: 'Освобождение по дублю $_die1:$_die2!',
        details:
            'Выпал дубль ($_die1 + $_die2 = $diceTotal) — выход с Гауптвахты без штрафа и переход на «${dest.name}».',
        balanceAfter: freed.cash,
        tileIndex: dest.index,
      );
      await _moveSteps(diceTotal, gen);
      return;
    }

    final nextTurns = actor.jailTurns + 1;
    if (nextTurns >= 3) {
      final updated = actor.copyWith(
        cash: actor.cash - 50,
        inJail: false,
        jailTurns: 0,
      );
      _updatePlayer(updated);
      final dest = tiles[(updated.position + diceTotal) % 40];
      _recordEvent(
        actor: updated,
        category: ChronicleCategory.jail,
        title: '3-й ход на Гауптвахте: залог и выход',
        details:
            'Дубль не выпал ($_die1:$_die2). По истечении 3 ходов удержан обязательный залог 50 ₽, переход на $diceTotal кл. → «${dest.name}».',
        amountBadge: '-50 ₽',
        isPositiveAmount: false,
        balanceAfter: updated.cash,
        tileIndex: dest.index,
      );
      if (currentPlayer!.cash < 0) {
        _pendingCreditorId = null;
        _enterDebtOrBankruptcy();
        return;
      }
      await _moveSteps(diceTotal, gen);
      return;
    }

    final updated = actor.copyWith(jailTurns: nextTurns);
    _updatePlayer(updated);
    _recordEvent(
      actor: updated,
      category: ChronicleCategory.jail,
      title: 'Остаётся на Гауптвахте (ход $nextTurns из 3)',
      details:
          'Выпало $_die1 и $_die2 (для бесплатного выхода нужен дубль). На следующем ходу можно снова бросать или внести залог 50 ₽.',
      balanceAfter: updated.cash,
      tileIndex: 10,
    );
    _extraRollGranted = false;
    _finishPostLandingPhase();
  }

  Future<void> _moveSteps(
    int steps,
    int gen, {
    int stepDelayMs = 365,
  }) async {
    _phase = TurnPhase.moving;
    _safeNotify();

    final count = steps.abs();
    final direction = steps >= 0 ? 1 : -1;

    for (var i = 0; i < count; i++) {
      final actor = currentPlayer!;
      final prevPos = actor.position;
      final nextPos = (prevPos + direction + 40) % 40;
      var updated = actor.copyWith(position: nextPos);
      if (direction > 0 && nextPos == 0) {
        updated = updated.copyWith(cash: updated.cash + 200);
        _recordEvent(
          actor: updated,
          category: ChronicleCategory.tax,
          title: 'Пройден «Въезд в Белый» (Старт)',
          details:
              'Завершён полный круг вокруг города Белый — городская казна выплатила премию +200 ₽.',
          amountBadge: '+200 ₽',
          isPositiveAmount: true,
          balanceAfter: updated.cash,
          tileIndex: 0,
        );
      }
      _updatePlayer(updated);
      _selectedTileIndex = nextPos;
      _safeNotify();

      if (enableAnimations) {
        await Future<void>.delayed(Duration(milliseconds: stepDelayMs));
        if (!_isValidSession(gen)) return;
      }
    }

    if (enableAnimations) {
      await Future<void>.delayed(const Duration(milliseconds: 220));
      if (!_isValidSession(gen)) return;
    }

    await _evaluateLandedTile(gen);
  }

  Future<void> _moveDirectlyToTile(
    int targetTile, {
    required bool awardPassStart,
    required int gen,
  }) async {
    final actor = currentPlayer!;
    final distance = (targetTile - actor.position + 40) % 40;
    if (distance == 0) {
      await _evaluateLandedTile(gen);
      return;
    }
    if (awardPassStart) {
      // Calm step-by-step walk even on card moves; slightly brisker if far (>12 tiles)
      final delay = distance <= 12 ? 330 : 210;
      await _moveSteps(distance, gen, stepDelayMs: delay);
      return;
    }

    final updated = actor.copyWith(position: targetTile);
    _updatePlayer(updated);
    _selectedTileIndex = targetTile;
    _safeNotify();
    if (enableAnimations) {
      await Future<void>.delayed(const Duration(milliseconds: 680));
      if (!_isValidSession(gen)) return;
    }
    await _evaluateLandedTile(gen);
  }

  Future<void> _evaluateLandedTile(int gen) async {
    if (!_isValidSession(gen)) return;
    final actor = currentPlayer!;
    final tile = tiles[actor.position];
    _selectedTileIndex = tile.index;

    switch (tile.type) {
      case TileType.start:
        _finishPostLandingPhase();

      case TileType.jail:
        _recordEvent(
          actor: actor,
          category: ChronicleCategory.move,
          title: 'Остановка у Уездной гауптвахты',
          details: 'Безопасная прогулка мимо острога без задержания и штрафов.',
          balanceAfter: actor.cash,
          tileIndex: 10,
        );
        _finishPostLandingPhase();

      case TileType.freeParking:
        _recordEvent(
          actor: actor,
          category: ChronicleCategory.move,
          title: 'Привал: «Сквер на Валу»',
          details: 'Спокойный отдых на смотровой площадке над рекой Обшей.',
          balanceAfter: actor.cash,
          tileIndex: 20,
        );
        _finishPostLandingPhase();

      case TileType.goToJail:
        _sendToJail(actor);
        _recordEvent(
          actor: currentPlayer!,
          category: ChronicleCategory.jail,
          title: 'Караул! Отправка на Гауптвахту',
          details:
              'Клетка №30 «Патруль»: фишка перемещена на Уездную гауптвахту без начисления 200 ₽ за круг.',
          balanceAfter: currentPlayer!.cash,
          tileIndex: 10,
        );
        if (enableAnimations) {
          await Future<void>.delayed(const Duration(milliseconds: 650));
          if (!_isValidSession(gen)) return;
        }
        _finishPostLandingPhase();

      case TileType.tax:
        final afterCash = actor.cash - tile.taxAmount;
        _recordEvent(
          actor: actor,
          category: ChronicleCategory.tax,
          title: 'Городской сбор: «${tile.name}»',
          details:
              'Обязательный платёж ${tile.taxAmount} ₽ в казну города Белый.',
          amountBadge: '-${tile.taxAmount} ₽',
          isPositiveAmount: false,
          balanceAfter: afterCash,
          tileIndex: tile.index,
        );
        _applyCharge(actor, tile.taxAmount, creditorId: null);

      case TileType.chance:
        final card = _drawCard(_chanceDeck, BelyBoardRepository.chanceCards);
        _activeEventCard = card;
        _phase = TurnPhase.showingEventCard;
        _safeNotify();
        if (actor.isBot) {
          if (enableAnimations) {
            await Future<void>.delayed(const Duration(milliseconds: 1250));
          }
          if (_isValidSession(gen)) {
            await resolveActiveEventCard();
          }
        }

      case TileType.chest:
        final card = _drawCard(_chestDeck, BelyBoardRepository.chestCards);
        _activeEventCard = card;
        _phase = TurnPhase.showingEventCard;
        _safeNotify();
        if (actor.isBot) {
          if (enableAnimations) {
            await Future<void>.delayed(const Duration(milliseconds: 1250));
          }
          if (_isValidSession(gen)) {
            await resolveActiveEventCard();
          }
        }

      case TileType.street:
      case TileType.transport:
      case TileType.utility:
        final prop = propertyStateOf(tile.index);
        if (prop.ownerId == null) {
          _phase = TurnPhase.awaitingBuyDecision;
          _safeNotify();
          if (actor.isBot) {
            if (enableAnimations) {
              await Future<void>.delayed(const Duration(milliseconds: 850));
            }
            if (_isValidSession(gen)) {
              _executeBotBuyDecision(actor, tile);
            }
          }
        } else if (prop.ownerId == actor.id) {
          _recordEvent(
            actor: actor,
            category: ChronicleCategory.move,
            title: 'Своё владение: «${tile.shortName}»',
            details:
                'Игрок остановился на собственном объекте — рента не платится.',
            balanceAfter: actor.cash,
            tileIndex: tile.index,
          );
          _finishPostLandingPhase();
        } else if (prop.isMortgaged) {
          final owner = playerById(prop.ownerId);
          _recordEvent(
            actor: actor,
            category: ChronicleCategory.rent,
            title: 'Рента 0 ₽: «${tile.shortName}» в залоге',
            details:
                'Объект принадлежит участнику ${owner?.name ?? ""}, но находится в залоге, поэтому плата не взимается.',
            balanceAfter: actor.cash,
            tileIndex: tile.index,
          );
          _finishPostLandingPhase();
        } else {
          final rent = calculateRent(tile.index);
          final reason = describeRentCalculation(tile.index);
          final owner = playerById(prop.ownerId);
          final afterCash = actor.cash - rent;
          _recordEvent(
            actor: actor,
            category: ChronicleCategory.rent,
            title: 'Рента за «${tile.shortName}» → ${owner?.name ?? ""}',
            details:
                'Остановка на чужом объекте (владелец: ${owner?.name ?? ""}). $reason',
            amountBadge: '-$rent ₽ → ${owner?.name ?? ""}',
            isPositiveAmount: false,
            balanceAfter: afterCash,
            tileIndex: tile.index,
          );
          _applyCharge(actor, rent, creditorId: prop.ownerId);
        }
    }
  }

  EventCard _drawCard(List<EventCard> deck, List<EventCard> source) {
    if (deck.isEmpty) {
      deck
        ..addAll(source)
        ..shuffle(_random);
    }
    return deck.removeAt(0);
  }

  Future<void> resolveActiveEventCard() async {
    if (_isMultiplayer && !_isMultiplayerHost) {
      if (!canControlCurrentTurn) return;
      _onSendRemoteAction?.call(
        const RemotePlayerAction(type: 'resolve_card'),
      );
      return;
    }
    final card = _activeEventCard;
    final actor = currentPlayer;
    if (card == null || actor == null || _phase != TurnPhase.showingEventCard) {
      return;
    }
    final gen = _sessionGeneration;
    _activeEventCard = null;
    final deckLabel = card.deck.title;

    switch (card.effectType) {
      case EventEffectType.cashDelta:
        final afterCash = actor.cash + card.amount;
        _recordEvent(
          actor: actor,
          category: ChronicleCategory.card,
          title: '$deckLabel: «${card.title}»',
          details: card.description,
          amountBadge: card.amount >= 0
              ? '+${card.amount} ₽'
              : '${card.amount} ₽',
          isPositiveAmount: card.amount >= 0,
          balanceAfter: afterCash,
          tileIndex: actor.position,
        );
        if (card.amount >= 0) {
          _updatePlayer(actor.copyWith(cash: afterCash));
          _finishPostLandingPhase();
        } else {
          _applyCharge(actor, -card.amount, creditorId: null);
        }

      case EventEffectType.moveToTile:
        final dest = tiles[card.targetTile];
        _recordEvent(
          actor: actor,
          category: ChronicleCategory.card,
          title: '$deckLabel: «${card.title}»',
          details: '${card.description} (Маршрут к кл. «${dest.name}»).',
          balanceAfter: actor.cash,
          tileIndex: card.targetTile,
        );
        await _moveDirectlyToTile(
          card.targetTile,
          awardPassStart: card.passStartBonus,
          gen: gen,
        );

      case EventEffectType.moveRelative:
        final destIndex = (actor.position + card.amount + 40) % 40;
        final dest = tiles[destIndex];
        _recordEvent(
          actor: actor,
          category: ChronicleCategory.card,
          title: '$deckLabel: «${card.title}»',
          details: '${card.description} (Переход на «${dest.name}»).',
          balanceAfter: actor.cash,
          tileIndex: destIndex,
        );
        await _moveSteps(card.amount, gen);

      case EventEffectType.goToJail:
        _sendToJail(actor);
        _recordEvent(
          actor: currentPlayer!,
          category: ChronicleCategory.jail,
          title: '$deckLabel: «${card.title}»',
          details:
              '${card.description} Фишка перемещена на Уездную гауптвахту.',
          balanceAfter: currentPlayer!.cash,
          tileIndex: 10,
        );
        if (enableAnimations) {
          await Future<void>.delayed(const Duration(milliseconds: 650));
          if (!_isValidSession(gen)) return;
        }
        _finishPostLandingPhase();

      case EventEffectType.jailFreeCard:
        final updated =
            actor.copyWith(jailFreeCards: actor.jailFreeCards + 1);
        _updatePlayer(updated);
        _recordEvent(
          actor: updated,
          category: ChronicleCategory.card,
          title: '$deckLabel: «${card.title}»',
          details:
              'Получена охранная грамота для бесплатного выхода с Гауптвахты (всего на руках: ${updated.jailFreeCards}).',
          balanceAfter: updated.cash,
          tileIndex: updated.position,
        );
        _finishPostLandingPhase();

      case EventEffectType.repairs:
        var houses = 0;
        var hotels = 0;
        for (final prop in _properties.values) {
          if (prop.ownerId == actor.id) {
            if (prop.level == 5) {
              hotels++;
            } else if (prop.level > 0) {
              houses += prop.level;
            }
          }
        }
        final cost = houses * card.amount + hotels * card.secondaryAmount;
        if (cost <= 0) {
          _recordEvent(
            actor: actor,
            category: ChronicleCategory.card,
            title: '$deckLabel: «${card.title}»',
            details:
                'У игрока пока нет возведённых усадеб и гостиных дворов — расходы на ремонт составили 0 ₽.',
            amountBadge: '0 ₽',
            isPositiveAmount: true,
            balanceAfter: actor.cash,
            tileIndex: actor.position,
          );
          _finishPostLandingPhase();
        } else {
          final afterCash = actor.cash - cost;
          _recordEvent(
            actor: actor,
            category: ChronicleCategory.card,
            title: '$deckLabel: «${card.title}»',
            details:
                'Расчёт ремонта: усадеб $houses × ${card.amount} ₽, гостиных дворов $hotels × ${card.secondaryAmount} ₽ = $cost ₽.',
            amountBadge: '-$cost ₽',
            isPositiveAmount: false,
            balanceAfter: afterCash,
            tileIndex: actor.position,
          );
          _applyCharge(actor, cost, creditorId: null);
        }

      case EventEffectType.collectFromEachPlayer:
        var collected = 0;
        var payersCount = 0;
        for (final other in _players) {
          if (other.id == actor.id || other.isBankrupt) continue;
          final payment = min(other.cash, card.amount);
          _updatePlayer(other.copyWith(cash: other.cash - payment));
          collected += payment;
          payersCount++;
        }
        final refreshed = currentPlayer!;
        final updated = refreshed.copyWith(cash: refreshed.cash + collected);
        _updatePlayer(updated);
        _recordEvent(
          actor: updated,
          category: ChronicleCategory.card,
          title: '$deckLabel: «${card.title}»',
          details:
              '${card.description} Получено от соперников ($payersCount чел.): +$collected ₽.',
          amountBadge: '+$collected ₽',
          isPositiveAmount: true,
          balanceAfter: updated.cash,
          tileIndex: updated.position,
        );
        _finishPostLandingPhase();
    }
  }

  bool buyCurrentProperty() {
    if (_isMultiplayer && !_isMultiplayerHost) {
      if (!canControlCurrentTurn) return false;
      _onSendRemoteAction?.call(const RemotePlayerAction(type: 'buy'));
      return true;
    }
    final actor = currentPlayer;
    if (actor == null || _phase != TurnPhase.awaitingBuyDecision) return false;
    final tile = tiles[actor.position];
    final state = propertyStateOf(tile.index);
    if (!tile.isPurchasable || state.ownerId != null || actor.cash < tile.price) {
      return false;
    }

    final updatedActor = actor.copyWith(cash: actor.cash - tile.price);
    _updatePlayer(updatedActor);
    _properties[tile.index] = state.copyWith(ownerId: actor.id);

    final typeInfo = tile.group != null
        ? 'Квартал «${tile.group!.title}».'
        : (tile.type == TileType.transport
            ? 'Транспортный узел города.'
            : 'Городское предприятие.');
    final completedMonopoly =
        tile.group != null && ownsFullDistrict(actor.id, tile.group!);
    final currentRent = calculateRent(tile.index);

    _recordEvent(
      actor: updatedActor,
      category: ChronicleCategory.purchase,
      title: 'Покупка: «${tile.name}»',
      details: completedMonopoly
          ? '$typeInfo Собран весь квартал! Базовая рента удвоена ($currentRent ₽), открыто строительство усадеб.'
          : '$typeInfo Объект оформлен в собственность (текущая рента: $currentRent ₽).',
      amountBadge: '-${tile.price} ₽',
      isPositiveAmount: false,
      balanceAfter: updatedActor.cash,
      tileIndex: tile.index,
    );
    _finishPostLandingPhase();
    return true;
  }

  void skipBuyingProperty() {
    if (_isMultiplayer && !_isMultiplayerHost) {
      if (!canControlCurrentTurn) return;
      _onSendRemoteAction?.call(const RemotePlayerAction(type: 'skip_buy'));
      return;
    }
    final actor = currentPlayer;
    if (actor == null || _phase != TurnPhase.awaitingBuyDecision) return;
    final tile = tiles[actor.position];
    _recordEvent(
      actor: actor,
      category: ChronicleCategory.purchase,
      title: 'Пропуск покупки: «${tile.shortName}»',
      details:
          'Участок стоимостью ${tile.price} ₽ оставлен свободным (в казне игрока остаётся ${actor.cash} ₽).',
      balanceAfter: actor.cash,
      tileIndex: tile.index,
    );
    _finishPostLandingPhase();
  }

  void _applyCharge(Player debtor, int amount, {required String? creditorId}) {
    final updatedCash = debtor.cash - amount;
    _updatePlayer(debtor.copyWith(cash: updatedCash));

    if (creditorId != null) {
      final creditor = playerById(creditorId);
      if (creditor != null && !creditor.isBankrupt) {
        final actualImmediate = amount + min<int>(0, updatedCash);
        if (actualImmediate > 0) {
          _updatePlayer(
            creditor.copyWith(cash: creditor.cash + actualImmediate),
          );
        }
      }
    }

    if (updatedCash < 0) {
      _pendingCreditorId = creditorId;
      _enterDebtOrBankruptcy();
      return;
    }

    _finishPostLandingPhase();
  }

  void _enterDebtOrBankruptcy() {
    final actor = currentPlayer!;
    if (actor.isBot) {
      autoLiquidateToCoverDebt();
      if (currentPlayer!.cash < 0) {
        declareBankruptcy();
      } else {
        _finishPostLandingPhase();
      }
      return;
    }
    _recordEvent(
      actor: actor,
      category: ChronicleCategory.tax,
      title: 'Нехватка наличных: долг ${-actor.cash} ₽',
      details:
          'Чтобы продолжить партию, продайте усадьбы или заложите объекты на сумму не менее ${-actor.cash} ₽.',
      amountBadge: 'Долг ${-actor.cash} ₽',
      isPositiveAmount: false,
      balanceAfter: actor.cash,
      tileIndex: actor.position,
    );
    _phase = TurnPhase.resolvingDebt;
    _persistState();
    _safeNotify();
  }

  void autoLiquidateToCoverDebt() {
    if (_isMultiplayer && !_isMultiplayerHost) {
      if (!canControlCurrentTurn) return;
      _onSendRemoteAction?.call(
        const RemotePlayerAction(type: 'auto_liquidate'),
      );
      return;
    }
    var actor = currentPlayer;
    if (actor == null) return;
    final shortfallBefore = -actor.cash;
    if (shortfallBefore <= 0) return;

    var soldHouses = 0;
    var mortgagedProps = 0;

    // 1. Sell buildings starting from highest levels
    var soldSomething = true;
    while (actor!.cash < 0 && soldSomething) {
      soldSomething = false;
      for (final tile in tiles.reversed) {
        if (canSellBuildingOn(tile.index, actor!.id)) {
          final st = propertyStateOf(tile.index);
          final refund = tile.houseCost ~/ 2;
          _properties[tile.index] = st.copyWith(level: st.level - 1);
          actor = actor.copyWith(cash: actor.cash + refund);
          _updatePlayer(actor);
          _transferRecoveredDebtToCreditor(refund, actor.cash);
          soldHouses++;
          soldSomething = true;
          if (actor.cash >= 0) break;
        }
      }
    }

    // 2. Mortgage unimproved properties (non-monopolies first)
    final owned = ownedPropertiesOf(actor.id)
      ..sort((a, b) {
        final aMono = a.group != null && ownsFullDistrict(actor!.id, a.group!);
        final bMono = b.group != null && ownsFullDistrict(actor!.id, b.group!);
        if (aMono != bMono) return aMono ? 1 : -1;
        return a.price.compareTo(b.price);
      });

    for (final tile in owned) {
      if (actor!.cash >= 0) break;
      if (canMortgage(tile.index, actor.id)) {
        final st = propertyStateOf(tile.index);
        _properties[tile.index] = st.copyWith(isMortgaged: true);
        actor = actor.copyWith(cash: actor.cash + tile.mortgageValue);
        _updatePlayer(actor);
        _transferRecoveredDebtToCreditor(tile.mortgageValue, actor.cash);
        mortgagedProps++;
      }
    }

    if (soldHouses > 0 || mortgagedProps > 0) {
      _recordEvent(
        actor: actor,
        category: ChronicleCategory.purchase,
        title: 'Антикризисная распродажа активов',
        details:
            'Для покрытия долга продано построек: $soldHouses, заложено объектов: $mortgagedProps.',
        balanceAfter: actor!.cash,
      );
    }

    _checkDebtClearedIfResolving();
    _safeNotify();
  }

  void _transferRecoveredDebtToCreditor(int raisedAmount, int newActorCash) {
    final creditor = playerById(_pendingCreditorId);
    if (creditor == null || creditor.isBankrupt) return;
    final neededPart =
        newActorCash >= 0 ? raisedAmount - newActorCash : raisedAmount;
    if (neededPart > 0) {
      _updatePlayer(creditor.copyWith(cash: creditor.cash + neededPart));
    }
  }

  void _checkDebtClearedIfResolving() {
    final actor = currentPlayer;
    if (actor == null || _phase != TurnPhase.resolvingDebt) return;
    if (actor.cash >= 0) {
      _pendingCreditorId = null;
      _recordEvent(
        actor: actor,
        category: ChronicleCategory.system,
        title: 'Задолженность полностью погашена',
        details: 'Игрок восстановил платёжеспособность и продолжает партию.',
        balanceAfter: actor.cash,
      );
      _finishPostLandingPhase();
    }
  }

  void declareBankruptcy() {
    if (_isMultiplayer && !_isMultiplayerHost) {
      if (!canControlCurrentTurn) return;
      _onSendRemoteAction?.call(const RemotePlayerAction(type: 'bankrupt'));
      return;
    }
    final actor = currentPlayer;
    if (actor == null) return;
    final creditor = playerById(_pendingCreditorId);
    var transferredCount = 0;

    for (final entry in _properties.entries.toList()) {
      final state = entry.value;
      if (state.ownerId != actor.id) continue;
      final tile = tiles[entry.key];
      transferredCount++;

      if (creditor != null && !creditor.isBankrupt) {
        if (state.level > 0) {
          final liquidateHouses = state.level * (tile.houseCost ~/ 2);
          final refreshedCreditor = playerById(creditor.id)!;
          _updatePlayer(
            refreshedCreditor.copyWith(
              cash: refreshedCreditor.cash + liquidateHouses,
            ),
          );
        }
        _properties[entry.key] = state.copyWith(
          ownerId: creditor.id,
          level: 0,
        );
      } else {
        _properties[entry.key] = PropertyState(tileIndex: entry.key);
      }
    }

    final bankrupted = actor.copyWith(
      cash: 0,
      isBankrupt: true,
      inJail: false,
      jailTurns: 0,
    );
    _updatePlayer(bankrupted);
    _pendingCreditorId = null;
    _extraRollGranted = false;
    _consecutiveDoubles = 0;

    _recordEvent(
      actor: bankrupted,
      category: ChronicleCategory.system,
      title: 'Банкротство участника ${actor.name}',
      details: creditor != null
          ? 'Игрок не смог оплатить долг. Все владения ($transferredCount шт.) перешли кредитору ${creditor.name}.'
          : 'Игрок выбывает из партии. Все его владения ($transferredCount шт.) возвращены в городскую казну.',
      balanceAfter: 0,
    );

    final activePlayers = _players.where((p) => !p.isBankrupt).toList();
    if (activePlayers.length <= 1) {
      _winner = activePlayers.isEmpty ? bankrupted : activePlayers.first;
      _phase = TurnPhase.gameOver;
      _recordEvent(
        actor: _winner,
        category: ChronicleCategory.system,
        title: 'Победа! Главный меценат Белого — ${_winner!.name}',
        details:
            'Итоговый капитал победителя: ${calculateNetWorth(_winner!.id)} ₽.',
        balanceAfter: _winner!.cash,
      );
      _storageService.clearSavedGame();
      _hasSavedSession = false;
      _safeNotify();
      return;
    }

    _advanceToNextPlayer();
  }

  void finishMatchByNetWorth() {
    final activePlayers = _players.where((p) => !p.isBankrupt).toList();
    if (activePlayers.isEmpty) return;
    activePlayers.sort(
      (a, b) => calculateNetWorth(b.id).compareTo(calculateNetWorth(a.id)),
    );
    _winner = activePlayers.first;
    _phase = TurnPhase.gameOver;
    _recordEvent(
      actor: _winner,
      category: ChronicleCategory.system,
      title: 'Итоги по капиталу: победил ${_winner!.name}!',
      details:
          'Совокупная стоимость наличных, земель и усадеб победителя составила ${calculateNetWorth(_winner!.id)} ₽.',
      balanceAfter: _winner!.cash,
    );
    _storageService.clearSavedGame();
    _hasSavedSession = false;
    _safeNotify();
  }

  void _sendToJail(Player actor) {
    _updatePlayer(
      actor.copyWith(
        position: 10,
        inJail: true,
        jailTurns: 0,
      ),
    );
    _selectedTileIndex = 10;
    _extraRollGranted = false;
    _consecutiveDoubles = 0;
  }

  void _finishPostLandingPhase() {
    final actor = currentPlayer;
    if (actor == null) return;

    if (_extraRollGranted && !actor.inJail && !actor.isBankrupt) {
      _extraRollGranted = false;
      _phase = TurnPhase.waitingForRoll;
      _persistState();
      _safeNotify();
      _scheduleBotIfNeeded();
      return;
    }

    _phase = TurnPhase.readyToEndTurn;
    _persistState();
    _safeNotify();
    if (actor.isBot) {
      _scheduleBotEndTurn();
    }
  }

  void endTurn() {
    if (_isMultiplayer && !_isMultiplayerHost) {
      if (!canControlCurrentTurn) return;
      _onSendRemoteAction?.call(const RemotePlayerAction(type: 'end_turn'));
      return;
    }
    if (_phase != TurnPhase.readyToEndTurn) return;
    _advanceToNextPlayer();
  }

  void _advanceToNextPlayer() {
    final activeCount = _players.where((p) => !p.isBankrupt).length;
    if (activeCount <= 1) {
      final remaining = _players.where((p) => !p.isBankrupt).toList();
      _winner = remaining.isEmpty ? _players.first : remaining.first;
      _phase = TurnPhase.gameOver;
      _storageService.clearSavedGame();
      _hasSavedSession = false;
      _safeNotify();
      return;
    }

    var nextIndex = _currentPlayerIndex;
    for (var i = 0; i < _players.length; i++) {
      nextIndex = (nextIndex + 1) % _players.length;
      if (nextIndex == 0) {
        _turnNumber++;
      }
      if (!_players[nextIndex].isBankrupt) {
        break;
      }
    }

    _currentPlayerIndex = nextIndex;
    _consecutiveDoubles = 0;
    _extraRollGranted = false;
    _activeEventCard = null;
    _pendingCreditorId = null;
    _phase = TurnPhase.waitingForRoll;
    _selectedTileIndex = currentPlayer?.position ?? 0;

    _persistState();
    _safeNotify();
    _scheduleBotIfNeeded();
  }

  void _executeBotBuyDecision(Player bot, BoardTile tile) {
    final completesDistrict = tile.group != null &&
        _boardRepository
                .tilesInGroup(tile.group!)
                .where((t) => propertyStateOf(t.index).ownerId == bot.id)
                .length ==
            _boardRepository.tilesInGroup(tile.group!).length - 1;

    final safetyReserve = completesDistrict ? 40 : 110;
    if (bot.cash >= tile.price + safetyReserve ||
        (bot.cash >= tile.price && tile.price <= 200)) {
      buyCurrentProperty();
    } else {
      skipBuyingProperty();
    }
  }

  void _performBotManagement() {
    var bot = currentPlayer;
    if (bot == null || !bot.isBot || bot.isBankrupt) return;

    for (final tile in tiles) {
      bot = currentPlayer!;
      if (bot.cash > tile.unmortgageCost + 280 &&
          canUnmortgage(tile.index, bot.id)) {
        unmortgageProperty(tile.index);
      }
    }

    var built = true;
    while (built) {
      built = false;
      for (final tile in tiles) {
        bot = currentPlayer!;
        if (bot.cash > tile.houseCost + 240 && canBuildOn(tile.index, bot.id)) {
          buildStructure(tile.index);
          built = true;
        }
      }
    }
  }

  void _scheduleBotIfNeeded() {
    final actor = currentPlayer;
    if (actor == null || !actor.isBot || _phase != TurnPhase.waitingForRoll) {
      return;
    }
    final gen = _sessionGeneration;
    Future<void>(() async {
      if (enableAnimations) {
        await Future<void>.delayed(const Duration(milliseconds: 1050));
      }
      if (!_isValidSession(gen) || _phase != TurnPhase.waitingForRoll) return;
      final refreshed = currentPlayer!;
      if (refreshed.inJail) {
        if (refreshed.jailFreeCards > 0) {
          useJailFreeCard();
        } else if (refreshed.cash >= 260) {
          payJailFine();
        }
      }
      _performBotManagement();
      if (_isValidSession(gen) && _phase == TurnPhase.waitingForRoll) {
        await rollDiceAndMove();
      }
    });
  }

  void _scheduleBotEndTurn() {
    final gen = _sessionGeneration;
    Future<void>(() async {
      _performBotManagement();
      if (enableAnimations) {
        await Future<void>.delayed(const Duration(milliseconds: 950));
      }
      if (_isValidSession(gen) && _phase == TurnPhase.readyToEndTurn) {
        endTurn();
      }
    });
  }

  void _updatePlayer(Player updated) {
    final idx = _players.indexWhere((p) => p.id == updated.id);
    if (idx != -1) {
      _players = List<Player>.of(_players)..[idx] = updated;
    }
  }

  void _recordEvent({
    required ChronicleCategory category,
    required String title,
    required String details,
    Player? actor,
    String? amountBadge,
    bool? isPositiveAmount,
    int? balanceAfter,
    int? tileIndex,
  }) {
    _chronicle.insert(
      0,
      ChronicleEntry(
        turnNumber: _turnNumber,
        category: category,
        title: title,
        details: details,
        actorName: actor?.name,
        actorColorValue: actor?.colorValue,
        amountBadge: amountBadge,
        isPositiveAmount: isPositiveAmount,
        balanceAfter: balanceAfter,
        tileIndex: tileIndex,
      ),
    );
    if (_chronicle.length > 80) {
      _chronicle.removeLast();
    }
  }

  String _pluralCells(int n) {
    final mod10 = n % 10;
    final mod100 = n % 100;
    if (mod10 == 1 && mod100 != 11) return 'клетку';
    if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) {
      return 'клетки';
    }
    return 'клеток';
  }

  Future<void> _persistState() async {
    if (_isMultiplayer) return;
    if (_phase == TurnPhase.setup || _phase == TurnPhase.gameOver) return;
    final payload = <String, dynamic>{
      'players': _players.map((p) => p.toJson()).toList(),
      'properties': _properties.values.map((p) => p.toJson()).toList(),
      'currentPlayerIndex': _currentPlayerIndex,
      'die1': _die1,
      'die2': _die2,
      'turnNumber': _turnNumber,
      'phase': _phase.index,
      'chronicle': _chronicle.take(35).map((e) => e.toJson()).toList(),
    };
    await _storageService.saveGame(payload);
    _hasSavedSession = true;
  }

  bool _isValidSession(int gen) => !_disposed && gen == _sessionGeneration;

  void _safeNotify() {
    if (!_disposed) {
      if (_isMultiplayer &&
          _isMultiplayerHost &&
          _onBroadcastSnapshot != null &&
          _phase != TurnPhase.setup) {
        _onBroadcastSnapshot!(exportMultiplayerSnapshot());
      }
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
