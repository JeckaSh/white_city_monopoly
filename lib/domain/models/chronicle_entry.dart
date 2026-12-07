import 'package:flutter/material.dart';

enum ChronicleCategory {
  move('Ход', Icons.directions_walk_rounded, Color(0xFF64B5F6)),
  purchase('Сделка', Icons.shopping_bag_rounded, Color(0xFF81C784)),
  rent('Рента', Icons.swap_horiz_rounded, Color(0xFFFFB74D)),
  building('Стройка', Icons.home_work_rounded, Color(0xFFAED581)),
  card('Известие', Icons.mail_rounded, Color(0xFFFF8A65)),
  tax('Казна и сборы', Icons.account_balance_rounded, Color(0xFFE57373)),
  jail('Гауптвахта', Icons.gavel_rounded, Color(0xFFBA68C8)),
  system('Партия', Icons.castle_rounded, Color(0xFFD4AF37));

  const ChronicleCategory(this.label, this.icon, this.accentColor);

  final String label;
  final IconData icon;
  final Color accentColor;
}

class ChronicleEntry {
  const ChronicleEntry({
    required this.turnNumber,
    required this.category,
    required this.title,
    required this.details,
    this.actorName,
    this.actorColorValue,
    this.amountBadge,
    this.isPositiveAmount,
    this.balanceAfter,
    this.tileIndex,
  });

  factory ChronicleEntry.fromJson(Map<String, dynamic> json) {
    final catIdx = (json['category'] as int?) ?? ChronicleCategory.system.index;
    return ChronicleEntry(
      turnNumber: (json['turnNumber'] as int?) ?? 1,
      category: ChronicleCategory
          .values[catIdx.clamp(0, ChronicleCategory.values.length - 1)],
      title: (json['title'] as String?) ?? '',
      details: (json['details'] as String?) ?? '',
      actorName: json['actorName'] as String?,
      actorColorValue: json['actorColorValue'] as int?,
      amountBadge: json['amountBadge'] as String?,
      isPositiveAmount: json['isPositiveAmount'] as bool?,
      balanceAfter: json['balanceAfter'] as int?,
      tileIndex: json['tileIndex'] as int?,
    );
  }

  final int turnNumber;
  final ChronicleCategory category;
  final String title;
  final String details;
  final String? actorName;
  final int? actorColorValue;

  /// Human-readable financial delta, e.g. "-120 ₽", "+200 ₽", "-50 ₽ → ИИ".
  final String? amountBadge;
  final bool? isPositiveAmount;
  final int? balanceAfter;
  final int? tileIndex;

  Color? get actorColor =>
      actorColorValue != null ? Color(actorColorValue!) : null;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'turnNumber': turnNumber,
        'category': category.index,
        'title': title,
        'details': details,
        'actorName': actorName,
        'actorColorValue': actorColorValue,
        'amountBadge': amountBadge,
        'isPositiveAmount': isPositiveAmount,
        'balanceAfter': balanceAfter,
        'tileIndex': tileIndex,
      };
}
