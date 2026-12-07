import 'package:flutter/material.dart';

enum TileType {
  start,
  street,
  transport,
  utility,
  tax,
  chance,
  chest,
  jail,
  freeParking,
  goToJail,
}

enum DistrictGroup {
  brown(Color(0xFF795548), 'Заречье и окраины'),
  lightBlue(Color(0xFF29B6F6), 'Памятные улицы'),
  pink(Color(0xFFEC407A), 'Уездное просвещение'),
  orange(Color(0xFFFF9800), 'Городской досуг'),
  red(Color(0xFFE53935), 'Исторический центр'),
  yellow(Color(0xFFFBC02D), 'Духовное наследие'),
  green(Color(0xFF2E7D32), 'Рубежи славы'),
  darkBlue(Color(0xFF1565C0), 'Бельская твердыня');

  const DistrictGroup(this.color, this.title);

  final Color color;
  final String title;
}

class BoardTile {
  const BoardTile({
    required this.index,
    required this.name,
    required this.shortName,
    required this.type,
    required this.historyNote,
    this.group,
    this.price = 0,
    this.houseCost = 0,
    this.rents = const <int>[],
    this.taxAmount = 0,
  });

  final int index;
  final String name;
  final String shortName;
  final TileType type;
  final String historyNote;
  final DistrictGroup? group;
  final int price;
  final int houseCost;

  /// For streets: [base, 1 house, 2 houses, 3 houses, 4 houses, hotel (5)].
  final List<int> rents;
  final int taxAmount;

  bool get isPurchasable =>
      type == TileType.street ||
      type == TileType.transport ||
      type == TileType.utility;

  int get mortgageValue => price ~/ 2;

  int get unmortgageCost => (mortgageValue * 1.1).round();
}

class PropertyState {
  const PropertyState({
    required this.tileIndex,
    this.ownerId,
    this.level = 0,
    this.isMortgaged = false,
  });

  factory PropertyState.fromJson(Map<String, dynamic> json) {
    return PropertyState(
      tileIndex: json['tileIndex'] as int,
      ownerId: json['ownerId'] as String?,
      level: (json['level'] as int?) ?? 0,
      isMortgaged: (json['isMortgaged'] as bool?) ?? false,
    );
  }

  final int tileIndex;
  final String? ownerId;

  /// 0 = no buildings, 1..4 = усадьбы, 5 = гостиный двор (hotel).
  final int level;
  final bool isMortgaged;

  PropertyState copyWith({
    String? ownerId,
    bool clearOwner = false,
    int? level,
    bool? isMortgaged,
  }) {
    return PropertyState(
      tileIndex: tileIndex,
      ownerId: clearOwner ? null : (ownerId ?? this.ownerId),
      level: level ?? this.level,
      isMortgaged: isMortgaged ?? this.isMortgaged,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'tileIndex': tileIndex,
        'ownerId': ownerId,
        'level': level,
        'isMortgaged': isMortgaged,
      };
}
