import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:remotegame_server/player.dart';
import 'package:remotegame_server/matchmaker.dart';

class TcpGameServer {
  final Matchmaker _matchMaker = Matchmaker();
  int _playerCounter = 0;

  Future<void> start({int port = 4040, InternetAddress? address}) async {
    final server = await ServerSocket.bind(address ?? InternetAddress.anyIPv4, port);
    print('Server listening on ${server.address.address}:$port');
    server.listen((client) => _handleClient(client));
  }

  void _handleClient(Socket socket) {
    final id = 'p${_playerCounter++}';
    final player = Player(id, '', socket);

    print('Client connected: $id from ${socket.remoteAddress.address}:${socket.remotePort}');

    final subscription = utf8.decoder.bind(socket)
        .transform(const LineSplitter())
        .listen((line) => _handleLine(player, line), onDone: () => _handleDisconnect(player), onError: (e) => _handleDisconnect(player));

    // attach socket done handler to cancel subscription
    socket.done.then((_) async {
      await subscription.cancel();
    });
  }

  void _handleDisconnect(Player p) {
    print('Client disconnected: ${p.id}');
    _matchMaker.removeFromQueue(p);
    final game = _matchMaker.games[p.id];
    if (game != null) {
      final opponent = (game.xPlayer.id == p.id) ? game.oPlayer : game.xPlayer;
      opponent.send({'type': 'error', 'message': 'Opponent disconnected'});
      try {
        _matchMaker.removeGame(game);
      } catch (e) {}
    }
    try {
      p.socket.destroy();
    } catch (e) {}
  }

  void _handleLine(Player p, String line) {
    Map msg;
    try {
      msg = jsonDecode(line) as Map;
    } catch (e) {
      p.send({'type': 'error', 'message': 'Invalid JSON'});
      return;
    }

    final type = msg['type'];
    if (type == 'join') {
      final name = (msg['name'] ?? '') as String;
      p.name = name;
      final game = _matchMaker.tryMatch(p);
      if (game != null) {
        // send assign
        final p1 = game.xPlayer;
        final p2 = game.oPlayer;
        p1.send({'type': 'assign', 'symbol': 'X', 'firstTurn': game.turn == 'X'});
        p2.send({'type': 'assign', 'symbol': 'O', 'firstTurn': game.turn == 'O'});
        // send start
        final startMsg = {'type': 'start', 'board': game.board, 'first': game.turn};
        game.broadcast(startMsg);
      } else {
        // queued, notify (optional)
        p.send({'type': 'update', 'message': 'queued'});
      }
      return;
    }

    if (type == 'move') {
      final idx = msg['index'];
      if (idx is! int) {
        p.send({'type': 'error', 'message': 'Invalid index'});
        return;
      }
      final game = _matchMaker.games[p.id];
      if (game == null) {
        p.send({'type': 'error', 'message': 'No game found'});
        return;
      }
      final playerInGame = (game.xPlayer.id == p.id) ? game.xPlayer : ((game.oPlayer.id == p.id) ? game.oPlayer : null);
      if (playerInGame == null) {
        p.send({'type': 'error', 'message': 'Player not in game'});
        return;
      }
      final err = game.applyMove(playerInGame, idx);
      if (err != null) {
        playerInGame.send(err);
      } else {
        // if game finished, remove mapping
        // if (game.finished) _matchMaker.removeGame(game);
      }
      return;
    }

    if (type == 'ping') {
      final ts = msg['ts'];
      p.send({'type': 'pong', 'ts': ts});
      return;
    }

    p.send({'type': 'error', 'message': 'Unknown message type'});
  }
}
