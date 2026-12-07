import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:web_socket_channel/web_socket_channel.dart';

abstract class RoomTransport {
  Stream<Map<String, dynamic>> get messages;
  bool get isConnected;
  Future<void> connect(String roomCode);
  void send(Map<String, dynamic> payload);
  Future<void> disconnect();
  void dispose();
}

typedef RoomTransportFactory = RoomTransport Function();

/// Serverless MQTT 3.1.1 over Secure WebSockets (`wss://`) transport.
/// Works directly from static GitHub Pages (`https://`) across mobile 4G/5G
/// networks and desktop browsers without requiring a custom backend or TURN.
class MqttWsRoomTransport implements RoomTransport {
  MqttWsRoomTransport({List<String>? brokerUrls})
      : _brokerUrls = brokerUrls ?? _defaultBrokers;

  static const List<String> _defaultBrokers = <String>[
    'wss://broker.emqx.io:8084/mqtt',
    'wss://broker.hivemq.com:8884/mqtt',
    'wss://test.mosquitto.org:8081',
  ];

  final List<String> _brokerUrls;
  final StreamController<Map<String, dynamic>> _messagesController =
      StreamController<Map<String, dynamic>>.broadcast();
  final List<int> _rxBuffer = <int>[];

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  Timer? _pingTimer;
  Completer<void>? _connAckCompleter;
  Completer<void>? _subAckCompleter;

  bool _connected = false;
  String? _topic;

  @override
  Stream<Map<String, dynamic>> get messages => _messagesController.stream;

  @override
  bool get isConnected => _connected;

  @override
  Future<void> connect(String roomCode) async {
    await disconnect();
    _topic = 'bely_monopoly_tver_v1/room/$roomCode';

    Object? lastError;
    for (final url in _brokerUrls) {
      try {
        await _connectToBroker(Uri.parse(url), _topic!)
            .timeout(const Duration(seconds: 5));
        return;
      } catch (e) {
        lastError = e;
        await disconnect();
      }
    }
    throw StateError(
      'Не удалось подключиться к облачному серверу комнат ($lastError)',
    );
  }

  Future<void> _connectToBroker(Uri uri, String topic) async {
    _rxBuffer.clear();
    _connAckCompleter = Completer<void>();
    _subAckCompleter = Completer<void>();

    final channel = WebSocketChannel.connect(
      uri,
      protocols: const <String>['mqtt'],
    );
    _channel = channel;
    await channel.ready;

    _subscription = channel.stream.listen(
      _onSocketData,
      onError: (Object err) {
        _connected = false;
        if (_connAckCompleter != null && !_connAckCompleter!.isCompleted) {
          _connAckCompleter!.completeError(err);
        }
        if (_subAckCompleter != null && !_subAckCompleter!.isCompleted) {
          _subAckCompleter!.completeError(err);
        }
      },
      onDone: () {
        _connected = false;
        if (_connAckCompleter != null && !_connAckCompleter!.isCompleted) {
          _connAckCompleter!.completeError(
            StateError('Соединение закрыто сервером'),
          );
        }
        if (_subAckCompleter != null && !_subAckCompleter!.isCompleted) {
          _subAckCompleter!.completeError(
            StateError('Соединение закрыто при подписке'),
          );
        }
      },
    );

    final clientId = 'bely_${_randomHex(12)}';
    _sendRaw(_buildConnectPacket(clientId));
    await _connAckCompleter!.future;

    _sendRaw(_buildSubscribePacket(topic, packetId: 1));
    await _subAckCompleter!.future;

    _connected = true;
    _pingTimer?.cancel();
    _pingTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      if (_connected) {
        _sendRaw(Uint8List.fromList(const <int>[0xC0, 0x00]));
      }
    });
  }

  @override
  void send(Map<String, dynamic> payload) {
    final topic = _topic;
    if (!_connected || topic == null) return;
    final jsonBytes = utf8.encode(jsonEncode(payload));
    _sendRaw(_buildPublishPacket(topic, jsonBytes));
  }

  void _sendRaw(Uint8List packet) {
    try {
      _channel?.sink.add(packet);
    } catch (_) {
      _connected = false;
    }
  }

  void _onSocketData(dynamic data) {
    if (data is Uint8List) {
      _rxBuffer.addAll(data);
    } else if (data is List<int>) {
      _rxBuffer.addAll(data);
    } else if (data is ByteBuffer) {
      _rxBuffer.addAll(data.asUint8List());
    } else if (data is String) {
      _rxBuffer.addAll(utf8.encode(data));
    }

    _drainMqttPackets();
  }

  void _drainMqttPackets() {
    while (_rxBuffer.length >= 2) {
      final headerByte = _rxBuffer[0];
      var multiplier = 1;
      var remainingLength = 0;
      var index = 1;
      var completeLengthVarint = false;

      while (index < _rxBuffer.length && index <= 4) {
        final encodedByte = _rxBuffer[index];
        remainingLength += (encodedByte & 0x7F) * multiplier;
        multiplier *= 128;
        index++;
        if ((encodedByte & 0x80) == 0) {
          completeLengthVarint = true;
          break;
        }
      }

      if (!completeLengthVarint) {
        if (_rxBuffer.length > 5) {
          _rxBuffer.clear();
        }
        return;
      }

      final totalPacketSize = index + remainingLength;
      if (_rxBuffer.length < totalPacketSize) {
        return;
      }

      final packetBytes =
          Uint8List.fromList(_rxBuffer.sublist(index, totalPacketSize));
      _rxBuffer.removeRange(0, totalPacketSize);

      _handleMqttPacket(headerByte, packetBytes);
    }
  }

  void _handleMqttPacket(int headerByte, Uint8List body) {
    final packetType = headerByte & 0xF0;

    switch (packetType) {
      case 0x20: // CONNACK
        if (body.length >= 2 && body[1] == 0x00) {
          if (_connAckCompleter != null && !_connAckCompleter!.isCompleted) {
            _connAckCompleter!.complete();
          }
        } else {
          final code = body.length >= 2 ? body[1] : -1;
          if (_connAckCompleter != null && !_connAckCompleter!.isCompleted) {
            _connAckCompleter!.completeError(
              StateError('MQTT CONNACK отклонён (код $code)'),
            );
          }
        }

      case 0x90: // SUBACK
        final granted = body.length >= 3 ? body[2] : 0x80;
        if (granted != 0x80) {
          if (_subAckCompleter != null && !_subAckCompleter!.isCompleted) {
            _subAckCompleter!.complete();
          }
        } else {
          if (_subAckCompleter != null && !_subAckCompleter!.isCompleted) {
            _subAckCompleter!.completeError(
              StateError('MQTT SUBACK отклонён'),
            );
          }
        }

      case 0x30: // PUBLISH
        if (body.length < 2) return;
        final topicLen = (body[0] << 8) | body[1];
        var payloadOffset = 2 + topicLen;
        final qos = (headerByte >> 1) & 0x03;
        if (qos > 0) {
          payloadOffset += 2;
        }
        if (payloadOffset > body.length) return;
        final payloadBytes = body.sublist(payloadOffset);
        try {
          final decoded = jsonDecode(utf8.decode(payloadBytes));
          if (decoded is Map<String, dynamic>) {
            _messagesController.add(decoded);
          }
        } catch (_) {
          // Ignore malformed third-party frames
        }

      default:
        break;
    }
  }

  Uint8List _buildConnectPacket(String clientId) {
    final variableHeader = <int>[
      0x00, 0x04, 0x4D, 0x51, 0x54, 0x54, // "MQTT"
      0x04, // Protocol level 4 (3.1.1)
      0x02, // Clean session
      0x00, 0x28, // Keep alive 40s
    ];
    final payload = _encodeMqttString(clientId);
    final bodyLen = variableHeader.length + payload.length;
    return Uint8List.fromList(<int>[
      0x10,
      ..._encodeRemainingLength(bodyLen),
      ...variableHeader,
      ...payload,
    ]);
  }

  Uint8List _buildSubscribePacket(String topic, {required int packetId}) {
    final variableHeader = <int>[(packetId >> 8) & 0xFF, packetId & 0xFF];
    final topicBytes = _encodeMqttString(topic);
    final bodyLen = variableHeader.length + topicBytes.length + 1;
    return Uint8List.fromList(<int>[
      0x82,
      ..._encodeRemainingLength(bodyLen),
      ...variableHeader,
      ...topicBytes,
      0x00, // QoS 0
    ]);
  }

  Uint8List _buildPublishPacket(String topic, List<int> payload) {
    final topicBytes = _encodeMqttString(topic);
    final bodyLen = topicBytes.length + payload.length;
    return Uint8List.fromList(<int>[
      0x30,
      ..._encodeRemainingLength(bodyLen),
      ...topicBytes,
      ...payload,
    ]);
  }

  List<int> _encodeMqttString(String value) {
    final bytes = utf8.encode(value);
    return <int>[(bytes.length >> 8) & 0xFF, bytes.length & 0xFF, ...bytes];
  }

  List<int> _encodeRemainingLength(int length) {
    final out = <int>[];
    var x = length;
    do {
      var encodedByte = x % 128;
      x = x ~/ 128;
      if (x > 0) {
        encodedByte |= 0x80;
      }
      out.add(encodedByte);
    } while (x > 0);
    return out;
  }

  String _randomHex(int chars) {
    final rng = Random();
    const alphabet = '0123456789abcdef';
    return List<String>.generate(
      chars,
      (_) => alphabet[rng.nextInt(alphabet.length)],
    ).join();
  }

  @override
  Future<void> disconnect() async {
    _connected = false;
    _pingTimer?.cancel();
    _pingTimer = null;
    await _subscription?.cancel();
    _subscription = null;
    try {
      if (_channel != null) {
        // Send MQTT DISCONNECT (0xE0, 0x00) cleanly before closing socket
        _channel!.sink.add(Uint8List.fromList(const <int>[0xE0, 0x00]));
        await _channel!.sink.close();
      }
    } catch (_) {}
    _channel = null;
    _rxBuffer.clear();
  }

  @override
  void dispose() {
    disconnect();
    _messagesController.close();
  }
}

/// Deterministic in-memory room hub for unit & widget testing of multiplayer.
class InMemoryRoomTransportHub {
  final Map<String, Set<InMemoryRoomTransport>> _rooms =
      <String, Set<InMemoryRoomTransport>>{};

  RoomTransport createTransport() => InMemoryRoomTransport(this);

  void _register(String roomCode, InMemoryRoomTransport client) {
    _rooms.putIfAbsent(roomCode, () => <InMemoryRoomTransport>{}).add(client);
  }

  void _unregister(String? roomCode, InMemoryRoomTransport client) {
    if (roomCode == null) return;
    _rooms[roomCode]?.remove(client);
  }

  void _broadcast(String roomCode, Map<String, dynamic> payload) {
    final copy = jsonDecode(jsonEncode(payload)) as Map<String, dynamic>;
    final peers = List<InMemoryRoomTransport>.of(
      _rooms[roomCode] ?? const <InMemoryRoomTransport>{},
    );
    for (final peer in peers) {
      if (peer.isConnected) {
        scheduleMicrotask(() {
          if (peer.isConnected) {
            peer._deliver(copy);
          }
        });
      }
    }
  }
}

class InMemoryRoomTransport implements RoomTransport {
  InMemoryRoomTransport(this._hub);

  final InMemoryRoomTransportHub _hub;
  final StreamController<Map<String, dynamic>> _controller =
      StreamController<Map<String, dynamic>>.broadcast();

  String? _roomCode;
  bool _connected = false;

  @override
  Stream<Map<String, dynamic>> get messages => _controller.stream;

  @override
  bool get isConnected => _connected;

  @override
  Future<void> connect(String roomCode) async {
    await disconnect();
    _roomCode = roomCode;
    _connected = true;
    _hub._register(roomCode, this);
  }

  @override
  void send(Map<String, dynamic> payload) {
    if (!_connected || _roomCode == null) return;
    _hub._broadcast(_roomCode!, payload);
  }

  void _deliver(Map<String, dynamic> payload) {
    if (!_controller.isClosed) {
      _controller.add(payload);
    }
  }

  @override
  Future<void> disconnect() async {
    _connected = false;
    _hub._unregister(_roomCode, this);
    _roomCode = null;
  }

  @override
  void dispose() {
    disconnect();
    _controller.close();
  }
}
