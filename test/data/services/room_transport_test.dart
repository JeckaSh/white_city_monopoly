import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:white_city_monopoly/data/services/multiplayer_service.dart';
import 'package:white_city_monopoly/data/services/room_transport.dart';
import 'package:white_city_monopoly/domain/models/multiplayer_models.dart';
import 'package:white_city_monopoly/ui/features/game/view_models/game_view_model.dart';

abstract class _BaseFakeWebSocketChannel implements WebSocketChannel {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

abstract class _BaseFakeWebSocketSink implements WebSocketSink {
  _BaseFakeWebSocketSink(this._inner);
  final StreamSink<dynamic> _inner;

  @override
  void add(dynamic data) => _inner.add(data);

  @override
  void addError(Object error, [StackTrace? stackTrace]) =>
      _inner.addError(error, stackTrace);

  @override
  Future<dynamic> addStream(Stream<dynamic> stream) => _inner.addStream(stream);

  @override
  Future<dynamic> get done => _inner.done;
}

/// Simulates a WebSocketChannel whose handshake hangs forever AND whose
/// `sink.close()` Future never completes (reproducing `AdapterWebSocketChannel`
/// behavior on timed-out mobile sockets).
class _HungWebSocketChannel extends _BaseFakeWebSocketChannel {
  final Completer<void> _neverReady = Completer<void>();
  final StreamController<dynamic> _unsubscribedOutgoing =
      StreamController<dynamic>();
  final StreamController<dynamic> _incoming = StreamController<dynamic>();

  @override
  Future<void> get ready => _neverReady.future;

  @override
  Stream<dynamic> get stream => _incoming.stream;

  @override
  late final WebSocketSink sink = _NeverClosingSink(_unsubscribedOutgoing.sink);

  @override
  int? get closeCode => null;

  @override
  String? get closeReason => null;

  @override
  String? get protocol => null;
}

class _NeverClosingSink extends _BaseFakeWebSocketSink {
  _NeverClosingSink(super.sink);

  @override
  Future<dynamic> close([int? closeCode, String? closeReason]) {
    // Never completes because `_unsubscribedOutgoing.stream` has no listener!
    return Completer<void>().future;
  }
}

/// Fake in-memory WebSocket server supporting both `itty.ws` JSON channels and
/// binary MQTT 3.1.1 (with username/password check + RETAIN).
class _FakeRelayCluster {
  final Map<String, Set<_FakeClientSocket>> _ittyChannels =
      <String, Set<_FakeClientSocket>>{};
  final Map<String, Map<String, Set<_FakeClientSocket>>> _mqttSubscribers =
      <String, Map<String, Set<_FakeClientSocket>>>{};
  final Map<String, Map<String, Uint8List>> _mqttRetained =
      <String, Map<String, Uint8List>>{};
  final List<Uint8List> mqttConnectPackets = <Uint8List>[];

  WebSocketChannel connectForDevice(
    Uri uri, {
    Iterable<String>? protocols,
    Set<String> blockedHosts = const <String>{},
    Set<String> hungHosts = const <String>{},
    void Function(_FakeClientSocket socket)? onSocketCreated,
  }) {
    if (hungHosts.contains(uri.host)) {
      return _HungWebSocketChannel();
    }
    if (blockedHosts.contains(uri.host)) {
      return _FailingWebSocketChannel();
    }

    final isMqtt = protocols != null && protocols.contains('mqtt');
    final socket = _FakeClientSocket(
      uri: uri,
      isMqtt: isMqtt,
      cluster: this,
    );
    onSocketCreated?.call(socket);
    return socket;
  }

  void _registerItty(String path, _FakeClientSocket client) {
    _ittyChannels.putIfAbsent(path, () => <_FakeClientSocket>{}).add(client);
  }

  void _unregisterItty(String path, _FakeClientSocket client) {
    _ittyChannels[path]?.remove(client);
  }

  void _broadcastItty(String path, String rawJson) {
    final peers = List<_FakeClientSocket>.of(
      _ittyChannels[path] ?? const <_FakeClientSocket>{},
    );
    dynamic parsed;
    try {
      parsed = jsonDecode(rawJson);
    } catch (_) {
      parsed = rawJson;
    }
    final wrapped = jsonEncode(<String, dynamic>{
      'type': 'message',
      'uid': 'fake_uid',
      'message': parsed,
    });
    for (final peer in peers) {
      peer.deliverFromServer(wrapped);
    }
  }

  void _subscribeMqtt(
    String hostKey,
    String topic,
    _FakeClientSocket client,
  ) {
    final hostMap = _mqttSubscribers.putIfAbsent(
      hostKey,
      () => <String, Set<_FakeClientSocket>>{},
    );
    hostMap.putIfAbsent(topic, () => <_FakeClientSocket>{}).add(client);

    final retained = _mqttRetained[hostKey]?[topic];
    if (retained != null && retained.isNotEmpty) {
      client.deliverFromServer(_encodeMqttPublish(topic, retained));
    }
  }

  void _unregisterMqtt(String hostKey, _FakeClientSocket client) {
    final hostMap = _mqttSubscribers[hostKey];
    if (hostMap == null) return;
    for (final subs in hostMap.values) {
      subs.remove(client);
    }
  }

  void _publishMqtt(
    String hostKey,
    String topic,
    Uint8List payload, {
    required bool retain,
  }) {
    if (retain) {
      final retainedMap =
          _mqttRetained.putIfAbsent(hostKey, () => <String, Uint8List>{});
      if (payload.isEmpty) {
        retainedMap.remove(topic);
      } else {
        retainedMap[topic] = payload;
      }
    }
    if (payload.isEmpty) return;

    final peers = List<_FakeClientSocket>.of(
      _mqttSubscribers[hostKey]?[topic] ?? const <_FakeClientSocket>{},
    );
    final frame = _encodeMqttPublish(topic, payload);
    for (final peer in peers) {
      peer.deliverFromServer(frame);
    }
  }

  Uint8List _encodeMqttPublish(String topic, Uint8List payload) {
    final tb = utf8.encode(topic);
    final topicHeader = <int>[(tb.length >> 8) & 0xFF, tb.length & 0xFF, ...tb];
    final remLen = topicHeader.length + payload.length;
    final varint = <int>[];
    var x = remLen;
    do {
      var b = x % 128;
      x ~/= 128;
      if (x > 0) b |= 0x80;
      varint.add(b);
    } while (x > 0);
    return Uint8List.fromList(<int>[0x30, ...varint, ...topicHeader, ...payload]);
  }
}

class _FailingWebSocketChannel extends _BaseFakeWebSocketChannel {
  @override
  Future<void> get ready =>
      Future<void>.error(WebSocketChannelException('Connection refused'));

  @override
  Stream<dynamic> get stream => Stream<dynamic>.error(
        WebSocketChannelException('Connection refused'),
      );

  @override
  late final WebSocketSink sink =
      _ClosableSink(StreamController<dynamic>()..stream.listen((_) {}));

  @override
  int? get closeCode => 1006;

  @override
  String? get closeReason => 'refused';

  @override
  String? get protocol => null;
}

class _FakeClientSocket extends _BaseFakeWebSocketChannel {
  _FakeClientSocket({
    required this.uri,
    required this.isMqtt,
    required this.cluster,
  }) {
    _outgoing.stream.listen(_handleClientSent, onDone: _cleanup);
    if (!isMqtt) {
      cluster._registerItty(uri.path, this);
    }
  }

  final Uri uri;
  final bool isMqtt;
  final _FakeRelayCluster cluster;

  final StreamController<dynamic> _incoming = StreamController<dynamic>();
  final StreamController<dynamic> _outgoing = StreamController<dynamic>();
  bool _closed = false;

  String get _hostKey => '${uri.host}:${uri.hasPort ? uri.port : 443}';

  @override
  Future<void> get ready => Future<void>.value();

  @override
  Stream<dynamic> get stream => _incoming.stream;

  @override
  late final WebSocketSink sink = _ClosableSink(_outgoing);

  @override
  int? get closeCode => _closed ? 1000 : null;

  @override
  String? get closeReason => null;

  @override
  String? get protocol => isMqtt ? 'mqtt' : null;

  void deliverFromServer(dynamic frame) {
    if (!_closed && !_incoming.isClosed) {
      scheduleMicrotask(() {
        if (!_closed && !_incoming.isClosed) {
          _incoming.add(frame);
        }
      });
    }
  }

  /// Simulates mobile OS killing background WebSocket when user switches apps.
  void dropByMobileOs() {
    if (_closed) return;
    _cleanup();
    if (!_incoming.isClosed) {
      _incoming.close();
    }
  }

  void _handleClientSent(dynamic data) {
    if (_closed) return;
    if (!isMqtt) {
      cluster._broadcastItty(uri.path, data.toString());
      return;
    }

    final bytes = data is Uint8List
        ? data
        : Uint8List.fromList((data as List<int>));
    if (bytes.isEmpty) return;
    final packetType = bytes[0] & 0xF0;

    var idx = 1;
    var mult = 1;
    var remLen = 0;
    while (idx < bytes.length) {
      final b = bytes[idx++];
      remLen += (b & 0x7F) * mult;
      mult *= 128;
      if ((b & 0x80) == 0) break;
    }
    final body = bytes.sublist(idx, min(bytes.length, idx + remLen));

    switch (packetType) {
      case 0x10: // CONNECT
        cluster.mqttConnectPackets.add(bytes);
        deliverFromServer(Uint8List.fromList(const <int>[0x20, 0x02, 0x00, 0x00]));
      case 0x80: // SUBSCRIBE
        final pktIdMsb = body[0];
        final pktIdLsb = body[1];
        final topicLen = (body[2] << 8) | body[3];
        final topic = utf8.decode(body.sublist(4, 4 + topicLen));
        deliverFromServer(
          Uint8List.fromList(<int>[0x90, 0x03, pktIdMsb, pktIdLsb, 0x00]),
        );
        cluster._subscribeMqtt(_hostKey, topic, this);
      case 0x30: // PUBLISH
        final retain = (bytes[0] & 0x01) != 0;
        final topicLen = (body[0] << 8) | body[1];
        final topic = utf8.decode(body.sublist(2, 2 + topicLen));
        final payload = Uint8List.fromList(body.sublist(2 + topicLen));
        cluster._publishMqtt(_hostKey, topic, payload, retain: retain);
      case 0xC0: // PINGREQ
        deliverFromServer(Uint8List.fromList(const <int>[0xD0, 0x00]));
      case 0xE0: // DISCONNECT
        dropByMobileOs();
    }
  }

  void _cleanup() {
    _closed = true;
    if (isMqtt) {
      cluster._unregisterMqtt(_hostKey, this);
    } else {
      cluster._unregisterItty(uri.path, this);
    }
  }
}

class _ClosableSink extends _BaseFakeWebSocketSink {
  _ClosableSink(this._controller) : super(_controller.sink);
  final StreamController<dynamic> _controller;

  @override
  Future<dynamic> close([int? closeCode, String? closeReason]) {
    return _controller.close();
  }
}

void main() {
  group('MqttWsRoomTransport & Mobile Two-Phone Resilience', () {
    test(
        'does NOT deadlock when non-443 brokers hang forever and connects via port 443',
        () async {
      final cluster = _FakeRelayCluster();

      final transport = MqttWsRoomTransport(
        legConnectTimeout: const Duration(milliseconds: 120),
        initialConnectTimeout: const Duration(seconds: 2),
        parallelSettleDelay: const Duration(milliseconds: 30),
        enableAutoReconnect: false,
        channelConnector: (uri, {protocols}) => cluster.connectForDevice(
          uri,
          protocols: protocols,
          // Simulate emqx, hivemq, mosquitto hanging forever on mobile carrier!
          hungHosts: const <String>{
            'broker.emqx.io',
            'broker.hivemq.com',
            'test.mosquitto.org',
          },
        ),
      );

      final sw = Stopwatch()..start();
      await transport.connect('482915');
      expect(transport.isConnected, isTrue);
      // Both port-443 endpoints (itty.ws + public.cloud.shiftr.io) succeeded!
      expect(transport.connectedRelayCount, equals(2));
      expect(sw.elapsedMilliseconds, lessThan(800));

      // Verify shiftr.io received MQTT username+password flags (0xC2)
      expect(cluster.mqttConnectPackets, isNotEmpty);
      expect(cluster.mqttConnectPackets.first[9], equals(0xC2));

      // Disconnect must return immediately without hanging on the 3 hung sockets
      await transport.disconnect().timeout(const Duration(milliseconds: 300));
      transport.dispose();
    });

    test(
        'two phones on different networks connect without split-broker isolation and deduplicate frames',
        () async {
      final cluster = _FakeRelayCluster();

      // Phone 1 (Wi-Fi): reaches itty.ws (443), shiftr.io (443), hivemq (8884)
      RoomTransport createPhone1Transport() => MqttWsRoomTransport(
            legConnectTimeout: const Duration(milliseconds: 120),
            parallelSettleDelay: const Duration(milliseconds: 30),
            enableAutoReconnect: false,
            channelConnector: (uri, {protocols}) => cluster.connectForDevice(
              uri,
              protocols: protocols,
              blockedHosts: const <String>{
                'broker.emqx.io',
                'test.mosquitto.org',
              },
            ),
          );

      // Phone 2 (Mobile 4G): non-443 ports blocked, reaches itty.ws (443) & shiftr.io (443)
      RoomTransport createPhone2Transport() => MqttWsRoomTransport(
            legConnectTimeout: const Duration(milliseconds: 120),
            parallelSettleDelay: const Duration(milliseconds: 30),
            enableAutoReconnect: false,
            channelConnector: (uri, {protocols}) => cluster.connectForDevice(
              uri,
              protocols: protocols,
              hungHosts: const <String>{
                'broker.hivemq.com',
                'broker.emqx.io',
                'test.mosquitto.org',
              },
            ),
          );

      final hostVm = GameViewModel(random: Random(1), enableAnimations: false);
      final guestVm = GameViewModel(random: Random(2), enableAnimations: false);
      final hostMp = MultiplayerService(
        transportFactory: createPhone1Transport,
        random: Random(10),
      )..attachViewModel(hostVm);
      final guestMp = MultiplayerService(
        transportFactory: createPhone2Transport,
        random: Random(20),
      )..attachViewModel(guestVm);

      addTearDown(() {
        hostMp.dispose();
        guestMp.dispose();
        hostVm.dispose();
        guestVm.dispose();
      });

      final code = await hostMp.createRoom(hostNickname: 'Телефон 1 (Wi-Fi)');
      expect(code, isNotNull);
      expect(hostMp.status, equals(MultiplayerStatus.inLobby));

      final joined = await guestMp.joinRoom(
        code: code!,
        nickname: 'Телефон 2 (LTE)',
      );
      expect(joined, isTrue);
      await Future<void>.delayed(const Duration(milliseconds: 40));

      // Exactly 2 slots (no duplicate joins despite 2 overlapping port-443 relays!)
      expect(hostMp.slots.length, equals(2));
      expect(guestMp.slots.length, equals(2));

      expect(await hostMp.startMatch(), isTrue);
      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(guestVm.isMultiplayer, isTrue);
      expect(guestVm.players.length, equals(2));
    });

    test(
        'host recovers after mobile browser background drop when sharing room code',
        () async {
      final cluster = _FakeRelayCluster();
      final hostSockets = <_FakeClientSocket>[];

      RoomTransport createHostTransport() => MqttWsRoomTransport(
            endpoints: const <RoomRelayEndpoint>[
              RoomRelayEndpoint.ittyWs('wss://itty.ws/c'),
              RoomRelayEndpoint.mqttWs(
                'wss://public.cloud.shiftr.io',
                username: 'public',
                password: 'public',
              ),
            ],
            legConnectTimeout: const Duration(milliseconds: 120),
            parallelSettleDelay: const Duration(milliseconds: 20),
            enableAutoReconnect: true,
            channelConnector: (uri, {protocols}) => cluster.connectForDevice(
              uri,
              protocols: protocols,
              onSocketCreated: hostSockets.add,
            ),
          );

      RoomTransport createGuestTransport() => MqttWsRoomTransport(
            endpoints: const <RoomRelayEndpoint>[
              RoomRelayEndpoint.ittyWs('wss://itty.ws/c'),
              RoomRelayEndpoint.mqttWs(
                'wss://public.cloud.shiftr.io',
                username: 'public',
                password: 'public',
              ),
            ],
            legConnectTimeout: const Duration(milliseconds: 120),
            parallelSettleDelay: const Duration(milliseconds: 20),
            enableAutoReconnect: true,
            channelConnector: (uri, {protocols}) => cluster.connectForDevice(
              uri,
              protocols: protocols,
            ),
          );

      final hostVm = GameViewModel(enableAnimations: false);
      final guestVm = GameViewModel(enableAnimations: false);
      final hostMp = MultiplayerService(
        transportFactory: createHostTransport,
        random: Random(77),
      )..attachViewModel(hostVm);
      final guestMp = MultiplayerService(
        transportFactory: createGuestTransport,
        random: Random(88),
        joinTimeout: const Duration(seconds: 4),
      )..attachViewModel(guestVm);

      addTearDown(() {
        hostMp.dispose();
        guestMp.dispose();
        hostVm.dispose();
        guestVm.dispose();
      });

      final code = await hostMp.createRoom(hostNickname: 'Ведущий iPhone');
      expect(code, isNotNull);
      expect(hostMp.isTransportConnected, isTrue);

      // Simulate Host switching to Telegram -> mobile OS closes all active WebSockets!
      for (final s in List<_FakeClientSocket>.of(hostSockets)) {
        s.dropByMobileOs();
      }
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(hostMp.isTransportConnected, isFalse);

      // Guest starts joining while Host is returning from Telegram...
      final joinFuture = guestMp.joinRoom(
        code: code!,
        nickname: 'Гость Android',
      );

      await Future<void>.delayed(const Duration(milliseconds: 120));
      // Host returns to browser tab -> lifecycle resume triggers immediate reconnect
      hostMp.resumeConnection();

      expect(await joinFuture, isTrue);
      expect(hostMp.isTransportConnected, isTrue);
      expect(hostMp.slots.length, equals(2));
      expect(guestMp.slots.length, equals(2));
    });
  });
}
