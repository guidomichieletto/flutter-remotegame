enum GamePhase { waiting, playing, finished }

class GameState {
  final List<String> board;       // 9 celle: "", "X", "O"
  final String mySymbol;          // "X" o "O"
  final String nextTurn;          // "X" o "O"
  final GamePhase phase;
  final String? winner;           // "X", "O", "draw" o null
  final List<int>? winningLine;
  final String playerName;
  final String? opponentName;

  const GameState({
    required this.board,
    required this.mySymbol,
    required this.nextTurn,
    required this.phase,
    this.winner,
    this.winningLine,
    required this.playerName,
    this.opponentName,
  });

  bool get isMyTurn => nextTurn == mySymbol;

  GameState copyWith({
    List<String>? board,
    String? mySymbol,
    String? nextTurn,
    GamePhase? phase,
    String? winner,
    List<int>? winningLine,
    String? playerName,
    String? opponentName,
  }) {
    return GameState(
      board: board ?? this.board,
      mySymbol: mySymbol ?? this.mySymbol,
      nextTurn: nextTurn ?? this.nextTurn,
      phase: phase ?? this.phase,
      winner: winner ?? this.winner,
      winningLine: winningLine ?? this.winningLine,
      playerName: playerName ?? this.playerName,
      opponentName: opponentName ?? this.opponentName,
    );
  }

  static GameState initial(String playerName) => GameState(
        board: List.filled(9, ''),
        mySymbol: '',
        nextTurn: 'X',
        phase: GamePhase.waiting,
        playerName: playerName,
      );
}