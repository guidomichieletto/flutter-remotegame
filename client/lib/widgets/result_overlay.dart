import 'package:flutter/material.dart';

import '../models/game_state.dart';

class ResultOverlay extends StatefulWidget {
  final GameState gameState;
  final VoidCallback onDisconnect;

  const ResultOverlay({
    super.key,
    required this.gameState,
    required this.onDisconnect,
  });

  @override
  State<ResultOverlay> createState() => _ResultOverlayState();
}

class _ResultOverlayState extends State<ResultOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnim;
  late Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fadeAnim = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _scaleAnim = Tween(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  _ResultInfo get _info {
    final winner = widget.gameState.winner;
    final isMe = winner == widget.gameState.mySymbol;
    final isDraw = winner == 'draw';

    if (isDraw) {
      return _ResultInfo(
        emoji: '🤝',
        title: 'Pareggio!',
        subtitle: 'Bella partita!',
        gradient: [const Color(0xFF0F3460), const Color(0xFF16213E)],
      );
    } else if (isMe) {
      return _ResultInfo(
        emoji: '🏆',
        title: 'Hai vinto!',
        subtitle: 'Ottima giocata!',
        gradient: [const Color(0xFF533483), const Color(0xFF0F3460)],
      );
    } else {
      return _ResultInfo(
        emoji: '😔',
        title: 'Hai perso',
        subtitle: 'Ci riproverai la prossima volta.',
        gradient: [const Color(0xFF1A1A2E), const Color(0xFF16213E)],
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final info = _info;

    return FadeTransition(
      opacity: _fadeAnim,
      child: Container(
        color: Colors.black.withOpacity(0.7),
        child: Center(
          child: ScaleTransition(
            scale: _scaleAnim,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 40),
              padding: const EdgeInsets.all(36),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: info.gradient,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.5),
                    blurRadius: 32,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(info.emoji, style: const TextStyle(fontSize: 64)),
                  const SizedBox(height: 16),
                  Text(
                    info.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    info.subtitle,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: 15,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: widget.onDisconnect,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white.withOpacity(0.15),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(
                            color: Colors.white.withOpacity(0.3),
                          ),
                        ),
                      ),
                      child: const Text(
                        'Torna al menu',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ResultInfo {
  final String emoji;
  final String title;
  final String subtitle;
  final List<Color> gradient;

  const _ResultInfo({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.gradient,
  });
}