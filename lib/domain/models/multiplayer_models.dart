import 'package:flutter/material.dart';

import 'player.dart';

enum MultiplayerStatus {
  idle,
  connecting,
  inLobby,
  inMatch,
  error,
}

class LobbySlot {
  const LobbySlot({
    required this.slotId,
    required this.name,
    required this.isBot,
    required this.isHost,
    required this.colorValue,
    required this.token,
    this.peerId,
  });

  factory LobbySlot.fromJson(Map<String, dynamic> json) {
    final tokenIdx = (json['token'] as int?) ?? 0;
    return LobbySlot(
      slotId: json['slotId'] as String,
      peerId: json['peerId'] as String?,
      name: json['name'] as String,
      isBot: (json['isBot'] as bool?) ?? false,
      isHost: (json['isHost'] as bool?) ?? false,
      colorValue: json['colorValue'] as int,
      token: TokenKind.values[tokenIdx.clamp(0, TokenKind.values.length - 1)],
    );
  }

  final String slotId;
  final String? peerId;
  final String name;
  final bool isBot;
  final bool isHost;
  final int colorValue;
  final TokenKind token;

  Color get color => Color(colorValue);

  LobbySlot copyWith({
    String? name,
    bool? isBot,
    int? colorValue,
    TokenKind? token,
  }) {
    return LobbySlot(
      slotId: slotId,
      peerId: peerId,
      name: name ?? this.name,
      isBot: isBot ?? this.isBot,
      isHost: isHost,
      colorValue: colorValue ?? this.colorValue,
      token: token ?? this.token,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'slotId': slotId,
        'peerId': peerId,
        'name': name,
        'isBot': isBot,
        'isHost': isHost,
        'colorValue': colorValue,
        'token': token.index,
      };
}

class RemotePlayerAction {
  const RemotePlayerAction({
    required this.type,
    this.tileIndex,
    this.amount,
    this.payload,
  });

  factory RemotePlayerAction.fromJson(Map<String, dynamic> json) {
    return RemotePlayerAction(
      type: (json['action'] as String?) ?? '',
      tileIndex: json['tileIndex'] as int?,
      amount: json['amount'] as int?,
      payload: json['payload'] as Map<String, dynamic>?,
    );
  }

  final String type;
  final int? tileIndex;
  final int? amount;
  final Map<String, dynamic>? payload;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'action': type,
        if (tileIndex != null) 'tileIndex': tileIndex,
        if (amount != null) 'amount': amount,
        if (payload != null) 'payload': payload,
      };
}
