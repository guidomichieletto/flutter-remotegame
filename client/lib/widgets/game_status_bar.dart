
import 'package:flutter/material.dart';

import '../models/game_state.dart';

class GameStatusBar extends StatelessWidget {
  final GameState gameState;
  final String? statusMessage;
  final String? errorMessage;
  final VoidCallback onDismissError;

  const GameStatusBar({
    super.key,
    required this.gameState,
    this.statusMessage,
    this.errorMessage,
    required this.onDismissError,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Simboli giocatori
        if (gameState.mySymbol.isNotEmpty)
          _PlayerRow(gameState: gameState),

        const SizedBox(height: 12),

        // Messaggio turno / stato
        if (gameState.phase == GamePhase.playing) ...[
          _TurnIndicator(gameState: gameState),
        ] else if (statusMessage != null) ...[
          _InfoChip(message: statusMessage!),
        ],

        // Errore
        if (errorMessage != null) ...[
          const SizedBox(height: 10),
          _ErrorChip(
            message: errorMessage!,
            onDismiss: onDismissError,
          ),
        ],
      ],
    );
  }
}

class _PlayerRow extends StatelessWidget {
  final GameState gameState;
  const _PlayerRow({required this.gameState});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _PlayerChip(
          name: gameState.playerName,
          symbol: gameState.mySymbol,
          isActive:
              gameState.isMyTurn && gameState.phase == GamePhase.playing,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            'VS',
            style: TextStyle(
              color: Colors.white.withOpacity(0.4),
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ),
        _PlayerChip(
          name: gameState.opponentName ?? 'Avversario',
          symbol: gameState.mySymbol == 'X' ? 'O' : 'X',
          isActive:
              !gameState.isMyTurn && gameState.phase == GamePhase.playing,
        ),
      ],
    );
  }
}

class _PlayerChip extends StatelessWidget {
  final String name;
  final String symbol;
  final bool isActive;

  const _PlayerChip({
    required this.name,
    required this.symbol,
    required this.isActive,
  });

  Color get _symbolColor =>
      symbol == 'X' ? const Color(0xFFE94560) : const Color(0xFF00B4D8);

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: isActive
            ? _symbolColor.withOpacity(0.15)
            : const Color(0xFF16213E),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: isActive ? _symbolColor.withOpacity(0.6) : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            symbol,
            style: TextStyle(
              color: _symbolColor,
              fontWeight: FontWeight.w900,
              fontSize: 16,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            name,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}

class _TurnIndicator extends StatelessWidget {
  final GameState gameState;
  const _TurnIndicator({required this.gameState});

  @override
  Widget build(BuildContext context) {
    final isMyTurn = gameState.isMyTurn;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isMyTurn
              ? [const Color(0xFF533483), const Color(0xFF0F3460)]
              : [const Color(0xFF1A1A2E), const Color(0xFF16213E)],
        ),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        isMyTurn ? '🎯  Tocca a te!' : '⏳  Aspetta il tuo turno…',
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
          fontSize: 15,
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final String message;
  const _InfoChip({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.07),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        message,
        style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 14),
        textAlign: TextAlign.center,
      ),
    );
  }
}

class _ErrorChip extends StatelessWidget {
  final String message;
  final VoidCallback onDismiss;

  const _ErrorChip({required this.message, required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.redAccent.withOpacity(0.15),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.redAccent.withOpacity(0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.warning_amber_rounded,
              color: Colors.redAccent, size: 16),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              message,
              style:
                  const TextStyle(color: Colors.redAccent, fontSize: 13),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: onDismiss,
            child: const Icon(Icons.close, color: Colors.redAccent, size: 16),
          ),
        ],
      ),
    );
  }
}