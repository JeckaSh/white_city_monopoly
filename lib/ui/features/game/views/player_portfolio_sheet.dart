import 'package:flutter/material.dart';

import '../../../../domain/models/player.dart';
import '../../../core/app_theme.dart';
import '../view_models/game_view_model.dart';
import 'chronicle_sheet.dart';
import 'tile_details_sheet.dart';
import 'trade_sheet.dart';

void showPlayerPortfolioSheet(
  BuildContext context, {
  required GameViewModel viewModel,
  required Player player,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) {
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        minChildSize: 0.45,
        maxChildSize: 0.92,
        builder: (context, scrollController) {
          return ListenableBuilder(
            listenable: viewModel,
            builder: (context, _) {
              final refreshed = viewModel.playerById(player.id) ?? player;
              final owned = viewModel.ownedPropertiesOf(refreshed.id);
              final netWorth = viewModel.calculateNetWorth(refreshed.id);
              final playerEvents = viewModel.chronicle
                  .where((e) => e.actorName == refreshed.name)
                  .take(10)
                  .toList(growable: false);

              return SafeArea(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
                  children: <Widget>[
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white24,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: <Widget>[
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: refreshed.color,
                          child: Icon(
                            refreshed.token.icon,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                refreshed.name,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              Text(
                                'Наличные: ${refreshed.cash} млн • Капитал: $netWorth млн',
                                style: const TextStyle(
                                  color: AppTheme.goldLight,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (refreshed.jailFreeCards > 0)
                          Chip(
                            label: Text('Юристов: ${refreshed.jailFreeCards}'),
                          ),
                      ],
                    ),
                    if (viewModel.canInitiateTrade &&
                        !refreshed.isBankrupt &&
                        refreshed.id != viewModel.currentPlayer?.id) ...<Widget>[
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () {
                            Navigator.of(ctx).pop();
                            showTradeBuilderSheet(
                              context,
                              viewModel: viewModel,
                              initialPartnerId: refreshed.id,
                            );
                          },
                          icon: const Icon(Icons.handshake_rounded, size: 19),
                          label: Text('Предложить сделку (${refreshed.name})'),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Text(
                      'Активы в городе Белый (${owned.length})',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (owned.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceElevated,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Text(
                          'Пока нет приобретённых объектов.',
                          style: TextStyle(color: AppTheme.mutedText),
                        ),
                      )
                    else
                      for (final tile in owned)
                        Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          color: AppTheme.surfaceElevated,
                          child: ListTile(
                            onTap: () {
                              viewModel.selectTile(tile.index);
                              Navigator.of(ctx).pop();
                              showTileDetailsSheet(
                                context,
                                viewModel: viewModel,
                                tileIndex: tile.index,
                              );
                            },
                            leading: Container(
                              width: 16,
                              height: 36,
                              decoration: BoxDecoration(
                                color: tile.group?.color ?? Colors.teal,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            title: Text(
                              tile.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                            subtitle: Text(
                              _propertySubtitle(viewModel, tile.index),
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.mutedText,
                              ),
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                          ),
                        ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Text(
                          'Последние действия: ${refreshed.name}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            Navigator.of(ctx).pop();
                            showChronicleSheet(context, viewModel: viewModel);
                          },
                          child: const Text('Весь журнал'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (playerEvents.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceElevated,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Text(
                          'У этого игрока пока не было ходов.',
                          style: TextStyle(color: AppTheme.mutedText),
                        ),
                      )
                    else
                      for (final entry in playerEvents)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: ChronicleEntryCard(
                            entry: entry,
                            compact: true,
                            onTapTile: entry.tileIndex == null
                                ? null
                                : () {
                                    viewModel.selectTile(entry.tileIndex);
                                    Navigator.of(ctx).pop();
                                  },
                          ),
                        ),
                  ],
                ),
              );
            },
          );
        },
      );
    },
  );
}

String _propertySubtitle(GameViewModel vm, int tileIndex) {
  final state = vm.propertyStateOf(tileIndex);
  if (state.isMortgaged) return 'В залоге';
  final rent = vm.calculateRent(tileIndex);
  if (state.level == 5) return 'Бизнес-центр ★ • Аренда $rent млн';
  if (state.level > 0) return 'Филиалов: ${state.level} • Аренда $rent млн';
  return 'Аренда: $rent млн';
}
