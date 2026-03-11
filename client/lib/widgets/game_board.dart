import 'package:flutter/material.dart';

import '../models/game_state.dart';

class GameBoard extends StatelessWidget {
  final GameState gameState;
  final void Function(int index) onCellTap;

  const GameBoard({
    super.key,
    required this.gameState,
    required this.onCellTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF16213E),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.4),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        itemCount: 9,
        itemBuilder: (context, index) {
          final isWinning =
              gameState.winningLine?.contains(index) ?? false;
          return _BoardCell(
            symbol: gameState.board[index],
            isWinning: isWinning,
            isMyTurn: gameState.isMyTurn,
            isFinished: gameState.phase == GamePhase.finished,
            onTap: () => onCellTap(index),
          );
        },
      ),
    );
  }
}

// ─── Singola cella ────────────────────────────────────────────────────────────

class _BoardCell extends StatefulWidget {
  final String symbol;
  final bool isWinning;
  final bool isMyTurn;
  final bool isFinished;
  final VoidCallback onTap;

  const _BoardCell({
    required this.symbol,
    required this.isWinning,
    required this.isMyTurn,
    required this.isFinished,
    required this.onTap,
  });

  @override
  State<_BoardCell> createState() => _BoardCellState();
}

class _BoardCellState extends State<_BoardCell>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _scaleAnim = Tween(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.elasticOut),
    );
    if (widget.symbol.isNotEmpty) _controller.value = 1.0;
  }

  @override
  void didUpdateWidget(_BoardCell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.symbol.isNotEmpty && oldWidget.symbol.isEmpty) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color get _cellColor {
    if (widget.isWinning) return const Color(0xFF533483);
    return const Color(0xFF0F3460);
  }

  @override
  Widget build(BuildContext context) {
    final canTap = widget.symbol.isEmpty && widget.isMyTurn && !widget.isFinished;

    return GestureDetector(
      onTap: canTap ? widget.onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        decoration: BoxDecoration(
          color: _cellColor,
          borderRadius: BorderRadius.circular(14),
          border: widget.isWinning
              ? Border.all(color: Colors.purpleAccent.withOpacity(0.6), width: 2)
              : null,
          boxShadow: widget.isWinning
              ? [
                  BoxShadow(
                    color: Colors.purpleAccent.withOpacity(0.3),
                    blurRadius: 12,
                  )
                ]
              : null,
        ),
        child: Center(
          child: widget.symbol.isEmpty
              ? (canTap
                  ? Icon(
                      Icons.add,
                      color: Colors.white.withOpacity(0.1),
                      size: 28,
                    )
                  : null)
              : ScaleTransition(
                  scale: _scaleAnim,
                  child: _SymbolText(symbol: widget.symbol),
                ),
        ),
      ),
    );
  }
}

class _SymbolText extends StatelessWidget {
  final String symbol;
  const _SymbolText({required this.symbol});

  @override
  Widget build(BuildContext context) {
    final isX = symbol == 'X';
    return Text(
      symbol,
      style: TextStyle(
        fontSize: 42,
        fontWeight: FontWeight.w900,
        color: isX ? const Color(0xFFE94560) : const Color(0xFF00B4D8),
        height: 1,
      ),
    );
  }
}