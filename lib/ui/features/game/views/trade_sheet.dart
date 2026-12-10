import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../domain/models/board_tile.dart';
import '../../../../domain/models/player.dart';
import '../../../../domain/models/trade_and_auction_models.dart';
import '../../../core/app_theme.dart';
import '../view_models/game_view_model.dart';

void showTradeBuilderSheet(
  BuildContext context, {
  required GameViewModel viewModel,
  String? initialPartnerId,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) {
      return _TradeBuilderSheetBody(
        viewModel: viewModel,
        initialPartnerId: initialPartnerId,
      );
    },
  );
}

class _TradeBuilderSheetBody extends StatefulWidget {
  const _TradeBuilderSheetBody({
    required this.viewModel,
    this.initialPartnerId,
  });

  final GameViewModel viewModel;
  final String? initialPartnerId;

  @override
  State<_TradeBuilderSheetBody> createState() => _TradeBuilderSheetBodyState();
}

class _TradeBuilderSheetBodyState extends State<_TradeBuilderSheetBody> {
  String? _partnerId;
  int _activeSideTab = 0; // 0 = Вы отдаёте, 1 = Вы просите
  final Set<int> _offeredTiles = <int>{};
  final Set<int> _requestedTiles = <int>{};
  int _offeredCash = 0;
  int _requestedCash = 0;
  int _offeredJailCards = 0;
  int _requestedJailCards = 0;

  List<Player> get _partners {
    final me = widget.viewModel.currentPlayer;
    if (me == null) return const <Player>[];
    return widget.viewModel.players
        .where((p) => !p.isBankrupt && p.id != me.id)
        .toList(growable: false);
  }

  @override
  void initState() {
    super.initState();
    final available = _partners;
    if (widget.initialPartnerId != null &&
        available.any((p) => p.id == widget.initialPartnerId)) {
      _partnerId = widget.initialPartnerId;
    } else if (available.isNotEmpty) {
      _partnerId = available.first.id;
    }
  }

  void _selectPartner(String id) {
    if (_partnerId == id) return;
    setState(() {
      _partnerId = id;
      _requestedTiles.clear();
      _requestedCash = 0;
      _requestedJailCards = 0;
    });
  }

  TradeOffer? _buildOffer() {
    final me = widget.viewModel.currentPlayer;
    final partner = widget.viewModel.playerById(_partnerId);
    if (me == null || partner == null) return null;
    return TradeOffer(
      proposerId: me.id,
      recipientId: partner.id,
      offeredTileIndices: _offeredTiles.toList()..sort(),
      requestedTileIndices: _requestedTiles.toList()..sort(),
      offeredCash: _offeredCash.clamp(0, me.cash),
      requestedCash: _requestedCash.clamp(0, partner.cash),
      offeredJailCards: _offeredJailCards.clamp(0, me.jailFreeCards),
      requestedJailCards: _requestedJailCards.clamp(0, partner.jailFreeCards),
    );
  }

  bool _completesMonopolyFor({
    required String receiverId,
    required BoardTile tile,
    required Set<int> incomingSelection,
  }) {
    final group = tile.group;
    if (group == null) return false;
    final groupTiles = widget.viewModel.tiles
        .where((t) => t.group == group)
        .toList(growable: false);
    return groupTiles.every(
      (t) =>
          t.index == tile.index ||
          incomingSelection.contains(t.index) ||
          widget.viewModel.propertyStateOf(t.index).ownerId == receiverId,
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final me = vm.currentPlayer;
    final partners = _partners;
    final partner = vm.playerById(_partnerId);

    if (me == null || partner == null || partners.isEmpty) {
      return const SafeArea(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('Нет доступных партнёров для обмена.'),
        ),
      );
    }

    final myTradable = vm.tradablePropertiesOf(me.id);
    final theirTradable = vm.tradablePropertiesOf(partner.id);
    final draftOffer = _buildOffer();
    final canSubmit = draftOffer != null && vm.isTradeOfferValid(draftOffer);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.84,
      minChildSize: 0.55,
      maxChildSize: 0.94,
      builder: (context, scrollController) {
        return SafeArea(
          child: Column(
            children: <Widget>[
              const SizedBox(height: 10),
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 10, 10, 6),
                child: Row(
                  children: <Widget>[
                    const Icon(
                      Icons.handshake_rounded,
                      color: AppTheme.gold,
                      size: 24,
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Заключить сделку',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            'Обмен свободными от филиалов объектами, деньгами и картами юриста',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: AppTheme.mutedText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              // Partner selector
              SizedBox(
                height: 44,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: partners.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final p = partners[index];
                    final selected = p.id == partner.id;
                    return ChoiceChip(
                      avatar: CircleAvatar(
                        backgroundColor: p.color,
                        radius: 9,
                        child: Icon(
                          p.token.icon,
                          size: 11,
                          color: Colors.white,
                        ),
                      ),
                      label: Text('${p.name} (${p.cash} млн)'),
                      selected: selected,
                      onSelected: (_) => _selectPartner(p.id),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SegmentedButton<int>(
                  showSelectedIcon: false,
                  segments: <ButtonSegment<int>>[
                    ButtonSegment<int>(
                      value: 0,
                      icon: const Icon(Icons.upload_rounded, size: 17),
                      label: Text(
                        'Вы отдаёте (${_offeredTiles.length}${_offeredCash > 0 ? " + $_offeredCash млн" : ""})',
                      ),
                    ),
                    ButtonSegment<int>(
                      value: 1,
                      icon: const Icon(Icons.download_rounded, size: 17),
                      label: Text(
                        'Вы просите (${_requestedTiles.length}${_requestedCash > 0 ? " + $_requestedCash млн" : ""})',
                      ),
                    ),
                  ],
                  selected: <int>{_activeSideTab},
                  onSelectionChanged: (s) =>
                      setState(() => _activeSideTab = s.first),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  children: <Widget>[
                    if (_activeSideTab == 0)
                      _buildSideEditor(
                        owner: me,
                        receiverId: partner.id,
                        tradableTiles: myTradable,
                        selectedTiles: _offeredTiles,
                        cash: _offeredCash,
                        onCashChanged: (v) => setState(() => _offeredCash = v),
                        jailCards: _offeredJailCards,
                        onJailCardsChanged: (v) =>
                            setState(() => _offeredJailCards = v),
                        emptyHint:
                            'У вас пока нет объектов без филиалов для обмена.',
                      )
                    else
                      _buildSideEditor(
                        owner: partner,
                        receiverId: me.id,
                        tradableTiles: theirTradable,
                        selectedTiles: _requestedTiles,
                        cash: _requestedCash,
                        onCashChanged: (v) =>
                            setState(() => _requestedCash = v),
                        jailCards: _requestedJailCards,
                        onJailCardsChanged: (v) =>
                            setState(() => _requestedJailCards = v),
                        emptyHint:
                            'У игрока ${partner.name} пока нет объектов без филиалов.',
                      ),
                  ],
                ),
              ),
              // Live Deal Summary & Submit Dock
              Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                decoration: const BoxDecoration(
                  color: AppTheme.bgDark,
                  border: Border(top: BorderSide(color: Colors.white12)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: _buildMiniSummaryBox(
                            label: 'Отдаёте',
                            tilesCount: _offeredTiles.length,
                            cash: _offeredCash,
                            cards: _offeredJailCards,
                            accent: const Color(0xFFFB923C),
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 8),
                          child: Icon(
                            Icons.swap_horiz_rounded,
                            color: AppTheme.goldLight,
                          ),
                        ),
                        Expanded(
                          child: _buildMiniSummaryBox(
                            label: 'Получаете',
                            tilesCount: _requestedTiles.length,
                            cash: _requestedCash,
                            cards: _requestedJailCards,
                            accent: const Color(0xFF34D399),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: canSubmit
                            ? () {
                                Navigator.of(context).pop();
                                vm.proposeTrade(draftOffer);
                              }
                            : null,
                        icon: const Icon(Icons.send_rounded, size: 18),
                        label: Text(
                          canSubmit
                              ? 'Предложить сделку игроку ${partner.name}'
                              : 'Выберите хотя бы один объект или карту для обмена',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSideEditor({
    required Player owner,
    required String receiverId,
    required List<BoardTile> tradableTiles,
    required Set<int> selectedTiles,
    required int cash,
    required ValueChanged<int> onCashChanged,
    required int jailCards,
    required ValueChanged<int> onJailCardsChanged,
    required String emptyHint,
  }) {
    final maxCash = max(0, owner.cash);
    final clampedCash = cash.clamp(0, maxCash);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        // Cash card
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppTheme.surfaceElevated,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    'Доплата деньгами (доступно ${owner.cash} млн)',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.mutedText,
                    ),
                  ),
                  Text(
                    '$clampedCash млн',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.goldLight,
                    ),
                  ),
                ],
              ),
              if (maxCash >= 10) ...<Widget>[
                Slider(
                  value: clampedCash.toDouble(),
                  min: 0,
                  max: maxCash.toDouble(),
                  divisions: max(1, maxCash ~/ 10),
                  onChanged: (v) => onCashChanged((v ~/ 10) * 10),
                ),
                Wrap(
                  spacing: 6,
                  children: <Widget>[
                    ActionChip(
                      visualDensity: VisualDensity.compact,
                      label: const Text('0 млн'),
                      onPressed: () => onCashChanged(0),
                    ),
                    ActionChip(
                      visualDensity: VisualDensity.compact,
                      label: const Text('-50 млн'),
                      onPressed: () =>
                          onCashChanged((clampedCash - 50).clamp(0, maxCash)),
                    ),
                    ActionChip(
                      visualDensity: VisualDensity.compact,
                      label: const Text('+50 млн'),
                      onPressed: () =>
                          onCashChanged((clampedCash + 50).clamp(0, maxCash)),
                    ),
                    ActionChip(
                      visualDensity: VisualDensity.compact,
                      label: const Text('+100 млн'),
                      onPressed: () =>
                          onCashChanged((clampedCash + 100).clamp(0, maxCash)),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        if (owner.jailFreeCards > 0) ...<Widget>[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.surfaceElevated,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: <Widget>[
                const Icon(
                  Icons.gavel_rounded,
                  color: AppTheme.goldLight,
                  size: 19,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Карты помощи юриста (всего ${owner.jailFreeCards})',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: jailCards > 0
                      ? () => onJailCardsChanged(jailCards - 1)
                      : null,
                  icon: const Icon(Icons.remove_circle_outline_rounded),
                ),
                Text(
                  '$jailCards',
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: jailCards < owner.jailFreeCards
                      ? () => onJailCardsChanged(jailCards + 1)
                      : null,
                  icon: const Icon(Icons.add_circle_outline_rounded),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        Text(
          'Доступные объекты (${tradableTiles.length})',
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 13.5,
          ),
        ),
        const SizedBox(height: 8),
        if (tradableTiles.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.surfaceElevated,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              emptyHint,
              style: const TextStyle(color: AppTheme.mutedText, fontSize: 13),
            ),
          )
        else
          for (final tile in tradableTiles)
            _buildTradableTileCard(
              tile: tile,
              isSelected: selectedTiles.contains(tile.index),
              completesMonopoly: _completesMonopolyFor(
                receiverId: receiverId,
                tile: tile,
                incomingSelection: selectedTiles,
              ),
              onToggle: () {
                setState(() {
                  if (selectedTiles.contains(tile.index)) {
                    selectedTiles.remove(tile.index);
                  } else {
                    selectedTiles.add(tile.index);
                  }
                });
              },
            ),
      ],
    );
  }

  Widget _buildTradableTileCard({
    required BoardTile tile,
    required bool isSelected,
    required bool completesMonopoly,
    required VoidCallback onToggle,
  }) {
    final state = widget.viewModel.propertyStateOf(tile.index);
    final groupColor = tile.group?.color ?? const Color(0xFF0D9488);

    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: onToggle,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
          decoration: BoxDecoration(
            color: isSelected
                ? AppTheme.gold.withValues(alpha: 0.16)
                : AppTheme.surfaceElevated,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: isSelected ? AppTheme.gold : Colors.white12,
              width: isSelected ? 1.8 : 1,
            ),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 12,
                height: 34,
                decoration: BoxDecoration(
                  color: groupColor,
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
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                    ),
                    Row(
                      children: <Widget>[
                        Text(
                          'Цена ${tile.price} млн${state.isMortgaged ? " • В залоге" : ""}',
                          style: const TextStyle(
                            color: AppTheme.mutedText,
                            fontSize: 11.5,
                          ),
                        ),
                        if (completesMonopoly) ...<Widget>[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0x33FBBF24),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              '★ Монополия!',
                              style: TextStyle(
                                color: Color(0xFFFBBF24),
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              Icon(
                isSelected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: isSelected ? AppTheme.gold : Colors.white38,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMiniSummaryBox({
    required String label,
    required int tilesCount,
    required int cash,
    required int cards,
    required Color accent,
  }) {
    final parts = <String>[];
    if (tilesCount > 0) parts.add('объектов: $tilesCount');
    if (cash > 0) parts.add('$cash млн');
    if (cards > 0) parts.add('юрист: $cards');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: accent.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label.toUpperCase(),
            style: TextStyle(
              color: accent,
              fontSize: 10,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.7,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            parts.isEmpty ? 'Ничего' : parts.join(' + '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Live overlay shown on the board when a trade offer is awaiting response.
class IncomingTradeOverlayCard extends StatelessWidget {
  const IncomingTradeOverlayCard({
    super.key,
    required this.viewModel,
  });

  final GameViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final offer = viewModel.activeTradeOffer;
    if (offer == null) return const SizedBox.shrink();

    final proposer = viewModel.playerById(offer.proposerId);
    final recipient = viewModel.playerById(offer.recipientId);
    if (proposer == null || recipient == null) return const SizedBox.shrink();

    final canRespond = viewModel.canRespondToActiveTrade;
    final canCancel = viewModel.canCancelActiveTrade;

    return Container(
      color: Colors.black54,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(14),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppTheme.surfaceCard,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFF10B981), width: 2.4),
              boxShadow: const <BoxShadow>[
                BoxShadow(
                  color: Colors.black54,
                  blurRadius: 26,
                  offset: Offset(0, 12),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Icon(
                      Icons.handshake_rounded,
                      color: Color(0xFF34D399),
                      size: 22,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'ПРЕДЛОЖЕНИЕ СДЕЛКИ',
                      style: TextStyle(
                        color: Color(0xFF34D399),
                        fontWeight: FontWeight.w900,
                        fontSize: 13.5,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${proposer.name} предлагает обмен игроку ${recipient.name}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),
                _buildOfferBundleBox(
                  title: '${proposer.name} отдаёт:',
                  accent: proposer.color,
                  tileIndices: offer.offeredTileIndices,
                  cash: offer.offeredCash,
                  jailCards: offer.offeredJailCards,
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 6),
                  child: Icon(
                    Icons.swap_vert_rounded,
                    color: AppTheme.goldLight,
                    size: 22,
                  ),
                ),
                _buildOfferBundleBox(
                  title: '${recipient.name} отдаёт взамен:',
                  accent: recipient.color,
                  tileIndices: offer.requestedTileIndices,
                  cash: offer.requestedCash,
                  jailCards: offer.requestedJailCards,
                ),
                const SizedBox(height: 16),
                if (canRespond)
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: viewModel.declineActiveTrade,
                          icon: const Icon(Icons.close_rounded, size: 18),
                          label: const Text('Отклонить'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: viewModel.acceptActiveTrade,
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF10B981),
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.check_rounded, size: 18),
                          label: const Text('Подписать'),
                        ),
                      ),
                    ],
                  )
                else
                  Column(
                    children: <Widget>[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 11,
                        ),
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
                              child:
                                  CircularProgressIndicator(strokeWidth: 2.2),
                            ),
                            const SizedBox(width: 10),
                            Flexible(
                              child: Text(
                                recipient.isBot
                                    ? '${recipient.name} (ИИ) оценивает выгоду сделки...'
                                    : 'Ожидание ответа игрока ${recipient.name}...',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (canCancel && !recipient.isBot) ...<Widget>[
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: viewModel.cancelActiveTrade,
                          child: const Text('Отозвать предложение'),
                        ),
                      ],
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOfferBundleBox({
    required String title,
    required Color accent,
    required List<int> tileIndices,
    required int cash,
    required int jailCards,
  }) {
    final isEmpty = tileIndices.isEmpty && cash <= 0 && jailCards <= 0;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.bgDark,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.55)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: AppTheme.mutedText,
            ),
          ),
          const SizedBox(height: 6),
          if (isEmpty)
            const Text(
              'Без активов (подарок / выкуп за деньги)',
              style: TextStyle(fontSize: 12.5, color: Colors.white54),
            )
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                if (cash > 0)
                  _pill(
                    icon: Icons.payments_rounded,
                    label: '$cash млн',
                    color: const Color(0xFF34D399),
                  ),
                if (jailCards > 0)
                  _pill(
                    icon: Icons.gavel_rounded,
                    label: 'Карта юриста ×$jailCards',
                    color: const Color(0xFFC084FC),
                  ),
                for (final idx in tileIndices)
                  _pill(
                    icon: Icons.location_on_rounded,
                    label:
                        '${viewModel.tiles[idx].name} (${viewModel.tiles[idx].price} млн)',
                    color:
                        viewModel.tiles[idx].group?.color ?? AppTheme.goldLight,
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _pill({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.65)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
