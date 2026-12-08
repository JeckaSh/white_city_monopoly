import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:web_socket_channel/web_socket_channel.dart';

abstract class RoomTransport {
  Stream<Map<String, dynamic>> get messages;
  bool get isConnected;
  int get connectedRelayCount => isConnected ? 1 : 0;
  Stream<int> get relayCountChanges => const Stream<int>.empty();

  Future<void> connect(String roomCode);
  void send(
    Map<String, dynamic> payload, {
    bool retain = false,
    bool clearRetained = false,
  });
  void ensureConnected() {}
  Future<void> disconnect();
  void dispose();
}

typedef RoomTransportFactory = RoomTransport Function();

typedef WebSocketChannelConnector = WebSocketChannel Function(
  Uri uri, {
  Iterable<String>? protocols,
});

enum RelayProtocol {
  /// Zero-config JSON pub/sub WebSocket relay on standard HTTPS port 443.
  ittyWs,

  /// MQTT 3.1.1 over Secure WebSockets (`wss://`), supporting `RETAIN`.
  mqttWs,
}

class RoomRelayEndpoint {
  const RoomRelayEndpoint.ittyWs(this.url)
      : protocol = RelayProtocol.ittyWs,
        username = null,
        password = null;

  const RoomRelayEndpoint.mqttWs(
    this.url, {
    this.username,
    this.password,
  }) : protocol = RelayProtocol.mqttWs;

  final String url;
  final RelayProtocol protocol;
  final String? username;
  final String? password;
}

/// Serverless multi-relay transport over Secure WebSockets (`wss://`).
///
/// Connects concurrently in parallel to port-443 relays (`itty.ws` and
/// `public.cloud.shiftr.io`) as well as backup MQTT brokers, eliminating:
/// 1. Infinite hangs when closing timed-out sockets (`sink.close()` deadlock);
/// 2. Mobile carrier blocks on non-443 ports (`8084`/`8884`/`8081`);
/// 3. Split-broker isolation when two phones reach different servers;
/// 4. Silent disconnects when a phone switches to a messenger or locks screen.
class MqttWsRoomTransport implements RoomTransport {
  MqttWsRoomTransport({
    List<String>? brokerUrls,
    List<RoomRelayEndpoint>? endpoints,
    WebSocketChannelConnector? channelConnector,
    this.legConnectTimeout = const Duration(milliseconds: 4500),
    this.initialConnectTimeout = const Duration(seconds: 6),
    this.parallelSettleDelay = const Duration(milliseconds: 220),
    this.enableAutoReconnect = true,
  })  : _endpoints = endpoints ??
            (brokerUrls != null
                ? brokerUrls.map(RoomRelayEndpoint.mqttWs).toList()
                : defaultEndpoints),
        _channelConnector = channelConnector ?? _defaultConnector {
    _instanceTag = _randomHex(8);
  }

  static WebSocketChannel _defaultConnector(
    Uri uri, {
    Iterable<String>? protocols,
  }) {
    return WebSocketChannel.connect(uri, protocols: protocols);
  }

  static const List<RoomRelayEndpoint> defaultEndpoints = <RoomRelayEndpoint>[
    // Port 443 pure JSON WebSocket relay (no custom subprotocol required)
    RoomRelayEndpoint.ittyWs('wss://itty.ws/c'),
    // Port 443 MQTT 3.1.1 over WSS with retained room state support
    RoomRelayEndpoint.mqttWs(
      'wss://public.cloud.shiftr.io',
      username: 'public',
      password: 'public',
    ),
    // Backup global MQTT 3.1.1 WSS brokers
    RoomRelayEndpoint.mqttWs('wss://broker.hivemq.com:8884/mqtt'),
    RoomRelayEndpoint.mqttWs('wss://broker.emqx.io:8084/mqtt'),
    RoomRelayEndpoint.mqttWs('wss://test.mosquitto.org:8081'),
  ];

  final List<RoomRelayEndpoint> _endpoints;
  final WebSocketChannelConnector _channelConnector;
  final Duration legConnectTimeout;
  final Duration initialConnectTimeout;
  final Duration parallelSettleDelay;
  final bool enableAutoReconnect;

  late final StreamController<Map<String, dynamic>> _messagesController =
      StreamController<Map<String, dynamic>>.broadcast(
    onListen: _flushEarlyMessages,
  );
  final StreamController<int> _relayCountController =
      StreamController<int>.broadcast();

  final List<_RelayLeg> _legs = <_RelayLeg>[];
  final List<Map<String, dynamic>> _earlyMessagesBuffer =
      <Map<String, dynamic>>[];
  final LinkedHashSet<String> _seenMsgIds = LinkedHashSet<String>();

  late final String _instanceTag;
  int _msgSeq = 0;
  bool _active = false;
  bool _disposed = false;
  int _lastReportedCount = 0;
  Uint8List? _cachedRetainedUtf8;
  Timer? _watchdogTimer;
  DateTime _lastWatchdogAt = DateTime.now();

  @override
  Stream<Map<String, dynamic>> get messages => _messagesController.stream;

  @override
  Stream<int> get relayCountChanges => _relayCountController.stream;

  @override
  int get connectedRelayCount =>
      _legs.where((leg) => leg.isReady).length;

  @override
  bool get isConnected => _active && connectedRelayCount > 0;

  @override
  Future<void> connect(String roomCode) async {
    await disconnect();
    if (_disposed) {
      throw StateError('Транспорт уже освобождён.');
    }
    if (_endpoints.isEmpty) {
      throw StateError('Список серверов комнат пуст.');
    }

    _active = true;
    _cachedRetainedUtf8 = null;
    _earlyMessagesBuffer.clear();
    final mqttTopic = 'bely_monopoly_tver_v1/room/$roomCode';
    final ittyChannel = 'bely_monopoly_tver_v1_room_$roomCode';

    final firstReady = Completer<void>();
    var remainingInitialAttempts = _endpoints.length;
    Object? lastError;

    for (final endpoint in _endpoints) {
      late final _RelayLeg leg;
      if (endpoint.protocol == RelayProtocol.ittyWs) {
        leg = _IttyWsRelayLeg(
          endpoint: endpoint,
          channelName: ittyChannel,
          connector: _channelConnector,
          connectTimeout: legConnectTimeout,
          enableAutoReconnect: enableAutoReconnect,
          onMessage: _onRawPayloadDecoded,
          onStateChanged: _notifyRelayCountIfNeeded,
        );
      } else {
        leg = _MqttRelayLeg(
          endpoint: endpoint,
          topic: mqttTopic,
          connector: _channelConnector,
          connectTimeout: legConnectTimeout,
          enableAutoReconnect: enableAutoReconnect,
          onMessage: _onRawPayloadDecoded,
          onStateChanged: () {
            if (leg.isReady && _cachedRetainedUtf8 != null) {
              (leg as _MqttRelayLeg).publishUtf8(
                _cachedRetainedUtf8!,
                retain: true,
              );
            }
            _notifyRelayCountIfNeeded();
          },
        );
      }
      _legs.add(leg);

      leg.startInitialConnect().then((_) {
        if (!firstReady.isCompleted) {
          firstReady.complete();
        }
      }, onError: (Object err) {
        lastError = err;
        remainingInitialAttempts--;
        if (remainingInitialAttempts <= 0 && !firstReady.isCompleted) {
          firstReady.completeError(
            StateError(
              'Не удалось подключиться ни к одному серверу комнат ($lastError)',
            ),
          );
        }
      });
    }

    try {
      await firstReady.future.timeout(initialConnectTimeout);
      if (parallelSettleDelay > Duration.zero &&
          connectedRelayCount < _endpoints.length) {
        await Future<void>.delayed(parallelSettleDelay);
      }
      if (!_active || connectedRelayCount == 0) {
        throw StateError('Соединение было прервано во время инициализации.');
      }
      _startWatchdog();
      _notifyRelayCountIfNeeded();
    } catch (e) {
      await disconnect();
      throw StateError(
        'Не удалось подключиться к облачному серверу комнат ($e)',
      );
    }
  }

  void _startWatchdog() {
    _watchdogTimer?.cancel();
    if (!enableAutoReconnect) return;
    _lastWatchdogAt = DateTime.now();
    _watchdogTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!_active || _disposed) return;
      final now = DateTime.now();
      final gap = now.difference(_lastWatchdogAt);
      _lastWatchdogAt = now;
      // If mobile OS froze background timers (>11s gap) or relays dropped:
      if (gap > const Duration(seconds: 11) || connectedRelayCount == 0) {
        ensureConnected();
      }
    });
  }

  @override
  void ensureConnected() {
    if (!_active || _disposed) return;
    for (final leg in _legs) {
      leg.nudgeReconnectOrPing();
    }
  }

  @override
  void send(
    Map<String, dynamic> payload, {
    bool retain = false,
    bool clearRetained = false,
  }) {
    if (!_active || _disposed) return;

    if (clearRetained) {
      _cachedRetainedUtf8 = null;
      for (final leg in _legs) {
        if (leg is _MqttRelayLeg && leg.isReady) {
          leg.clearRetained();
        }
      }
      if (payload.isEmpty) return;
    }

    final msgId =
        (payload['_msgId'] as String?) ?? 'm_${_instanceTag}_${++_msgSeq}';
    _rememberMsgId(msgId);

    final enriched = <String, dynamic>{
      ...payload,
      '_msgId': msgId,
      'sentAtMs':
          (payload['sentAtMs'] as int?) ?? DateTime.now().millisecondsSinceEpoch,
    };

    final encodedStr = jsonEncode(enriched);
    final encodedBytes = Uint8List.fromList(utf8.encode(encodedStr));

    if (retain) {
      _cachedRetainedUtf8 = encodedBytes;
    }

    for (final leg in _legs) {
      if (!leg.isReady) continue;
      if (leg is _MqttRelayLeg) {
        leg.publishUtf8(encodedBytes, retain: retain);
      } else if (leg is _IttyWsRelayLeg) {
        leg.publishString(encodedStr);
      }
    }
  }

  void _onRawPayloadDecoded(Map<String, dynamic> raw) {
    if (!_active || _disposed || _messagesController.isClosed) return;
    final msgId = raw['_msgId'] as String?;
    if (msgId != null) {
      if (!_rememberMsgId(msgId)) {
        return; // Duplicate delivery from parallel relay
      }
    }
    final cleaned = Map<String, dynamic>.of(raw)..remove('_msgId');
    if (_messagesController.hasListener) {
      _messagesController.add(cleaned);
    } else {
      _earlyMessagesBuffer.add(cleaned);
      if (_earlyMessagesBuffer.length > 24) {
        _earlyMessagesBuffer.removeAt(0);
      }
    }
  }

  void _flushEarlyMessages() {
    if (_earlyMessagesBuffer.isEmpty || _messagesController.isClosed) return;
    final pending = List<Map<String, dynamic>>.of(_earlyMessagesBuffer);
    _earlyMessagesBuffer.clear();
    for (final msg in pending) {
      _messagesController.add(msg);
    }
  }

  bool _rememberMsgId(String msgId) {
    if (_seenMsgIds.contains(msgId)) return false;
    _seenMsgIds.add(msgId);
    while (_seenMsgIds.length > 512) {
      _seenMsgIds.remove(_seenMsgIds.first);
    }
    return true;
  }

  void _notifyRelayCountIfNeeded() {
    if (_disposed || _relayCountController.isClosed) return;
    final current = _active ? connectedRelayCount : 0;
    if (current != _lastReportedCount) {
      _lastReportedCount = current;
      _relayCountController.add(current);
    }
  }

  @override
  Future<void> disconnect() async {
    _active = false;
    _cachedRetainedUtf8 = null;
    _earlyMessagesBuffer.clear();
    _watchdogTimer?.cancel();
    _watchdogTimer = null;

    final currentLegs = List<_RelayLeg>.of(_legs);
    _legs.clear();
    for (final leg in currentLegs) {
      leg.dispose();
    }
    _notifyRelayCountIfNeeded();
  }

  @override
  void dispose() {
    _disposed = true;
    disconnect();
    _messagesController.close();
    _relayCountController.close();
  }
}

abstract class _RelayLeg {
  bool get isReady;
  Future<void> startInitialConnect();
  void nudgeReconnectOrPing();
  void dispose();
}

/// Pure JSON Pub/Sub WebSocket relay leg (`wss://itty.ws/c/<channel>` on port 443).
class _IttyWsRelayLeg implements _RelayLeg {
  _IttyWsRelayLeg({
    required this.endpoint,
    required this.channelName,
    required this.connector,
    required this.connectTimeout,
    required this.enableAutoReconnect,
    required this.onMessage,
    required this.onStateChanged,
  });

  final RoomRelayEndpoint endpoint;
  final String channelName;
  final WebSocketChannelConnector connector;
  final Duration connectTimeout;
  final bool enableAutoReconnect;
  final void Function(Map<String, dynamic> msg) onMessage;
  final void Function() onStateChanged;

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _sub;
  Timer? _pingTimer;
  Timer? _reconnectTimer;

  bool _ready = false;
  bool _connecting = false;
  bool _disposed = false;
  int _reconnectAttempt = 0;

  @override
  bool get isReady => _ready && !_disposed;

  @override
  Future<void> startInitialConnect() async {
    await _attemptConnect(isInitial: true);
  }

  Future<void> _attemptConnect({required bool isInitial}) async {
    if (_disposed || _connecting || _ready) return;
    _connecting = true;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;

    final base = endpoint.url.endsWith('/')
        ? endpoint.url.substring(0, endpoint.url.length - 1)
        : endpoint.url;
    final uri = Uri.parse('$base/$channelName');

    WebSocketChannel? ch;
    try {
      ch = connector(uri);
      _channel = ch;
      await ch.ready.timeout(connectTimeout);
      if (_disposed || !identical(_channel, ch)) {
        _closeChannelNonBlocking(ch);
        return;
      }

      _sub = ch.stream.listen(
        _onData,
        onError: (_) => _handleSocketLost(ch),
        onDone: () => _handleSocketLost(ch),
      );

      _ready = true;
      _connecting = false;
      _reconnectAttempt = 0;
      _startPing();
      onStateChanged();
    } catch (e) {
      _connecting = false;
      if (identical(_channel, ch)) {
        _channel = null;
      }
      _closeChannelNonBlocking(ch);
      if (!_disposed && enableAutoReconnect) {
        _scheduleReconnect();
      }
      if (isInitial) rethrow;
    }
  }

  void _startPing() {
    _pingTimer?.cancel();
    _pingTimer = Timer.periodic(const Duration(seconds: 22), (_) {
      if (isReady) {
        publishString('{"_keepalive":1}');
      }
    });
  }

  void publishString(String rawJson) {
    if (!isReady) return;
    try {
      _channel?.sink.add(rawJson);
    } catch (_) {
      _handleSocketLost(_channel);
    }
  }

  void _onData(dynamic data) {
    if (_disposed) return;
    String? text;
    if (data is String) {
      text = data;
    } else if (data is List<int>) {
      text = utf8.decode(data, allowMalformed: true);
    } else if (data is ByteBuffer) {
      text = utf8.decode(data.asUint8List(), allowMalformed: true);
    }
    if (text == null || text.isEmpty) return;

    try {
      final decoded = jsonDecode(text);
      if (decoded is! Map<String, dynamic>) return;

      // itty.ws wraps user messages inside {"type":"message","message":<payload>}
      final inner = decoded['message'];
      Map<String, dynamic>? candidate;
      if (inner is Map<String, dynamic>) {
        candidate = inner;
      } else if (inner is String && inner.startsWith('{')) {
        final nested = jsonDecode(inner);
        if (nested is Map<String, dynamic>) {
          candidate = nested;
        }
      } else if (decoded.containsKey('_msgId') && decoded.containsKey('type')) {
        candidate = decoded;
      }

      if (candidate != null &&
          candidate.containsKey('type') &&
          !candidate.containsKey('_keepalive')) {
        onMessage(candidate);
      }
    } catch (_) {}
  }

  void _handleSocketLost(WebSocketChannel? lostChannel) {
    if (!identical(_channel, lostChannel) && lostChannel != null) {
      _closeChannelNonBlocking(lostChannel);
      return;
    }
    final wasReady = _ready;
    _ready = false;
    _connecting = false;
    _pingTimer?.cancel();
    _pingTimer = null;
    final sub = _sub;
    _sub = null;
    sub?.cancel().then((_) {}, onError: (_) {});
    final ch = _channel;
    _channel = null;
    _closeChannelNonBlocking(ch);

    if (wasReady && !_disposed) {
      onStateChanged();
    }
    if (!_disposed && enableAutoReconnect) {
      _scheduleReconnect();
    }
  }

  void _scheduleReconnect() {
    if (_disposed || _reconnectTimer != null || _ready || _connecting) return;
    final delayMs = min(6000, 900 * (1 << min(_reconnectAttempt, 3)));
    _reconnectAttempt++;
    _reconnectTimer = Timer(Duration(milliseconds: delayMs), () {
      _reconnectTimer = null;
      _attemptConnect(isInitial: false);
    });
  }

  @override
  void nudgeReconnectOrPing() {
    if (_disposed) return;
    if (_ready) {
      publishString('{"_keepalive":1}');
    } else if (!_connecting) {
      _reconnectTimer?.cancel();
      _reconnectTimer = null;
      _attemptConnect(isInitial: false);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _ready = false;
    _connecting = false;
    _pingTimer?.cancel();
    _pingTimer = null;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    final sub = _sub;
    _sub = null;
    sub?.cancel().then((_) {}, onError: (_) {});
    final ch = _channel;
    _channel = null;
    _closeChannelNonBlocking(ch);
  }
}

/// MQTT 3.1.1 over WSS relay leg with non-blocking teardown, auth & RETAIN.
class _MqttRelayLeg implements _RelayLeg {
  _MqttRelayLeg({
    required this.endpoint,
    required this.topic,
    required this.connector,
    required this.connectTimeout,
    required this.enableAutoReconnect,
    required this.onMessage,
    required this.onStateChanged,
  });

  final RoomRelayEndpoint endpoint;
  final String topic;
  final WebSocketChannelConnector connector;
  final Duration connectTimeout;
  final bool enableAutoReconnect;
  final void Function(Map<String, dynamic> msg) onMessage;
  final void Function() onStateChanged;

  final List<int> _rxBuffer = <int>[];
  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _sub;
  Timer? _pingTimer;
  Timer? _reconnectTimer;
  Completer<void>? _connAckCompleter;
  Completer<void>? _subAckCompleter;

  bool _ready = false;
  bool _connecting = false;
  bool _disposed = false;
  int _reconnectAttempt = 0;

  @override
  bool get isReady => _ready && !_disposed;

  @override
  Future<void> startInitialConnect() async {
    await _attemptConnect(isInitial: true);
  }

  Future<void> _attemptConnect({required bool isInitial}) async {
    if (_disposed || _connecting || _ready) return;
    _connecting = true;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;

    WebSocketChannel? ch;
    try {
      await _performHandshake((created) => ch = created).timeout(connectTimeout);
      _ready = true;
      _connecting = false;
      _reconnectAttempt = 0;
      _startPing();
      onStateChanged();
    } catch (e) {
      _connecting = false;
      _failPendingHandshakes(e);
      final sub = _sub;
      _sub = null;
      sub?.cancel().then((_) {}, onError: (_) {});
      if (identical(_channel, ch)) {
        _channel = null;
      }
      _closeChannelNonBlocking(ch);
      _rxBuffer.clear();

      if (!_disposed && enableAutoReconnect) {
        _scheduleReconnect();
      }
      if (isInitial) rethrow;
    }
  }

  Future<void> _performHandshake(
    void Function(WebSocketChannel ch) onCreated,
  ) async {
    _rxBuffer.clear();
    _connAckCompleter = null;
    _subAckCompleter = null;

    final ch = connector(
      Uri.parse(endpoint.url),
      protocols: const <String>['mqtt'],
    );
    onCreated(ch);
    _channel = ch;
    await ch.ready;

    if (_disposed || !identical(_channel, ch)) {
      throw StateError('Отменено');
    }

    final connAck = Completer<void>();
    connAck.future.then((_) {}, onError: (_) {});
    _connAckCompleter = connAck;

    _sub = ch.stream.listen(
      _onSocketData,
      onError: (Object err) {
        _failPendingHandshakes(err);
        _handleSocketLost(ch, sendMqttDisconnect: false);
      },
      onDone: () {
        _failPendingHandshakes(StateError('Соединение закрыто сервером'));
        _handleSocketLost(ch, sendMqttDisconnect: false);
      },
    );

    final clientId = 'bely_${_randomHex(12)}';
    ch.sink.add(
      _buildConnectPacket(
        clientId,
        username: endpoint.username,
        password: endpoint.password,
      ),
    );
    await connAck.future;

    if (_disposed || !identical(_channel, ch)) {
      throw StateError('Отменено');
    }

    final subAck = Completer<void>();
    subAck.future.then((_) {}, onError: (_) {});
    _subAckCompleter = subAck;

    ch.sink.add(_buildSubscribePacket(topic, packetId: 1));
    await subAck.future;
  }

  void _failPendingHandshakes(Object err) {
    final c = _connAckCompleter;
    _connAckCompleter = null;
    if (c != null && !c.isCompleted) {
      c.completeError(err);
    }
    final s = _subAckCompleter;
    _subAckCompleter = null;
    if (s != null && !s.isCompleted) {
      s.completeError(err);
    }
  }

  void _startPing() {
    _pingTimer?.cancel();
    _pingTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      if (isReady) {
        _sendRaw(Uint8List.fromList(const <int>[0xC0, 0x00]));
      }
    });
  }

  void publishUtf8(Uint8List jsonBytes, {required bool retain}) {
    if (!isReady) return;
    _sendRaw(_buildPublishPacket(topic, jsonBytes, retain: retain));
  }

  void clearRetained() {
    if (!isReady) return;
    _sendRaw(_buildPublishPacket(topic, const <int>[], retain: true));
  }

  void _sendRaw(Uint8List packet) {
    try {
      _channel?.sink.add(packet);
    } catch (_) {
      _handleSocketLost(_channel, sendMqttDisconnect: false);
    }
  }

  void _onSocketData(dynamic data) {
    if (_disposed) return;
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
        final c = _connAckCompleter;
        if (body.length >= 2 && body[1] == 0x00) {
          if (c != null && !c.isCompleted) c.complete();
        } else {
          final code = body.length >= 2 ? body[1] : -1;
          if (c != null && !c.isCompleted) {
            c.completeError(StateError('MQTT CONNACK отклонён (код $code)'));
          }
        }

      case 0x90: // SUBACK
        final s = _subAckCompleter;
        final granted = body.length >= 3 ? body[2] : 0x80;
        if (granted != 0x80) {
          if (s != null && !s.isCompleted) s.complete();
        } else {
          if (s != null && !s.isCompleted) {
            s.completeError(StateError('MQTT SUBACK отклонён'));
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
        if (payloadOffset >= body.length) return;
        final payloadBytes = body.sublist(payloadOffset);
        try {
          final decoded = jsonDecode(utf8.decode(payloadBytes));
          if (decoded is Map<String, dynamic>) {
            onMessage(decoded);
          }
        } catch (_) {}

      default:
        break;
    }
  }

  void _handleSocketLost(
    WebSocketChannel? lostChannel, {
    required bool sendMqttDisconnect,
  }) {
    if (!identical(_channel, lostChannel) && lostChannel != null) {
      _closeChannelNonBlocking(lostChannel);
      return;
    }
    final wasReady = _ready;
    _ready = false;
    _connecting = false;
    _pingTimer?.cancel();
    _pingTimer = null;
    final sub = _sub;
    _sub = null;
    sub?.cancel().then((_) {}, onError: (_) {});
    final ch = _channel;
    _channel = null;
    _rxBuffer.clear();

    if (ch != null && wasReady && sendMqttDisconnect) {
      try {
        ch.sink.add(Uint8List.fromList(const <int>[0xE0, 0x00]));
      } catch (_) {}
    }
    _closeChannelNonBlocking(ch);

    if (wasReady && !_disposed) {
      onStateChanged();
    }
    if (!_disposed && enableAutoReconnect) {
      _scheduleReconnect();
    }
  }

  void _scheduleReconnect() {
    if (_disposed || _reconnectTimer != null || _ready || _connecting) return;
    final delayMs = min(6000, 900 * (1 << min(_reconnectAttempt, 3)));
    _reconnectAttempt++;
    _reconnectTimer = Timer(Duration(milliseconds: delayMs), () {
      _reconnectTimer = null;
      _attemptConnect(isInitial: false);
    });
  }

  @override
  void nudgeReconnectOrPing() {
    if (_disposed) return;
    if (_ready) {
      _sendRaw(Uint8List.fromList(const <int>[0xC0, 0x00]));
    } else if (!_connecting) {
      _reconnectTimer?.cancel();
      _reconnectTimer = null;
      _attemptConnect(isInitial: false);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _failPendingHandshakes(StateError('Отключено'));
    final wasReady = _ready;
    _ready = false;
    _connecting = false;
    _pingTimer?.cancel();
    _pingTimer = null;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    final sub = _sub;
    _sub = null;
    sub?.cancel().then((_) {}, onError: (_) {});
    final ch = _channel;
    _channel = null;
    _rxBuffer.clear();
    if (ch != null && wasReady) {
      try {
        ch.sink.add(Uint8List.fromList(const <int>[0xE0, 0x00]));
      } catch (_) {}
    }
    _closeChannelNonBlocking(ch);
  }
}

/// Closes a [WebSocketChannel] without awaiting `sink.done`, preventing the
/// `StreamChannelController` deadlock when a socket times out before opening.
void _closeChannelNonBlocking(WebSocketChannel? channel) {
  if (channel == null) return;
  try {
    channel.sink.close().then((_) {}, onError: (_) {});
  } catch (_) {}
}

Uint8List _buildConnectPacket(
  String clientId, {
  String? username,
  String? password,
}) {
  var connectFlags = 0x02; // Clean session
  final payload = <int>[..._encodeMqttString(clientId)];
  if (username != null) {
    connectFlags |= 0x80;
    payload.addAll(_encodeMqttString(username));
  }
  if (password != null) {
    connectFlags |= 0x40;
    payload.addAll(_encodeMqttString(password));
  }
  final variableHeader = <int>[
    0x00, 0x04, 0x4D, 0x51, 0x54, 0x54, // "MQTT"
    0x04, // Protocol level 4 (3.1.1)
    connectFlags,
    0x00, 0x28, // Keep alive 40s
  ];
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

Uint8List _buildPublishPacket(
  String topic,
  List<int> payload, {
  bool retain = false,
}) {
  final topicBytes = _encodeMqttString(topic);
  final bodyLen = topicBytes.length + payload.length;
  final fixedHeader = retain ? 0x31 : 0x30;
  return Uint8List.fromList(<int>[
    fixedHeader,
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

final Random _sharedRng = Random();

String _randomHex(int chars) {
  const alphabet = '0123456789abcdef';
  return List<String>.generate(
    chars,
    (_) => alphabet[_sharedRng.nextInt(alphabet.length)],
  ).join();
}

/// Deterministic in-memory room hub for unit & widget testing of multiplayer.
class InMemoryRoomTransportHub {
  final Map<String, Set<InMemoryRoomTransport>> _rooms =
      <String, Set<InMemoryRoomTransport>>{};
  final Map<String, Map<String, dynamic>> _retainedByRoom =
      <String, Map<String, dynamic>>{};

  RoomTransport createTransport() => InMemoryRoomTransport(this);

  void _register(String roomCode, InMemoryRoomTransport client) {
    _rooms.putIfAbsent(roomCode, () => <InMemoryRoomTransport>{}).add(client);
    final retained = _retainedByRoom[roomCode];
    if (retained != null) {
      final copy = jsonDecode(jsonEncode(retained)) as Map<String, dynamic>;
      scheduleMicrotask(() {
        if (client.isConnected) {
          client._deliver(copy);
        }
      });
    }
  }

  void _unregister(String? roomCode, InMemoryRoomTransport client) {
    if (roomCode == null) return;
    _rooms[roomCode]?.remove(client);
  }

  void _broadcast(
    String roomCode,
    Map<String, dynamic> payload, {
    bool retain = false,
    bool clearRetained = false,
  }) {
    if (clearRetained) {
      _retainedByRoom.remove(roomCode);
      if (payload.isEmpty) return;
    }
    final copy = jsonDecode(jsonEncode(payload)) as Map<String, dynamic>;
    if (retain) {
      _retainedByRoom[roomCode] = copy;
    }
    final peers = List<InMemoryRoomTransport>.of(
      _rooms[roomCode] ?? const <InMemoryRoomTransport>{},
    );
    for (final peer in peers) {
      if (peer.isConnected) {
        scheduleMicrotask(() {
          if (peer.isConnected) {
            peer._deliver(
              jsonDecode(jsonEncode(copy)) as Map<String, dynamic>,
            );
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
  Stream<int> get relayCountChanges => const Stream<int>.empty();

  @override
  bool get isConnected => _connected;

  @override
  int get connectedRelayCount => _connected ? 1 : 0;

  @override
  Future<void> connect(String roomCode) async {
    await disconnect();
    _roomCode = roomCode;
    _connected = true;
    _hub._register(roomCode, this);
  }

  @override
  void send(
    Map<String, dynamic> payload, {
    bool retain = false,
    bool clearRetained = false,
  }) {
    if (!_connected || _roomCode == null) return;
    _hub._broadcast(
      _roomCode!,
      payload,
      retain: retain,
      clearRetained: clearRetained,
    );
  }

  @override
  void ensureConnected() {}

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
