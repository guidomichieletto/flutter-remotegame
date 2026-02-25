import 'package:remotegame_server/game.dart';
import 'package:remotegame_server/player.dart';

class Matchmaker {
  final List<Player> _queue = [];
  final Map<String, Game> games = {};
  int _gameCounter = 0;

  Game? tryMatch(Player p) {
    if (_queue.isNotEmpty) {
      final other = _queue.removeAt(0);
      final id = 'g${_gameCounter++}';
      // assign X to first, O to second
      final game = Game(id, p, other);
      games[p.id] = game;
      games[other.id] = game;
      return game;
    } else {
      _queue.add(p);
      return null;
    }
  }

  void removeFromQueue(Player p) {
    _queue.removeWhere((e) => e.id == p.id);
  }

  void removeGame(Game g) {
    games.remove(g.xPlayer.id);
    games.remove(g.oPlayer.id);
  }
}