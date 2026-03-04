import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';

void main() {
  runApp(const TrisClientApp());
}

class TrisClientApp extends StatelessWidget {
  const TrisClientApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tris',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        scaffoldBackgroundColor: const Color(0xFF1a1a2e),
      ),
      home: const TrisGame(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class TrisGame extends StatefulWidget {
  const TrisGame({Key? key}) : super(key: key);

  @override
  State<TrisGame> createState() => _TrisGameState();
}

class _TrisGameState extends State<TrisGame> with SingleTickerProviderStateMixin {
  List<String> board = List.filled(9, '');
  bool isXTurn = true;
  String winner = '';
  List<int> winningLine = [];
  int scoreX = 0;
  int scoreO = 0;
  late AnimationController _animationController;

  // Server
  Socket? _socket;
  StreamSubscription<String>? _socketLinesSub;
  TextEditingController _hostController = TextEditingController();
  TextEditingController _portController = TextEditingController();
  String _serverHost = '192.168.1.100';
  int _serverPort = 4040;
  String _playerName = 'Player';
  String _mySymbol = ''; // 'X' or 'O'
  bool _isConnected = false;
  bool _isMyTurn = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _hostController.text = _serverHost;
    _portController.text = _serverPort.toString();
  }

  @override
  void dispose() {
    _socketLinesSub?.cancel();
    _socket?.destroy();
    _hostController.dispose();
    _portController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  void _makeMove(int index) {
    if (board[index] != '' || winner != '') return;

    if (_isConnected) {
      if (!_isMyTurn) return;
      _sendMessage({'type': 'move', 'index': index});
      setState(() {
        _isMyTurn = false;
      });
    } else {
      setState(() {
        board[index] = isXTurn ? 'X' : 'O';
        _checkWinner();
        if (winner == '') isXTurn = !isXTurn;
      });
      _animationController.forward(from: 0);
    }
  }

  void _checkWinner() {
    const lines = [
      [0, 1, 2], [3, 4, 5], [6, 7, 8],
      [0, 3, 6], [1, 4, 7], [2, 5, 8],
      [0, 4, 8], [2, 4, 6],
    ];

    for (var line in lines) {
      String first = board[line[0]];
      if (first != '' && first == board[line[1]] && first == board[line[2]]) {
        winner = first;
        winningLine = line;
        if (first == 'X') scoreX++; else scoreO++;
        return;
      }
    }

    if (!board.contains('')) winner = 'Pareggio';
  }

  void _resetGame() {
    setState(() {
      board = List.filled(9, '');
      isXTurn = true;
      winner = '';
      winningLine = [];
      _mySymbol = '';
      _isMyTurn = false;
    });
  }

  void _resetScore() {
    setState(() {
      scoreX = 0;
      scoreO = 0;
      _resetGame();
    });
  }

  // --- Networking methods ---
  Future<void> _connect() async {
    _serverHost = _hostController.text.trim();
    _serverPort = int.tryParse(_portController.text) ?? _serverPort;
    _playerName = 'Player';
    try {
      final socket = await Socket.connect(_serverHost, _serverPort, timeout: const Duration(seconds: 5));
      _socket = socket;
      _isConnected = true;
      // Listen by lines (newline-delimited JSON)
      _socketLinesSub = utf8.decoder.bind(socket).transform(const LineSplitter()).listen((line) {
        try {
          final msg = json.decode(line);
          _handleMessage(msg);
        } catch (e) {
          // ignore parse errors
        }
      }, onDone: () {
        _disconnect();
      }, onError: (_) {
        _disconnect();
      });
      // send join
      _sendMessage({'type': 'join', 'name': _playerName});
      setState(() {});
    } catch (e) {
      _disconnect();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Connessione fallita: $e')));
    }
  }

  void _disconnect() {
    _socketLinesSub?.cancel();
    try {
      _socket?.destroy();
    } catch (_) {}
    _socket = null;
    _isConnected = false;
    _mySymbol = '';
    _isMyTurn = false;
    setState(() {});
  }

  void _sendMessage(Map<String, dynamic> msg) {
    if (_socket == null) return;
    try {
      final line = json.encode(msg) + '\n';
      _socket!.add(utf8.encode(line));
    } catch (_) {}
  }

  void _handleMessage(dynamic msg) {
    if (msg is! Map) return;
    final type = msg['type'];
    if (type == 'assign') {
      // {type: 'assign', symbol: 'X', firstTurn: true}
      setState(() {
        _mySymbol = msg['symbol'] ?? '';
        _isMyTurn = msg['firstTurn'] == true;
      });
    } else if (type == 'start') {
      // optional starting board
      if (msg['board'] is List) {
        final b = List<String>.from(msg['board'].map((e) => e?.toString() ?? ''));
        setState(() {
          board = b;
          winner = '';
          winningLine = [];
        });
      }
    } else if (type == 'update') {
      // {type:'update', board: [...], next: 'X'}
      if (msg['board'] is List) {
        final b = List<String>.from(msg['board'].map((e) => e?.toString() ?? ''));
        setState(() {
          board = b;
          isXTurn = (msg['next'] ?? 'X') == 'X';
          _checkWinner();
          // set turn for local player
          _isMyTurn = (_mySymbol != '' && _mySymbol == (isXTurn ? 'X' : 'O'));
        });
      }
    } else if (type == 'move') {
      // {type:'move', index:4, symbol:'O'} server notifies a move
      final idx = msg['index'];
      final sym = msg['symbol'];
      if (idx is int && sym is String) {
        setState(() {
          if (board[idx] == '') board[idx] = sym;
          _checkWinner();
          // determine who moves next
          if (winner == '') isXTurn = !isXTurn;
          _isMyTurn = (_mySymbol != '' && _mySymbol == (isXTurn ? 'X' : 'O'));
        });
        _animationController.forward(from: 0);
      }
    } else if (type == 'result') {
      // {type:'result', winner: 'X'|'O'|'draw', board: [...], winningLine: [a,b,c]}
      if (msg['board'] is List) {
        final b = List<String>.from(msg['board'].map((e) => e?.toString() ?? ''));
        setState(() {
          board = b;
          final w = msg['winner'];
          if (w == 'draw' || w == 'Pareggio') winner = 'Pareggio'; else winner = (w is String) ? w : '';
          winningLine = msg['winningLine'] is List ? List<int>.from(msg['winningLine'].map((e) => e as int)) : [];
          _isMyTurn = !_isMyTurn; // after game end, turn can be considered switched (for next game)
        });
      }
    } else if (type == 'error') {
      final text = msg['message'] ?? 'Errore';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Header con titolo
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Text(
                'TRIS',
                style: TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 8,
                ),
              ),
            ),

            // Connection panel
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _hostController,
                      decoration: const InputDecoration(labelText: 'Server IP', filled: true),
                      onChanged: (v) => _serverHost = v,
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 90,
                    child: TextField(
                      controller: _portController,
                      decoration: const InputDecoration(labelText: 'Port', filled: true),
                      keyboardType: TextInputType.number,
                      onChanged: (v) => _serverPort = int.tryParse(v) ?? _serverPort,
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: _isConnected ? _disconnect : _connect,
                    child: Text(_isConnected ? 'Disconnect' : 'Connect'),
                  ),
                ],
              ),
            ),

            // Punteggio
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildScoreCard('X', scoreX, Colors.blue),
                  _buildScoreCard('O', scoreO, Colors.red),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Turno corrente
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              decoration: BoxDecoration(
                color: isXTurn ? Colors.blue.withOpacity(0.2) : Colors.red.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isXTurn ? Colors.blue : Colors.red,
                  width: 2,
                ),
              ),
                child: Text(
                _isConnected
                  ? (_isMyTurn ? 'Il tuo turno (${_mySymbol})' : 'Turno avversario')
                  : (winner == ''
                    ? 'Turno di: ${isXTurn ? "X" : "O"}'
                    : winner == 'Pareggio'
                      ? 'Pareggio!'
                      : 'Vittoria di $winner!'),
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),

            const SizedBox(height: 30),

            // Griglia di gioco
            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: GridView.builder(
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                      ),
                      itemCount: 9,
                      itemBuilder: (context, index) {
                        bool isWinningCell = winningLine.contains(index);
                        return _buildCell(index, isWinningCell);
                      },
                    ),
                  ),
                ),
              ),
            ),

            // Pulsanti
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildButton(
                    'Nuova Partita',
                    Icons.refresh,
                    Colors.blue,
                    _isConnected
                        ? () {
                            _sendMessage({'type': 'join', 'name': _playerName});
                            _resetGame();
                          }
                        : null,
                  ),
                  _buildButton(
                    'Reset Punteggio',
                    Icons.restart_alt,
                    Colors.orange,
                    _isConnected ? _resetScore : null,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScoreCard(String player, int score, Color color) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 8),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: color, width: 2),
        ),
        child: Column(
          children: [
            Text(
              player,
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              score.toString(),
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCell(int index, bool isWinning) {
    String value = board[index];
    Color cellColor = const Color(0xFF16213e);
    Color textColor = value == 'X' ? Colors.blue : Colors.red;

    if (isWinning) {
      cellColor = textColor.withOpacity(0.3);
    }

    return GestureDetector(
      onTap: () => _makeMove(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: cellColor,
          borderRadius: BorderRadius.circular(15),
          boxShadow: isWinning
              ? [
                  BoxShadow(
                    color: textColor.withOpacity(0.5),
                    blurRadius: 15,
                    spreadRadius: 2,
                  )
                ]
              : [],
        ),
        child: Center(
          child: AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 200),
            style: TextStyle(
              fontSize: value != '' ? 60 : 0,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
            child: Text(value),
          ),
        ),
      ),
    );
  }

  Widget _buildButton(String text, IconData icon, Color color, VoidCallback? onPressed) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8.0),
        child: ElevatedButton.icon(
          onPressed: onPressed,
          icon: Icon(icon, color: Colors.white),
          label: Text(
            text,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: color,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 5,
          ),
        ),
      ),
    );
  }
}