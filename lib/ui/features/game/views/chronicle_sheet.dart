import 'package:flutter/material.dart';

import '../../../../domain/models/chronicle_entry.dart';
import '../../../core/app_theme.dart';
import '../view_models/game_view_model.dart';

enum _ChronicleFilter {
  all('Все'),
  finance('Сделки и аренда'),
  moves('Ходы и полиция'),
  cards('События');

  const _ChronicleFilter(this.label);
  final String label;

  bool matches(ChronicleEntry entry) {
    switch (this) {
      case _ChronicleFilter.all:
        return true;
      case _ChronicleFilter.finance:
        return entry.category == ChronicleCategory.purchase ||
            entry.category == ChronicleCategory.rent ||
            entry.category == ChronicleCategory.building ||
            entry.category == ChronicleCategory.tax;
      case _ChronicleFilter.moves:
        return entry.category == ChronicleCategory.move ||
            entry.category == ChronicleCategory.jail;
      case _ChronicleFilter.cards:
        return entry.category == ChronicleCategory.card ||
            entry.category == ChronicleCategory.system;
    }
  }
}

void showChronicleSheet(
  BuildContext context, {
  required GameViewModel viewModel,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) {
      return _ChronicleSheetBody(viewModel: viewModel);
    },
  );
}

class _ChronicleSheetBody extends StatefulWidget {
  const _ChronicleSheetBody({required this.viewModel});

  final GameViewModel viewModel;

  @override
  State<_ChronicleSheetBody> createState() => _ChronicleSheetBodyState();
}

class _ChronicleSheetBodyState extends State<_ChronicleSheetBody> {
  _ChronicleFilter _filter = _ChronicleFilter.all;

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.76,
      minChildSize: 0.48,
      maxChildSize: 0.92,
      builder: (context, scrollController) {
        return ListenableBuilder(
          listenable: widget.viewModel,
          builder: (context, _) {
            final filtered = widget.viewModel.chronicle
                .where(_filter.matches)
                .toList(growable: false);

            return SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const SizedBox(height: 10),
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 12, 12, 6),
                    child: Row(
                      children: <Widget>[
                        const Icon(
                          Icons.receipt_long_rounded,
                          color: AppTheme.gold,
                          size: 24,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              const Text(
                                'Журнал событий',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              Text(
                                'Подробная лента ходов, аренды и сделок (${widget.viewModel.chronicle.length})',
                                style: const TextStyle(
                                  fontSize: 12,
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
                  SizedBox(
                    height: 42,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      scrollDirection: Axis.horizontal,
                      itemCount: _ChronicleFilter.values.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final item = _ChronicleFilter.values[index];
                        return ChoiceChip(
                          label: Text(item.label),
                          selected: _filter == item,
                          onSelected: (_) => setState(() => _filter = item),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: filtered.isEmpty
                        ? const Center(
                            child: Text(
                              'В этой категории пока нет событий.',
                              style: TextStyle(color: AppTheme.mutedText),
                            ),
                          )
                        : ListView.separated(
                            controller: scrollController,
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                            itemCount: filtered.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final entry = filtered[index];
                              return ChronicleEntryCard(
                                entry: entry,
                                onTapTile: entry.tileIndex == null
                                    ? null
                                    : () {
                                        widget.viewModel
                                            .selectTile(entry.tileIndex);
                                        Navigator.of(context).pop();
                                      },
                              );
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
  }
}

class ChronicleEntryCard extends StatelessWidget {
  const ChronicleEntryCard({
    super.key,
    required this.entry,
    this.compact = false,
    this.onTapTile,
  });

  final ChronicleEntry entry;
  final bool compact;
  final VoidCallback? onTapTile;

  @override
  Widget build(BuildContext context) {
    final accent = entry.category.accentColor;
    final actorColor = entry.actorColor;

    return InkWell(
      onTap: onTapTile,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: EdgeInsets.all(compact ? 10 : 12),
        decoration: BoxDecoration(
          color: AppTheme.surfaceElevated,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: accent.withValues(alpha: 0.35),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(entry.category.icon, size: 13, color: accent),
                      const SizedBox(width: 4),
                      Text(
                        entry.category.label,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: accent,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  'Круг ${entry.turnNumber}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.mutedText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                if (entry.amountBadge != null)
                  _AmountBadgePill(
                    text: entry.amountBadge!,
                    isPositive: entry.isPositiveAmount,
                  ),
              ],
            ),
            if (entry.actorName != null) ...<Widget>[
              const SizedBox(height: 6),
              Row(
                children: <Widget>[
                  CircleAvatar(
                    radius: 5.5,
                    backgroundColor: actorColor ?? AppTheme.gold,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      entry.actorName!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.goldLight,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 4),
            Text(
              entry.title,
              style: TextStyle(
                fontSize: compact ? 13 : 14,
                fontWeight: FontWeight.w800,
                color: AppTheme.ivory,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              entry.details,
              style: TextStyle(
                fontSize: compact ? 11.8 : 12.6,
                height: 1.34,
                color: AppTheme.mutedText,
              ),
            ),
            if (entry.balanceAfter != null || onTapTile != null) ...<Widget>[
              const SizedBox(height: 6),
              Row(
                children: <Widget>[
                  if (entry.balanceAfter != null)
                    Text(
                      'Баланс после события: ${entry.balanceAfter} млн',
                      style: TextStyle(
                        fontSize: 11.2,
                        fontWeight: FontWeight.w700,
                        color: (entry.balanceAfter ?? 0) < 0
                            ? Colors.redAccent
                            : Colors.white70,
                      ),
                    ),
                  const Spacer(),
                  if (onTapTile != null)
                    const Text(
                      'Показать на поле →',
                      style: TextStyle(
                        fontSize: 11.2,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.goldLight,
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AmountBadgePill extends StatelessWidget {
  const _AmountBadgePill({
    required this.text,
    required this.isPositive,
  });

  final String text;
  final bool? isPositive;

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color fg;
    if (isPositive == true) {
      bg = const Color(0x334CAF50);
      fg = const Color(0xFF81C784);
    } else if (isPositive == false) {
      bg = const Color(0x33E53935);
      fg = const Color(0xFFFF8A80);
    } else {
      bg = Colors.white12;
      fg = AppTheme.ivory;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w900,
          color: fg,
        ),
      ),
    );
  }
}
