import 'package:flutter/material.dart';

enum ChronicleCategory {
  move('Ход', Icons.directions_car_rounded, Color(0xFF38BDF8)),
  purchase('Сделка', Icons.shopping_bag_rounded, Color(0xFF34D399)),
  rent('Аренда', Icons.swap_horiz_rounded, Color(0xFFFBBF24)),
  building('Развитие', Icons.apartment_rounded, Color(0xFFA3E635)),
  card('Событие', Icons.notifications_active_rounded, Color(0xFFFB923C)),
  tax('Налоги и бюджет', Icons.account_balance_rounded, Color(0xFFF87171)),
  jail('Полиция', Icons.local_police_rounded, Color(0xFFC084FC)),
  system('Партия', Icons.location_city_rounded, Color(0xFF38BDF8));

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

  /// Human-readable financial delta, e.g. "-120 млн", "+200 млн", "-50 млн → ИИ".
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
