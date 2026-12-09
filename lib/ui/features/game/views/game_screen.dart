import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../../../../data/services/multiplayer_service.dart';
import '../../../../data/services/pwa_install_service.dart';
import '../../../../data/services/settings_service.dart';
import '../../../../domain/models/chronicle_entry.dart';
import '../../../../domain/models/event_card.dart';
import '../../../../domain/models/player.dart';
import '../../../core/app_theme.dart';
import '../flame/bely_monopoly_game.dart';
import '../view_models/game_view_model.dart';
import 'auction_overlay.dart';
import 'chronicle_sheet.dart';
import 'console_banner_overlay.dart';
import 'main_menu_view.dart';
import 'multiplayer_lobby_view.dart';
import 'player_portfolio_sheet.dart';
import 'pwa_install_sheet.dart';
import 'settings_view.dart';
import 'setup_lobby_view.dart';
import 'tile_details_sheet.dart';
import 'trade_sheet.dart';

enum _MenuSection {
  mainMenu,
  singlePlayer,
  multiplayer,
  settings,
}

class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.viewModel,
    required this.pwaService,
    required this.settingsService,
    required this.multiplayerService,
  });

  final GameViewModel viewModel;
  final PwaInstallService pwaService;
  final SettingsService settingsService;
  final MultiplayerService multiplayerService;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final BelyMonopolyGame _flameGame;
  _MenuSection _section = _MenuSection.mainMenu;

  @override
  void initState() {
    super.initState();
    _flameGame = BelyMonopolyGame(
      viewModel: widget.viewModel,
      onInspectTile: (tileIndex) {
        if (!mounted) return;
        showTileDetailsSheet(
          context,
          viewModel: widget.viewModel,
          tileIndex: tileIndex,
        );
      },
    );
  }

  Future<void> _goToMainMenu() async {
    if (widget.viewModel.isMultiplayer) {
      await widget.multiplayerService.leaveRoom();
    }
    if (widget.viewModel.phase != TurnPhase.setup) {
      await widget.viewModel.returnToSetup();
    }
    if (!mounted) return;
    setState(() {
      _section = _MenuSection.mainMenu;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[
        widget.viewModel,
        widget.multiplayerService,
      ]),
      builder: (context, _) {
        if (widget.viewModel.phase == TurnPhase.setup) {
          if (_section == _MenuSection.settings) {
            return SettingsView(
              settingsService: widget.settingsService,
              onBack: () => setState(() => _section = _MenuSection.mainMenu),
            );
          }

          if (_section == _MenuSection.multiplayer) {
            return MultiplayerLobbyView(
              multiplayerService: widget.multiplayerService,
              settingsService: widget.settingsService,
              onBackToMainMenu: () =>
                  setState(() => _section = _MenuSection.mainMenu),
            );
          }

          if (_section == _MenuSection.singlePlayer) {
            return SetupLobbyView(
              viewModel: widget.viewModel,
              pwaService: widget.pwaService,
              settingsService: widget.settingsService,
              onBackToMainMenu: () =>
                  setState(() => _section = _MenuSection.mainMenu),
            );
          }

          return MainMenuView(
            settingsService: widget.settingsService,
            pwaService: widget.pwaService,
            hasSavedSession: widget.viewModel.hasSavedSession,
            onSinglePlayer: () =>
                setState(() => _section = _MenuSection.singlePlayer),
            onMultiplayer: () =>
                setState(() => _section = _MenuSection.multiplayer),
            onOpenSettings: () =>
                setState(() => _section = _MenuSection.settings),
          );
        }

        return Scaffold(
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 880;
                if (isWide) {
                  return _buildWideLayout(context);
                }
                return _buildCompactMobileLayout(context);
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildCompactMobileLayout(BuildContext context) {
    return Column(
      children: <Widget>[
        _buildMobileTopBar(context),
        _buildPlayersHorizontalStrip(context),
        if (widget.viewModel.chronicle.isNotEmpty)
          _buildMobileLiveChronicleStrip(
            context,
            widget.viewModel.chronicle.first,
          ),
        Expanded(
          child: Stack(
            children: <Widget>[
              Positioned.fill(
                child: GameWidget<BelyMonopolyGame>(game: _flameGame),
              ),
              Positioned(
                right: 10,
                top: 10,
                child: _buildCameraFloatingControls(),
              ),
              if (widget.viewModel.activeEventCard != null)
                Positioned.fill(
                  child: _buildEventCardOverlay(
                    widget.viewModel.activeEventCard!,
                  ),
                ),
              if (widget.viewModel.phase == TurnPhase.auction &&
                  widget.viewModel.auctionState != null)
                Positioned.fill(
                  child: AuctionOverlayCard(viewModel: widget.viewModel),
                ),
              if (widget.viewModel.phase == TurnPhase.awaitingTradeResponse &&
                  widget.viewModel.activeTradeOffer != null)
                Positioned.fill(
                  child: IncomingTradeOverlayCard(viewModel: widget.viewModel),
                ),
              if (widget.viewModel.phase == TurnPhase.gameOver)
                Positioned.fill(child: _buildVictoryOverlay(context)),
              Positioned.fill(
                child: ConsoleBannerOverlay(
                  banner: widget.viewModel.latestBanner,
                ),
              ),
            ],
          ),
        ),
        _buildMobileBottomDock(context),
      ],
    );
  }

  Widget _buildWideLayout(BuildContext context) {
    final selectedIndex = widget.viewModel.selectedTileIndex ??
        widget.viewModel.currentPlayer?.position ??
        0;

    return Row(
      children: <Widget>[
        Expanded(
          child: Stack(
            children: <Widget>[
              Positioned.fill(
                child: GameWidget<BelyMonopolyGame>(game: _flameGame),
              ),
              Positioned(
                top: 14,
                right: 14,
                child: _buildCameraFloatingControls(),
              ),
              if (widget.viewModel.activeEventCard != null)
                Positioned.fill(
                  child: _buildEventCardOverlay(
                    widget.viewModel.activeEventCard!,
                  ),
                ),
              if (widget.viewModel.phase == TurnPhase.auction &&
                  widget.viewModel.auctionState != null)
                Positioned.fill(
                  child: AuctionOverlayCard(viewModel: widget.viewModel),
                ),
              if (widget.viewModel.phase == TurnPhase.awaitingTradeResponse &&
                  widget.viewModel.activeTradeOffer != null)
                Positioned.fill(
                  child: IncomingTradeOverlayCard(viewModel: widget.viewModel),
                ),
              if (widget.viewModel.phase == TurnPhase.gameOver)
                Positioned.fill(child: _buildVictoryOverlay(context)),
              Positioned.fill(
                child: ConsoleBannerOverlay(
                  banner: widget.viewModel.latestBanner,
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 410,
          decoration: const BoxDecoration(
            color: AppTheme.surfaceCard,
            border: Border(left: BorderSide(color: Colors.white12)),
          ),
          child: Column(
            children: <Widget>[
              _buildDesktopHeader(context),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 18),
                  children: <Widget>[
                    _buildDesktopPlayersList(context),
                    const SizedBox(height: 12),
                    _buildPrimaryActionPanel(context, compact: false),
                    const SizedBox(height: 12),
                    _buildDesktopChronicleCard(context),
                    const SizedBox(height: 12),
                    Card(
                      color: AppTheme.bgDark,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: TileDetailsContent(
                          viewModel: widget.viewModel,
                          tileIndex: selectedIndex,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMobileTopBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 6, 2),
      child: Row(
        children: <Widget>[
          const Icon(Icons.location_city_rounded, color: AppTheme.gold, size: 21),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              widget.viewModel.isMultiplayer
                  ? 'БЕЛЫЙ • #${widget.viewModel.roomCode} • Кр. ${widget.viewModel.turnNumber}'
                  : 'БЕЛЫЙ • Круг ${widget.viewModel.turnNumber}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 14.5,
                letterSpacing: 0.6,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Журнал событий',
            visualDensity: VisualDensity.compact,
            icon: const Icon(
              Icons.receipt_long_rounded,
              color: AppTheme.goldLight,
              size: 21,
            ),
            onPressed: () => showChronicleSheet(
              context,
              viewModel: widget.viewModel,
            ),
          ),
          ListenableBuilder(
            listenable: widget.pwaService,
            builder: (context, _) {
              if (widget.pwaService.isInstalled) {
                return const SizedBox.shrink();
              }
              return IconButton(
                tooltip: 'Установить на телефон',
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.install_mobile_rounded,
                  color: AppTheme.goldLight,
                  size: 20,
                ),
                onPressed: () =>
                    showPwaInstallGuideSheet(context, widget.pwaService),
              );
            },
          ),
          if (!widget.viewModel.isMultiplayer ||
              widget.viewModel.isMultiplayerHost)
            IconButton(
              tooltip: 'Подвести итоги',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.emoji_events_outlined, size: 21),
              onPressed: () => _confirmFinishByNetWorth(context),
            ),
          IconButton(
            tooltip: 'В главное меню',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.home_outlined, size: 21),
            onPressed: _goToMainMenu,
          ),
        ],
      ),
    );
  }

  Widget _buildMobileLiveChronicleStrip(
    BuildContext context,
    ChronicleEntry latest,
  ) {
    final accent = latest.category.accentColor;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 2, 12, 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => showChronicleSheet(
          context,
          viewModel: widget.viewModel,
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: AppTheme.surfaceCard,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: accent.withValues(alpha: 0.45)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(latest.category.icon, color: accent, size: 17),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        if (latest.actorName != null) ...<Widget>[
                          CircleAvatar(
                            radius: 4.5,
                            backgroundColor:
                                latest.actorColor ?? AppTheme.gold,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              latest.actorName!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.goldLight,
                              ),
                            ),
                          ),
                          const Text(
                            ' • ',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: Colors.white38,
                            ),
                          ),
                        ],
                        Expanded(
                          flex: 2,
                          child: Text(
                            latest.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.ivory,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      latest.details,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.2,
                        height: 1.25,
                        color: AppTheme.mutedText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  if (latest.amountBadge != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: latest.isPositiveAmount == true
                            ? const Color(0x334CAF50)
                            : const Color(0x33E53935),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        latest.amountBadge!,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w900,
                          color: latest.isPositiveAmount == true
                              ? const Color(0xFF81C784)
                              : const Color(0xFFFF8A80),
                        ),
                      ),
                    ),
                  const SizedBox(height: 3),
                  const Text(
                    'Журнал ▾',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.goldLight,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDesktopHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 10, 8),
      child: Row(
        children: <Widget>[
          const Icon(Icons.location_city_rounded, color: AppTheme.gold, size: 24),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'БЕЛЫЙ: МОНОПОЛИЯ',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.1,
                    fontSize: 15,
                  ),
                ),
                Text(
                  widget.viewModel.isMultiplayer
                      ? 'Комната #${widget.viewModel.roomCode} • Круг ${widget.viewModel.turnNumber}'
                      : 'Тверская область • Круг ${widget.viewModel.turnNumber}',
                  style: const TextStyle(
                    color: AppTheme.mutedText,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Весь журнал событий',
            icon: const Icon(
              Icons.receipt_long_rounded,
              color: AppTheme.goldLight,
            ),
            onPressed: () => showChronicleSheet(
              context,
              viewModel: widget.viewModel,
            ),
          ),
          IconButton(
            tooltip: 'Установить PWA',
            icon: const Icon(
              Icons.install_mobile_rounded,
              color: AppTheme.goldLight,
            ),
            onPressed: () =>
                showPwaInstallGuideSheet(context, widget.pwaService),
          ),
          if (!widget.viewModel.isMultiplayer ||
              widget.viewModel.isMultiplayerHost)
            IconButton(
              tooltip: 'Подвести итоги по капиталу',
              icon: const Icon(Icons.emoji_events_outlined),
              onPressed: () => _confirmFinishByNetWorth(context),
            ),
          IconButton(
            tooltip: 'В главное меню',
            icon: const Icon(Icons.logout_rounded),
            onPressed: _goToMainMenu,
          ),
        ],
      ),
    );
  }

  Widget _buildPlayersHorizontalStrip(BuildContext context) {
    final activeId = widget.viewModel.currentPlayer?.id;
    return SizedBox(
      height: 60,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        scrollDirection: Axis.horizontal,
        itemCount: widget.viewModel.players.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final player = widget.viewModel.players[index];
          final isActive = player.id == activeId;
          return InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => showPlayerPortfolioSheet(
              context,
              viewModel: widget.viewModel,
              player: player,
            ),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: isActive
                    ? player.color.withValues(alpha: 0.25)
                    : AppTheme.surfaceCard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isActive ? player.color : Colors.white12,
                  width: isActive ? 2 : 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  CircleAvatar(
                    radius: 12,
                    backgroundColor:
                        player.isBankrupt ? Colors.grey : player.color,
                    child: Icon(
                      player.token.icon,
                      size: 14,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        widget.viewModel.isMultiplayer &&
                                player.id == widget.viewModel.localPlayerId
                            ? '${player.name} (вы)'
                            : player.name,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          decoration: player.isBankrupt
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                      Text(
                        player.isBankrupt
                            ? 'Банкрот'
                            : '${player.cash} ₽${player.inJail ? " • Полиция" : ""}',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: player.cash < 0
                              ? Colors.redAccent
                              : AppTheme.goldLight,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDesktopPlayersList(BuildContext context) {
    final activeId = widget.viewModel.currentPlayer?.id;
    return Column(
      children: <Widget>[
        for (final player in widget.viewModel.players)
          Container(
            margin: const EdgeInsets.only(bottom: 6),
            decoration: BoxDecoration(
              color: player.id == activeId
                  ? player.color.withValues(alpha: 0.20)
                  : AppTheme.surfaceElevated,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: player.id == activeId ? player.color : Colors.white12,
                width: player.id == activeId ? 1.8 : 1,
              ),
            ),
            child: ListTile(
              dense: true,
              onTap: () => showPlayerPortfolioSheet(
                context,
                viewModel: widget.viewModel,
                player: player,
              ),
              leading: CircleAvatar(
                radius: 16,
                backgroundColor:
                    player.isBankrupt ? Colors.grey : player.color,
                child: Icon(player.token.icon, color: Colors.white, size: 17),
              ),
              title: Text(
                widget.viewModel.isMultiplayer &&
                        player.id == widget.viewModel.localPlayerId
                    ? '${player.name} (вы)'
                    : '${player.name}${player.isBot ? " (ИИ)" : ""}',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  decoration:
                      player.isBankrupt ? TextDecoration.lineThrough : null,
                ),
              ),
              subtitle: Text(
                'Активов: ${widget.viewModel.ownedPropertiesOf(player.id).length}'
                '${player.inJail ? " • В отделе полиции" : ""}',
                style: const TextStyle(fontSize: 12),
              ),
              trailing: Text(
                player.isBankrupt ? 'Выбыл' : '${player.cash} ₽',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 14.5,
                  color:
                      player.cash < 0 ? Colors.redAccent : AppTheme.goldLight,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildCameraFloatingControls() {
    final following = widget.viewModel.cameraFollowActive;
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceCard.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          IconButton(
            tooltip: following ? 'Отключить фокус' : 'Следить за фишкой',
            visualDensity: VisualDensity.compact,
            icon: Icon(
              following
                  ? Icons.my_location_rounded
                  : Icons.location_searching_rounded,
              color: following ? AppTheme.gold : AppTheme.ivory,
              size: 20,
            ),
            onPressed: widget.viewModel.toggleCameraFollow,
          ),
          IconButton(
            tooltip: 'Весь стол',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.zoom_out_map_rounded, size: 20),
            onPressed: () {
              if (widget.viewModel.cameraFollowActive) {
                widget.viewModel.toggleCameraFollow();
              }
              _flameGame.resetCameraOverview();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMobileBottomDock(BuildContext context) {
    final selectedIdx = widget.viewModel.selectedTileIndex ??
        widget.viewModel.currentPlayer?.position ??
        0;
    final tile = widget.viewModel.tiles[selectedIdx];
    final prop = widget.viewModel.propertyStateOf(selectedIdx);
    final owner = widget.viewModel.playerById(prop.ownerId);

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      decoration: const BoxDecoration(
        color: AppTheme.surfaceCard,
        border: Border(top: BorderSide(color: Colors.white12)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => showTileDetailsSheet(
              context,
              viewModel: widget.viewModel,
              tileIndex: selectedIdx,
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: AppTheme.surfaceElevated,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 12,
                    height: 28,
                    decoration: BoxDecoration(
                      color: tile.group?.color ?? AppTheme.gold,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          tile.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                          ),
                        ),
                        Text(
                          tile.isPurchasable
                              ? (owner == null
                                  ? 'Свободно • Цена ${tile.price} ₽'
                                  : 'Владелец: ${owner.name} • Аренда ${widget.viewModel.calculateRent(selectedIdx)} ₽')
                              : 'Нажмите, чтобы открыть карточку локации',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppTheme.mutedText,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.info_outline_rounded,
                    color: AppTheme.goldLight,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          _buildPrimaryActionPanel(context, compact: true),
        ],
      ),
    );
  }

  Widget _buildPrimaryActionPanel(
    BuildContext context, {
    required bool compact,
  }) {
    final vm = widget.viewModel;
    final actor = vm.currentPlayer;
    if (actor == null) return const SizedBox.shrink();

    if (vm.phase == TurnPhase.auction) {
      final bidder = vm.activeAuctionBidder;
      final myBidTurn = vm.canControlAuctionTurn;
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: AppTheme.surfaceElevated,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: myBidTurn ? const Color(0xFFF59E0B) : Colors.white12,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(
              Icons.gavel_rounded,
              size: 18,
              color: myBidTurn ? const Color(0xFFFBBF24) : AppTheme.goldLight,
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                myBidTurn
                    ? 'Аукцион: ваша очередь сделать ставку!'
                    : 'Городской аукцион • слово за ${bidder?.name ?? "..."}',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      );
    }

    if (vm.phase == TurnPhase.awaitingTradeResponse) {
      final myResponse = vm.canRespondToActiveTrade;
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: AppTheme.surfaceElevated,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: myResponse ? const Color(0xFF10B981) : Colors.white12,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(
              Icons.handshake_rounded,
              size: 18,
              color: myResponse ? const Color(0xFF34D399) : AppTheme.goldLight,
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                myResponse
                    ? 'Вам предложена сделка — выберите решение на экране'
                    : 'Переговоры по сделке...',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      );
    }

    if (!vm.canControlCurrentTurn) {
      final statusLabel = actor.isBot
          ? 'Ходит ${actor.name} (ИИ)...'
          : 'Ходит ${actor.name} (онлайн)...';
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppTheme.surfaceElevated,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2.2),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                statusLabel,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      );
    }

    switch (vm.phase) {
      case TurnPhase.waitingForRoll:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (actor.inJail)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: <Widget>[
                    if (actor.cash >= 50)
                      Expanded(
                        child: OutlinedButton(
                          onPressed: vm.payJailFine,
                          child: const Text('Штраф 50 ₽'),
                        ),
                      ),
                    if (actor.cash >= 50 && actor.jailFreeCards > 0)
                      const SizedBox(width: 8),
                    if (actor.jailFreeCards > 0)
                      Expanded(
                        child: OutlinedButton(
                          onPressed: vm.useJailFreeCard,
                          child: const Text('Помощь юриста'),
                        ),
                      ),
                  ],
                ),
              ),
            Row(
              children: <Widget>[
                Expanded(
                  child: FilledButton.icon(
                    onPressed: vm.rollDiceAndMove,
                    icon: const Icon(Icons.casino_rounded),
                    label: Text(
                      actor.inJail
                          ? 'Бросить на дубль'
                          : 'Бросить кубики (${actor.name})',
                    ),
                  ),
                ),
                if (vm.canInitiateTrade) ...<Widget>[
                  const SizedBox(width: 8),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 12,
                      ),
                    ),
                    onPressed: () => showTradeBuilderSheet(
                      context,
                      viewModel: vm,
                    ),
                    child: const Icon(Icons.handshake_rounded, size: 20),
                  ),
                ],
                const SizedBox(width: 8),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 12,
                    ),
                  ),
                  onPressed: () => showPlayerPortfolioSheet(
                    context,
                    viewModel: vm,
                    player: actor,
                  ),
                  child: const Icon(Icons.business_rounded, size: 20),
                ),
              ],
            ),
          ],
        );

      case TurnPhase.rolling:
      case TurnPhase.moving:
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 13),
          alignment: Alignment.center,
          child: Text(
            vm.phase == TurnPhase.rolling
                ? 'Бросок кубиков...'
                : 'Перемещение по городу Белому (${vm.die1} + ${vm.die2} = ${vm.diceTotal})...',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppTheme.goldLight,
            ),
          ),
        );

      case TurnPhase.awaitingBuyDecision:
        final tile = vm.tiles[actor.position];
        final canAfford = actor.cash >= tile.price;
        return Row(
          children: <Widget>[
            Expanded(
              flex: 3,
              child: FilledButton.icon(
                onPressed: canAfford ? vm.buyCurrentProperty : null,
                icon: const Icon(Icons.shopping_bag_rounded, size: 19),
                label: Text(
                  canAfford
                      ? 'Купить за ${tile.price} ₽'
                      : 'Недостаточно (${tile.price} ₽)',
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: OutlinedButton.icon(
                onPressed: vm.skipBuyingProperty,
                icon: const Icon(Icons.gavel_rounded, size: 18),
                label: const Text('Аукцион'),
              ),
            ),
          ],
        );

      case TurnPhase.showingEventCard:
        return SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: vm.resolveActiveEventCard,
            child: const Text('Принять'),
          ),
        );

      case TurnPhase.resolvingDebt:
        final canRecover = vm.calculateMaxLiquidatableCash(actor.id) >= 0;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              'Задолженность: ${-actor.cash} ₽. Продайте филиалы или заложите активы.',
              style: const TextStyle(
                color: Colors.redAccent,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                if (canRecover)
                  Expanded(
                    child: FilledButton(
                      onPressed: vm.autoLiquidateToCoverDebt,
                      child: const Text('Авто-погашение'),
                    ),
                  ),
                if (canRecover) const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: vm.declareBankruptcy,
                    child: const Text('Банкротство'),
                  ),
                ),
              ],
            ),
          ],
        );

      case TurnPhase.readyToEndTurn:
        return Row(
          children: <Widget>[
            Expanded(
              child: FilledButton.icon(
                onPressed: vm.endTurn,
                icon: const Icon(Icons.check_circle_outline_rounded),
                label: const Text('Завершить ход'),
              ),
            ),
            if (vm.canInitiateTrade) ...<Widget>[
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: () => showTradeBuilderSheet(
                  context,
                  viewModel: vm,
                ),
                icon: const Icon(Icons.handshake_rounded, size: 18),
                label: Text(compact ? 'Обмен' : 'Сделка'),
              ),
            ],
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: () => showPlayerPortfolioSheet(
                context,
                viewModel: vm,
                player: actor,
              ),
              icon: const Icon(Icons.apartment_rounded, size: 18),
              label: const Text('Филиалы'),
            ),
          ],
        );

      case TurnPhase.auction:
      case TurnPhase.awaitingTradeResponse:
      case TurnPhase.setup:
      case TurnPhase.gameOver:
        return const SizedBox.shrink();
    }
  }

  Widget _buildEventCardOverlay(EventCard card) {
    final isChance = card.deck == DeckType.chance;
    final accent =
        isChance ? const Color(0xFF0284C7) : const Color(0xFF0D9488);

    return Container(
      color: Colors.black54,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(22),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: accent, width: 3),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: Colors.black54,
                blurRadius: 24,
                offset: Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                card.deck.title.toUpperCase(),
                style: TextStyle(
                  color: accent,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                card.title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF0F172A),
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                card.description,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF334155),
                  fontSize: 14.5,
                  height: 1.38,
                ),
              ),
              if (widget.viewModel.canControlCurrentTurn) ...<Widget>[
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: widget.viewModel.resolveActiveEventCard,
                    child: const Text('Продолжить'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVictoryOverlay(BuildContext context) {
    final winner = widget.viewModel.winner;
    final ranked = List<Player>.of(widget.viewModel.players)
      ..sort(
        (a, b) => widget.viewModel
            .calculateNetWorth(b.id)
            .compareTo(widget.viewModel.calculateNetWorth(a.id)),
      );

    return Container(
      color: Colors.black87,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Card(
          color: AppTheme.surfaceCard,
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Icon(
                  Icons.emoji_events_rounded,
                  color: AppTheme.gold,
                  size: 54,
                ),
                const SizedBox(height: 10),
                Text(
                  'Лидер бизнеса г. Белый:\n${winner?.name ?? ""}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 16),
                for (var i = 0; i < ranked.length; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: <Widget>[
                        Text(
                          '${i + 1}. ',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        CircleAvatar(
                          radius: 10,
                          backgroundColor: ranked[i].color,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            ranked[i].name,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        Text(
                          '${widget.viewModel.calculateNetWorth(ranked[i].id)} ₽',
                          style: const TextStyle(
                            color: AppTheme.goldLight,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _goToMainMenu,
                    icon: const Icon(Icons.replay_rounded),
                    label: const Text('В главное меню'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDesktopChronicleCard(BuildContext context) {
    final entries = widget.viewModel.chronicle.take(6).toList(growable: false);
    return Card(
      color: AppTheme.bgDark,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Icon(
                  Icons.receipt_long_rounded,
                  color: AppTheme.gold,
                  size: 18,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Журнал событий',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => showChronicleSheet(
                    context,
                    viewModel: widget.viewModel,
                  ),
                  child: Text('Все (${widget.viewModel.chronicle.length})'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            for (final entry in entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: ChronicleEntryCard(
                  entry: entry,
                  compact: true,
                  onTapTile: entry.tileIndex == null
                      ? null
                      : () => widget.viewModel.selectTile(entry.tileIndex),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _confirmFinishByNetWorth(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceCard,
        title: const Text('Подвести итоги партии?'),
        content: const Text(
          'Победителем будет объявлен участник с наибольшим совокупным капиталом (наличные + стоимость всех объектов и филиалов в городе Белый).',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Продолжить игру'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              widget.viewModel.finishMatchByNetWorth();
            },
            child: const Text('Подвести итоги'),
          ),
        ],
      ),
    );
  }
}
