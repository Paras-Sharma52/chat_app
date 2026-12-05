import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

enum StompStatus { disconnected, connecting, connected, error }

class StompFrame {
  final String command;
  final Map<String, String> headers;
  final String body;

  StompFrame({
    required this.command,
    required this.headers,
    required this.body,
  });

  @override
  String toString() {
    final buffer = StringBuffer();
    buffer.write('$command\n');
    headers.forEach((key, value) {
      buffer.write('$key:$value\n');
    });
    buffer.write('\n');
    buffer.write(body);
    buffer.write('\x00');
    return buffer.toString();
  }

  static StompFrame? parse(String raw) {
    if (raw.trim().isEmpty) return null; // Heartbeat line
    // Strip null characters
    final clean = raw.replaceAll('\x00', '');
    final lines = clean.split('\n');
    if (lines.isEmpty) return null;

    final command = lines[0].trim();
    final headers = <String, String>{};
    int bodyStartIndex = -1;

    for (int i = 1; i < lines.length; i++) {
      final line = lines[i];
      if (line.trim().isEmpty) {
        bodyStartIndex = i + 1;
        break;
      }
      final colonIndex = line.indexOf(':');
      if (colonIndex != -1) {
        final key = line.substring(0, colonIndex).trim();
        final value = line.substring(colonIndex + 1).trim();
        headers[key] = value;
      }
    }

    String body = '';
    if (bodyStartIndex != -1 && bodyStartIndex < lines.length) {
      body = lines.sublist(bodyStartIndex).join('\n');
    }

    return StompFrame(command: command, headers: headers, body: body);
  }
}

typedef MessageCallback = void Function(Map<String, dynamic> jsonPayload, String rawBody);

class StompClient {
  WebSocketChannel? _channel;
  StreamSubscription? _subscription;
  Timer? _heartbeatTimer;
  Timer? _reconnectTimer;

  StompStatus _status = StompStatus.disconnected;
  final _statusController = StreamController<StompStatus>.broadcast();
  Stream<StompStatus> get statusStream => _statusController.stream;
  StompStatus get status => _status;
  bool get isConnected => _status == StompStatus.connected;

  String? _currentUrl;
  int _subscriptionCounter = 0;
  final Map<String, String> _subscriptionIds = {}; // destination -> subId
  final Map<String, List<MessageCallback>> _listeners = {}; // destination -> callbacks

  void _setStatus(StompStatus newStatus) {
    if (_status != newStatus) {
      _status = newStatus;
      if (!_statusController.isClosed) {
        _statusController.add(newStatus);
      }
      debugPrint('[STOMP] Status changed: $newStatus');
    }
  }

  Future<void> connect(String url) async {
    _currentUrl = url;
    if (_status == StompStatus.connecting || _status == StompStatus.connected) {
      return;
    }

    _setStatus(StompStatus.connecting);
    _reconnectTimer?.cancel();

    try {
      final uri = Uri.parse(url);
      _channel = WebSocketChannel.connect(uri);
      _channel!.ready.catchError((error) {
        debugPrint('[STOMP] WebSocket connection error: $error');
        _setStatus(StompStatus.error);
      });

      _subscription = _channel!.stream.listen(
        _onDataReceived,
        onError: (error) {
          debugPrint('[STOMP] WebSocket error: $error');
          _setStatus(StompStatus.error);
          _scheduleReconnect();
        },
        onDone: () {
          debugPrint('[STOMP] WebSocket closed');
          _setStatus(StompStatus.disconnected);
          _scheduleReconnect();
        },
        cancelOnError: false,
      );

      // Send CONNECT frame
      final connectFrame = StompFrame(
        command: 'CONNECT',
        headers: {
          'accept-version': '1.1,1.2',
          'heart-beat': '10000,10000',
        },
        body: '',
      );
      _channel!.sink.add(connectFrame.toString());
    } catch (e) {
      debugPrint('[STOMP] Connection exception: $e');
      _setStatus(StompStatus.error);
      _scheduleReconnect();
    }
  }

  void _onDataReceived(dynamic rawData) {
    final text = rawData.toString();
    if (text == '\n' || text == '\r\n') {
      // Heartbeat ping from server
      return;
    }

    final frame = StompFrame.parse(text);
    if (frame == null) return;

    switch (frame.command) {
      case 'CONNECTED':
        _setStatus(StompStatus.connected);
        _startHeartbeat();
        _resubscribeAll();
        break;

      case 'MESSAGE':
        final destination = frame.headers['destination'];
        if (destination != null) {
          _dispatchMessage(destination, frame.body);
        }
        break;

      case 'ERROR':
        debugPrint('[STOMP] Error frame received: ${frame.body}');
        break;
    }
  }

  void _dispatchMessage(String destination, String body) {
    Map<String, dynamic> jsonPayload = {};
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        jsonPayload = decoded;
      } else if (decoded is List) {
        jsonPayload = {'list': decoded};
      }
    } catch (_) {}

    final callbacks = _listeners[destination];
    if (callbacks != null) {
      for (final cb in List.of(callbacks)) {
        try {
          cb(jsonPayload, body);
        } catch (e) {
          debugPrint('[STOMP] Error in message callback for $destination: $e');
        }
      }
    }
  }

  void subscribe(String destination, MessageCallback callback) {
    _listeners.putIfAbsent(destination, () => []).add(callback);

    if (isConnected && !_subscriptionIds.containsKey(destination)) {
      _sendSubscribeFrame(destination);
    }
  }

  void unsubscribe(String destination, [MessageCallback? callback]) {
    if (callback != null) {
      _listeners[destination]?.remove(callback);
    } else {
      _listeners.remove(destination);
    }

    if ((_listeners[destination]?.isEmpty ?? true) && _subscriptionIds.containsKey(destination)) {
      final subId = _subscriptionIds.remove(destination);
      if (isConnected && subId != null) {
        final frame = StompFrame(
          command: 'UNSUBSCRIBE',
          headers: {'id': subId},
          body: '',
        );
        _channel?.sink.add(frame.toString());
      }
    }
  }

  void _sendSubscribeFrame(String destination) {
    final subId = 'sub-${++_subscriptionCounter}';
    _subscriptionIds[destination] = subId;
    final frame = StompFrame(
      command: 'SUBSCRIBE',
      headers: {
        'id': subId,
        'destination': destination,
      },
      body: '',
    );
    _channel?.sink.add(frame.toString());
    debugPrint('[STOMP] Subscribed to $destination with id $subId');
  }

  void _resubscribeAll() {
    _subscriptionIds.clear();
    for (final destination in _listeners.keys) {
      if (_listeners[destination]?.isNotEmpty ?? false) {
        _sendSubscribeFrame(destination);
      }
    }
  }

  void send(String destination, Map<String, dynamic> payload) {
    final body = jsonEncode(payload);
    final frame = StompFrame(
      command: 'SEND',
      headers: {
        'destination': destination,
        'content-type': 'application/json',
      },
      body: body,
    );
    if (isConnected && _channel != null) {
      _channel!.sink.add(frame.toString());
      debugPrint('[STOMP] Sent to $destination: $body');
    } else {
      debugPrint('[STOMP] Cannot send, not connected');
    }
  }

  void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (isConnected && _channel != null) {
        _channel!.sink.add('\n');
      }
    });
  }

  void _scheduleReconnect() {
    _heartbeatTimer?.cancel();
    _reconnectTimer?.cancel();
    if (_currentUrl != null) {
      _reconnectTimer = Timer(const Duration(seconds: 4), () {
        if (_status != StompStatus.connected) {
          debugPrint('[STOMP] Attempting reconnect to $_currentUrl...');
          connect(_currentUrl!);
        }
      });
    }
  }

  void disconnect() {
    _reconnectTimer?.cancel();
    _heartbeatTimer?.cancel();
    _subscription?.cancel();
    try {
      if (isConnected) {
        _channel?.sink.add(StompFrame(command: 'DISCONNECT', headers: {}, body: '').toString());
      }
      _channel?.sink.close();
    } catch (_) {}
    _setStatus(StompStatus.disconnected);
  }

  void dispose() {
    disconnect();
    _statusController.close();
  }
}
