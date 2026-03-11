
import 'package:flutter/foundation.dart';

import '../models/game_message.dart';
import '../models/game_state.dart';
import '../services/tcp_client.dart';

enum ConnectionStatus { disconnected, connecting, connected }

class GameProvider extends ChangeNotifier {
  final TcpClient _client = TcpClient();

  ConnectionStatus _connectionStatus = ConnectionStatus.disconnected;
  GameState? _gameState;
  String? _errorMessage;
  String? _statusMessage;

  ConnectionStatus get connectionStatus => _connectionStatus;
  GameState? get gameState => _gameState;
  String? get errorMessage => _errorMessage;
  String? get statusMessage => _statusMessage;
  bool get isConnected => _client.isConnected;

  // ─── Connessione ────────────────────────────────────────────────────────────

  Future<bool> connect({
    required String host,
    required int port,
    required String playerName,
  }) async {
    _setStatus(ConnectionStatus.connecting, 'Connessione in corso…');
    try {
      await _client.connect(
        host: host,
        port: port,
        onMessage: _handleMessage,
        onError: _handleError,
        onDisconnected: _handleDisconnected,
      );
      _gameState = GameState.initial(playerName);
      _setStatus(ConnectionStatus.connected, 'Connesso. In attesa di un avversario…');
      _client.sendJoin(playerName);
      return true;
    } catch (e) {
      _setStatus(ConnectionStatus.disconnected, null);
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<void> disconnect() async {
    await _client.disconnect();
    _gameState = null;
    _setStatus(ConnectionStatus.disconnected, null);
  }

  // ─── Azioni di gioco ────────────────────────────────────────────────────────

  void makeMove(int index) {
    final gs = _gameState;
    if (gs == null) return;
    if (!gs.isMyTurn) return;
    if (gs.board[index].isNotEmpty) return;
    if (gs.phase != GamePhase.playing) return;
    _client.sendMove(index);
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  // ─── Gestione messaggi server ────────────────────────────────────────────────

  void _handleMessage(GameMessage msg) {
    switch (msg.type) {
      case 'assign':
        _handleAssign(msg.data);
      case 'start':
        _handleStart(msg.data);
      case 'move':
        _handleMove(msg.data);
      case 'update':
        _handleUpdate(msg.data);
      case 'result':
        _handleResult(msg.data);
      case 'error':
        _errorMessage = msg.data['message'] as String? ?? 'Errore sconosciuto';
        notifyListeners();
      case 'pong':
        // noop
        break;
    }
  }

  void _handleAssign(Map<String, dynamic> data) {
    final symbol = data['symbol'] as String;
    final firstTurn = data['firstTurn'] as bool? ?? false;
    _gameState = _gameState?.copyWith(
      mySymbol: symbol,
      nextTurn: firstTurn ? symbol : (symbol == 'X' ? 'O' : 'X'),
    );
    _statusMessage = 'Sei il simbolo $symbol. ${firstTurn ? "Tocca a te iniziare!" : "L\'avversario inizia."}';
    notifyListeners();
  }

  void _handleStart(Map<String, dynamic> data) {
    final board = (data['board'] as List<dynamic>?)
            ?.map((e) => e as String)
            .toList() ??
        List.filled(9, '');
    final first = data['first'] as String? ?? 'X';
    _gameState = _gameState?.copyWith(
      board: board,
      nextTurn: first,
      phase: GamePhase.playing,
    );
    _statusMessage = null;
    notifyListeners();
  }

  void _handleMove(Map<String, dynamic> data) {
    final index = data['index'] as int;
    final symbol = data['symbol'] as String;
    final gs = _gameState;
    if (gs == null) return;

    final newBoard = List<String>.from(gs.board);
    newBoard[index] = symbol;
    _gameState = gs.copyWith(
      board: newBoard,
      phase: GamePhase.playing,
      // nextTurn verrà aggiornato dall'update successivo
    );
    notifyListeners();
  }

  void _handleUpdate(Map<String, dynamic> data) {
    final board = (data['board'] as List<dynamic>?)
            ?.map((e) => e as String)
            .toList() ??
        _gameState?.board;
    final next = data['next'] as String?;
    final gs = _gameState;
    if (gs == null) return;
    _gameState = gs.copyWith(
      board: board,
      nextTurn: next ?? gs.nextTurn,
      phase: GamePhase.playing,
    );
    notifyListeners();
  }

  void _handleResult(Map<String, dynamic> data) {
    final winner = data['winner'] as String?;
    final board = (data['board'] as List<dynamic>?)
            ?.map((e) => e as String)
            .toList() ??
        _gameState?.board;
    final winLine = (data['winningLine'] as List<dynamic>?)
        ?.map((e) => e as int)
        .toList();
    _gameState = _gameState?.copyWith(
      board: board,
      phase: GamePhase.finished,
      winner: winner,
      winningLine: winLine,
    );
    notifyListeners();
  }

  void _handleError(String error) {
    _errorMessage = 'Errore di rete: $error';
    notifyListeners();
  }

  void _handleDisconnected() {
    _gameState = null;
    _setStatus(ConnectionStatus.disconnected, null);
    _errorMessage = 'Connessione al server persa.';
    notifyListeners();
  }

  void _setStatus(ConnectionStatus status, String? message) {
    _connectionStatus = status;
    _statusMessage = message;
    notifyListeners();
  }

  @override
  void dispose() {
    _client.disconnect();
    super.dispose();
  }
}