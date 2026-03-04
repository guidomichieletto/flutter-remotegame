import 'dart:io';
import 'dart:async';
import 'package:remotegame_server/player.dart';

class Game {
  final String id;
  final Player xPlayer;
  final Player oPlayer;
  List<String> board = List.filled(9, '');
  String turn = 'X';
  bool finished = false;

  Game(this.id, this.xPlayer, this.oPlayer) {
    xPlayer.symbol = 'X';
    oPlayer.symbol = 'O';
  }

  Player? playerBySocket(Socket s) {
    if (xPlayer.socket == s) return xPlayer;
    if (oPlayer.socket == s) return oPlayer;
    return null;
  }

  Map<String, dynamic> toUpdate() => {
        'type': 'update',
        'board': board,
        'next': turn,
      };

  void broadcast(Map msg) {
    xPlayer.send(msg);
    oPlayer.send(msg);
  }

  void sendToOpponent(Player p, Map msg) {
    if (p == xPlayer) {
      oPlayer.send(msg);
    } else {
      xPlayer.send(msg);
    }
  }

  Map<String, dynamic>? applyMove(Player p, int index) {
    if (finished) return {'type': 'error', 'message': 'Game finished'};
    if (p.symbol == null) return {'type': 'error', 'message': 'Not in game'};
    if (p.symbol != turn) return {'type': 'error', 'message': 'Not your turn'};
    if (index < 0 || index > 8) return {'type': 'error', 'message': 'Index out of range'};
    if (board[index].isNotEmpty) return {'type': 'error', 'message': 'Cell not free'};

    board[index] = p.symbol!;
    // notify move
    final moveMsg = {'type': 'move', 'index': index, 'symbol': p.symbol};
    broadcast(moveMsg);

    // check result
    final winner = _checkWinner();
    if (winner != null) {
      finished = true;
      final result = {
        'type': 'result',
        'winner': winner,
        'board': board,
        'nextPlayer': (turn == 'X') ? 'O' : 'X', // for next game
      };
      if (winner != 'draw') {
        result['winningLine'] = _winningLineFor(winner);
      }
      broadcast(result);
      // After a short delay, reset the board and start a new game.
      Timer(const Duration(seconds: 2), () {
        board = List.filled(9, '');
        finished = false;
        // alternate who starts the next game for fairness
        turn = (turn == 'X') ? 'O' : 'X';
        final startMsg = {'type': 'start', 'board': board, 'first': turn};
        broadcast(startMsg);
      });
      return null;
    }

    // switch turn
    turn = (turn == 'X') ? 'O' : 'X';
    broadcast(toUpdate());
    return null;
  }

  String? _checkWinner() {
    final lines = [
      [0, 1, 2],
      [3, 4, 5],
      [6, 7, 8],
      [0, 3, 6],
      [1, 4, 7],
      [2, 5, 8],
      [0, 4, 8],
      [2, 4, 6],
    ];
    for (final l in lines) {
      final a = board[l[0]];
      if (a.isNotEmpty && a == board[l[1]] && a == board[l[2]]) {
        return a; // 'X' or 'O'
      }
    }
    if (board.every((c) => c.isNotEmpty)) return 'draw';
    return null;
  }

  List<int> _winningLineFor(String symbol) {
    final lines = [
      [0, 1, 2],
      [3, 4, 5],
      [6, 7, 8],
      [0, 3, 6],
      [1, 4, 7],
      [2, 5, 8],
      [0, 4, 8],
      [2, 4, 6],
    ];
    for (final l in lines) {
      final a = board[l[0]];
      if (a == symbol && a == board[l[1]] && a == board[l[2]]) return l;
    }
    return [];
  }
}