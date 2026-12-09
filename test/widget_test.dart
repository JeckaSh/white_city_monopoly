import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:white_city_monopoly/data/repositories/bely_board_repository.dart';
import 'package:white_city_monopoly/data/services/multiplayer_service.dart';
import 'package:white_city_monopoly/data/services/room_transport.dart';
import 'package:white_city_monopoly/domain/models/board_tile.dart';
import 'package:white_city_monopoly/domain/models/multiplayer_models.dart';
import 'package:white_city_monopoly/domain/models/player.dart';
import 'package:white_city_monopoly/main.dart';
import 'package:white_city_monopoly/ui/features/game/flame/board_layout_geometry.dart';
import 'package:white_city_monopoly/ui/features/game/view_models/game_view_model.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('BelyBoardRepository & Geometry', () {
    test('contains 40 authentic tiles of Bely, Tver Oblast', () {
      const tiles = BelyBoardRepository.tiles;
      expect(tiles.length, equals(40));
      expect(tiles[0].type, equals(TileType.start));
      expect(tiles[10].type, equals(TileType.jail));
      expect(tiles[20].type, equals(TileType.freeParking));
      expect(tiles[30].type, equals(TileType.goToJail));

      final names = tiles.map((t) => t.name).join(' | ');
      expect(names, contains('Парк «Бельская крепость»'));
      expect(names, contains('Соборная гора (Городской вал)'));
      expect(names, contains('Мост Патона через Обшу'));
      expect(names, contains('Автостанция «Белый»'));
      expect(names, contains('Краеведческий музей'));
      expect(names, contains('Храм Петра и Павла'));
      expect(names, contains('Памятник Николаю Японскому'));
      expect(names, contains('Танк-памятник Т-34'));
      expect(names, contains('Мемориал Сибирякам (Плоское)'));
      expect(names, contains('Газета «Бельская правда»'));
      expect(names, contains('Администрация города'));
    });

    test('hitTestTile maps all 40 tile centers accurately', () {
      for (var i = 0; i < 40; i++) {
        final center = BoardLayoutGeometry.tiles[i].center;
        expect(BoardLayoutGeometry.hitTestTile(center), equals(i));
      }
    });
  });

  group('GameViewModel Monopoly Rules', () {
    late GameViewModel vm;

    setUp(() async {
      vm = GameViewModel(
        random: Random(42),
        enableAnimations: false,
      );
      await vm.startNewGame(const <PlayerConfig>[
        PlayerConfig(
          name: 'Инвестор Иван',
          isBot: false,
          colorValue: 0xFFE53935,
          token: TokenKind.car,
        ),
        PlayerConfig(
          name: 'Девелопер Пётр',
          isBot: false,
          colorValue: 0xFF1E88E5,
          token: TokenKind.boat,
        ),
      ]);
    });

    tearDown(() {
      vm.dispose();
    });

    test('buying property, monopoly rent doubling, and even house building',
        () async {
      await vm.rollDiceAndMove(forcedDie1: 1, forcedDie2: 0);
      expect(vm.currentPlayer!.position, equals(1));
      expect(vm.phase, equals(TurnPhase.awaitingBuyDecision));

      expect(vm.buyCurrentProperty(), isTrue);
      expect(vm.currentPlayer!.cash, equals(1440));
      expect(vm.calculateRent(1), equals(2));
      vm.endTurn();

      await vm.rollDiceAndMove(forcedDie1: 1, forcedDie2: 0);
      expect(vm.players[1].cash, equals(1498));
      expect(vm.players[0].cash, equals(1442));
      vm.endTurn();

      await vm.rollDiceAndMove(forcedDie1: 2, forcedDie2: 0);
      expect(vm.currentPlayer!.position, equals(3));
      expect(vm.buyCurrentProperty(), isTrue);

      expect(vm.ownsFullDistrict('p_0', DistrictGroup.brown), isTrue);
      expect(vm.calculateRent(1), equals(4));
      expect(vm.calculateRent(3), equals(8));

      expect(vm.buildStructure(1), isTrue);
      expect(vm.canBuildOn(1), isFalse);
      expect(vm.canBuildOn(3), isTrue);
      expect(vm.buildStructure(3), isTrue);
      expect(vm.canBuildOn(1), isTrue);

      expect(vm.chronicle, isNotEmpty);
      expect(vm.chronicle.first.amountBadge, equals('-50 ₽'));
      expect(vm.chronicle.first.details, contains('выросла до 20 ₽'));
      expect(
        vm.chronicle.any((e) => e.details.contains('Собран весь квартал')),
        isTrue,
      );
    });

    test('three consecutive doubles sends player to Police Department (tile 10)',
        () async {
      final vm2 = GameViewModel(random: Random(7), enableAnimations: false);
      await vm2.startNewGame(const <PlayerConfig>[
        PlayerConfig(
          name: 'А',
          isBot: false,
          colorValue: 0xFFE53935,
          token: TokenKind.car,
        ),
        PlayerConfig(
          name: 'Б',
          isBot: false,
          colorValue: 0xFF1E88E5,
          token: TokenKind.boat,
        ),
      ]);
      await vm2.rollDiceAndMove(forcedDie1: 3, forcedDie2: 3);
      vm2.skipBuyingProperty();
      expect(vm2.phase, equals(TurnPhase.auction));
      vm2.passAuction();
      vm2.passAuction();
      expect(vm2.phase, equals(TurnPhase.waitingForRoll));

      await vm2.rollDiceAndMove(forcedDie1: 2, forcedDie2: 2);
      expect(vm2.currentPlayer!.inJail, isFalse);
      expect(vm2.phase, equals(TurnPhase.waitingForRoll));

      await vm2.rollDiceAndMove(forcedDie1: 4, forcedDie2: 4);
      expect(vm2.currentPlayer!.position, equals(10));
      expect(vm2.currentPlayer!.inJail, isTrue);
      expect(vm2.phase, equals(TurnPhase.readyToEndTurn));
      vm2.dispose();
    });
  });

  group('Online Multiplayer (6-digit room, max players, bots & sync)', () {
    test('host creates 6-digit room, configures max players/bots, guest joins and plays',
        () async {
      final hub = InMemoryRoomTransportHub();

      final hostVm = GameViewModel(random: Random(11), enableAnimations: false);
      final guestVm =
          GameViewModel(random: Random(22), enableAnimations: false);
      final extraVm =
          GameViewModel(random: Random(33), enableAnimations: false);

      final hostMp = MultiplayerService(
        transportFactory: hub.createTransport,
        random: Random(101),
      )..attachViewModel(hostVm);

      final guestMp = MultiplayerService(
        transportFactory: hub.createTransport,
        random: Random(202),
      )..attachViewModel(guestVm);

      final extraMp = MultiplayerService(
        transportFactory: hub.createTransport,
        random: Random(303),
        joinTimeout: const Duration(milliseconds: 500),
      )..attachViewModel(extraVm);

      addTearDown(() {
        hostMp.dispose();
        guestMp.dispose();
        extraMp.dispose();
        hostVm.dispose();
        guestVm.dispose();
        extraVm.dispose();
      });

      // 1. Host creates room -> 6-digit code
      final code = await hostMp.createRoom(hostNickname: 'Девелопер Белого');
      expect(code, isNotNull);
      expect(RegExp(r'^\d{6}$').hasMatch(code!), isTrue);
      expect(hostMp.status, equals(MultiplayerStatus.inLobby));

      // 2. Host configures maxPlayers = 3 and adds 1 AI bot
      hostMp.setMaxPlayers(3);
      expect(hostMp.maxPlayers, equals(3));
      expect(hostMp.addBot(), isTrue);
      expect(hostMp.slots.length, equals(2));

      // 3. Guest joins using the 6-digit code
      final joined = await guestMp.joinRoom(
        code: code,
        nickname: 'Гость из Твери',
      );
      expect(joined, isTrue);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(hostMp.slots.length, equals(3));
      expect(guestMp.slots.length, equals(3));
      expect(guestMp.maxPlayers, equals(3));

      // 4. Room is now full (3/3): 4th player is rejected
      final extraJoined = await extraMp.joinRoom(
        code: code,
        nickname: 'Лишний Инвестор',
      );
      expect(extraJoined, isFalse);
      expect(extraMp.errorMessage, contains('заполнена'));

      // 5. Host starts multiplayer match
      expect(await hostMp.startMatch(), isTrue);
      await Future<void>.delayed(const Duration(milliseconds: 30));

      expect(hostVm.isMultiplayer, isTrue);
      expect(guestVm.isMultiplayer, isTrue);
      expect(hostVm.players.length, equals(3));
      expect(guestVm.players.length, equals(3));

      // Turn 1: Host ('p_0') controls turn; Guest cannot control Host's turn
      expect(hostVm.canControlCurrentTurn, isTrue);
      expect(guestVm.canControlCurrentTurn, isFalse);

      await hostVm.rollDiceAndMove(forcedDie1: 1, forcedDie2: 2); // tile 3
      expect(hostVm.buyCurrentProperty(), isTrue);
      await Future<void>.delayed(const Duration(milliseconds: 30));

      // Verify Guest sees Host's new position, purchase, and cash
      expect(guestVm.players[0].position, equals(3));
      expect(guestVm.propertyStateOf(3).ownerId, equals('p_0'));

      // Host ends turn -> Bot ('p_1') plays automatically -> Guest ('p_2') gets turn!
      hostVm.endTurn();
      await Future<void>.delayed(const Duration(milliseconds: 80));

      expect(hostVm.currentPlayer!.id, equals('p_2'));
      expect(guestVm.currentPlayer!.id, equals('p_2'));
      expect(hostVm.canControlCurrentTurn, isFalse);
      expect(guestVm.canControlCurrentTurn, isTrue);

      // Guest rolls dice remotely -> Host executes and syncs back to Guest
      await guestVm.rollDiceAndMove();
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(hostVm.players[2].position, greaterThan(0));
      expect(guestVm.players[2].position, equals(hostVm.players[2].position));
    });
  });

  testWidgets(
      'renders main menu, updates nickname, tests multiplayer lobby & single player on phone',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final hub = InMemoryRoomTransportHub();
    final vm = GameViewModel(enableAnimations: false);
    final mp = MultiplayerService(
      transportFactory: hub.createTransport,
      random: Random(55),
    )..attachViewModel(vm);
    addTearDown(() {
      mp.dispose();
      vm.dispose();
    });

    await tester.pumpWidget(
      BelyMonopolyApp(
        viewModel: vm,
        multiplayerService: mp,
      ),
    );
    await tester.pump();

    // 1. Main Menu has active "Сетевая игра", "Одиночная игра", "Настройки"
    expect(find.text('БЕЛЫЙ • МОНОПОЛИЯ'), findsOneWidget);
    expect(find.text('Одиночная игра'), findsOneWidget);
    expect(find.text('Сетевая игра'), findsOneWidget);
    expect(find.text('Настройки'), findsOneWidget);

    final multiplayerButton = tester.widget<ButtonStyleButton>(
      find.ancestor(
        of: find.text('Сетевая игра'),
        matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
      ),
    );
    expect(multiplayerButton.onPressed, isNotNull);

    // 2. Open Settings and save custom nickname
    await tester.tap(find.text('Настройки'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Бельский Инвестор');
    await tester.tap(find.text('Сохранить никнейм'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Вернуться в главное меню'));
    await tester.pumpAndSettle();
    expect(find.text('Игрок: Бельский Инвестор'), findsOneWidget);

    // 3. Open Multiplayer, create room with 6-digit code, add bot, start game!
    await tester.tap(find.text('Сетевая игра'));
    await tester.pumpAndSettle();

    expect(find.text('Создать игру'), findsOneWidget);
    expect(find.text('Присоединиться к комнате'), findsOneWidget);

    await tester.tap(find.text('Создать игру'));
    await tester.pumpAndSettle();

    expect(find.text('КОД КОМНАТЫ ДЛЯ ПОДКЛЮЧЕНИЯ'), findsOneWidget);
    expect(mp.roomCode?.length, equals(6));

    final addBotBtn = find.text('Добавить ИИ-бота в свободный слот');
    await tester.scrollUntilVisible(
      addBotBtn,
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    await tester.tap(addBotBtn);
    await tester.pumpAndSettle();

    final startNetBtn = find.textContaining('Начать сетевую партию');
    await tester.scrollUntilVisible(
      startNetBtn,
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    await tester.tap(startNetBtn);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.textContaining('БЕЛЫЙ • #${mp.roomCode}'), findsOneWidget);
    expect(find.text('Бросить кубики (Бельский Инвестор)'), findsOneWidget);
  });
}
