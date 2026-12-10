import 'package:flutter/material.dart';

enum TokenKind {
  car('Авто', Icons.directions_car_filled_rounded),
  business('Бизнес', Icons.business_center_rounded),
  boat('Катер', Icons.directions_boat_filled_rounded),
  gadget('Смартфон', Icons.smartphone_rounded),
  plane('Самолёт', Icons.flight_rounded),
  tycoon('Магнат', Icons.diamond_rounded);

  const TokenKind(this.label, this.icon);

  final String label;
  final IconData icon;
}

class PlayerConfig {
  const PlayerConfig({
    required this.name,
    required this.isBot,
    required this.colorValue,
    required this.token,
  });

  final String name;
  final bool isBot;
  final int colorValue;
  final TokenKind token;

  Color get color => Color(colorValue);
}

class Player {
  const Player({
    required this.id,
    required this.name,
    required this.isBot,
    required this.colorValue,
    required this.token,
    this.cash = 1500,
    this.position = 0,
    this.inJail = false,
    this.jailTurns = 0,
    this.jailFreeCards = 0,
    this.isBankrupt = false,
  });

  factory Player.fromJson(Map<String, dynamic> json) {
    final tokenIndex = (json['token'] as int?) ?? 0;
    return Player(
      id: json['id'] as String,
      name: json['name'] as String,
      isBot: (json['isBot'] as bool?) ?? false,
      colorValue: json['colorValue'] as int,
      token: TokenKind.values[tokenIndex.clamp(0, TokenKind.values.length - 1)],
      cash: (json['cash'] as int?) ?? 1500,
      position: (json['position'] as int?) ?? 0,
      inJail: (json['inJail'] as bool?) ?? false,
      jailTurns: (json['jailTurns'] as int?) ?? 0,
      jailFreeCards: (json['jailFreeCards'] as int?) ?? 0,
      isBankrupt: (json['isBankrupt'] as bool?) ?? false,
    );
  }

  final String id;
  final String name;
  final bool isBot;
  final int colorValue;
  final TokenKind token;
  final int cash;
  final int position;
  final bool inJail;
  final int jailTurns;
  final int jailFreeCards;
  final bool isBankrupt;

  Color get color => Color(colorValue);

  Player copyWith({
    String? name,
    int? cash,
    int? position,
    bool? inJail,
    int? jailTurns,
    int? jailFreeCards,
    bool? isBankrupt,
  }) {
    return Player(
      id: id,
      name: name ?? this.name,
      isBot: isBot,
      colorValue: colorValue,
      token: token,
      cash: cash ?? this.cash,
      position: position ?? this.position,
      inJail: inJail ?? this.inJail,
      jailTurns: jailTurns ?? this.jailTurns,
      jailFreeCards: jailFreeCards ?? this.jailFreeCards,
      isBankrupt: isBankrupt ?? this.isBankrupt,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'isBot': isBot,
        'colorValue': colorValue,
        'token': token.index,
        'cash': cash,
        'position': position,
        'inJail': inJail,
        'jailTurns': jailTurns,
        'jailFreeCards': jailFreeCards,
        'isBankrupt': isBankrupt,
      };
}
