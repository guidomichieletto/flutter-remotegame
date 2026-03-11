import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../models/game_message.dart';

typedef MessageHandler = void Function(GameMessage message);
typedef ErrorHandler = void Function(String error);

class TcpClient {
  Socket? _socket;
  StreamSubscription? _subscription;
  final _buffer = StringBuffer();

  bool get isConnected => _socket != null;

  /// Connette al server TCP all'indirizzo e porta specificati.
  Future<void> connect({
    required String host,
    required int port,
    required MessageHandler onMessage,
    required ErrorHandler onError,
    required VoidCallback onDisconnected,
  }) async {
    try {
      _socket = await Socket.connect(host, port,
          timeout: const Duration(seconds: 10));

      _subscription = _socket!
          .listen(
            (data) => _onData(utf8.decode(data), onMessage),
            onError: (e) => onError(e.toString()),
            onDone: () {
              _cleanup();
              onDisconnected();
            },
          );
    } on SocketException catch (e) {
      throw Exception('Connessione fallita: ${e.message}');
    }
  }

  void _onData(String data, MessageHandler onMessage) {
    _buffer.write(data);
    final raw = _buffer.toString();
    final lines = raw.split('\n');

    // L'ultima parte potrebbe essere incompleta → la teniamo nel buffer
    _buffer.clear();
    for (int i = 0; i < lines.length - 1; i++) {
      final line = lines[i].trim();
      if (line.isEmpty) continue;
      try {
        final json = jsonDecode(line) as Map<String, dynamic>;
        onMessage(GameMessage.fromJson(json));
      } catch (_) {
        // Ignora righe malformate
      }
    }
    _buffer.write(lines.last); // eventuale frammento incompleto
  }

  /// Invia un messaggio JSON terminato da newline.
  void send(Map<String, dynamic> json) {
    if (_socket == null) return;
    final line = '${jsonEncode(json)}\n';
    _socket!.write(line);
  }

  /// Invia il messaggio di join con il nome del giocatore.
  void sendJoin(String name) => send({'type': 'join', 'name': name});

  /// Invia una mossa (indice 0-8).
  void sendMove(int index) => send({'type': 'move', 'index': index});

  /// Invia un ping di keepalive.
  void sendPing() =>
      send({'type': 'ping', 'ts': DateTime.now().millisecondsSinceEpoch});

  void _cleanup() {
    _subscription?.cancel();
    _subscription = null;
    _socket = null;
    _buffer.clear();
  }

  Future<void> disconnect() async {
    _cleanup();
    await _socket?.close();
  }
}

typedef VoidCallback = void Function();