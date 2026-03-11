import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/game_state.dart';
import '../providers/game_provider.dart';
import '../widgets/game_board.dart';
import '../widgets/game_status_bar.dart';
import '../widgets/result_overlay.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  @override
  void initState() {
    super.initState();
    // Ascolta cambiamenti per gestire disconnessione
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<GameProvider>().addListener(_onProviderChange);
    });
  }

  void _onProviderChange() {
    final provider = context.read<GameProvider>();
    if (provider.connectionStatus == ConnectionStatus.disconnected && mounted) {
      Navigator.of(context).popUntil((r) => r.isFirst);
    }
  }

  @override
  void dispose() {
    context.read<GameProvider>().removeListener(_onProviderChange);
    super.dispose();
  }

  Future<bool> _onWillPop() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF16213E),
        title: const Text('Abbandona partita',
            style: TextStyle(color: Colors.white)),
        content: const Text('Vuoi disconnetterti e tornare al menu?',
            style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child:
                const Text('Annulla', style: TextStyle(color: Colors.white54)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Esci',
                style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await context.read<GameProvider>().disconnect();
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        backgroundColor: const Color(0xFF1A1A2E),
        appBar: AppBar(
          backgroundColor: const Color(0xFF16213E),
          elevation: 0,
          title: const Text(
            'Tris Remoto',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
            ),
          ),
          centerTitle: true,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios, color: Colors.white70),
            onPressed: () async {
              if (await _onWillPop()) Navigator.of(context).pop();
            },
          ),
        ),
        body: Consumer<GameProvider>(
          builder: (context, provider, _) {
            final gs = provider.gameState;

            if (gs == null) {
              return const Center(
                child: CircularProgressIndicator(color: Colors.white54),
              );
            }

            return Stack(
              children: [
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 16),
                    child: Column(
                      children: [
                        // Barra stato / info
                        GameStatusBar(
                          gameState: gs,
                          statusMessage: provider.statusMessage,
                          errorMessage: provider.errorMessage,
                          onDismissError: provider.clearError,
                        ),
                        const SizedBox(height: 32),

                        // Griglia di gioco
                        Expanded(
                          child: Center(
                            child: AspectRatio(
                              aspectRatio: 1,
                              child: gs.phase == GamePhase.waiting
                                  ? const _WaitingPlaceholder()
                                  : GameBoard(
                                      gameState: gs,
                                      onCellTap: provider.makeMove,
                                    ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),

                // Overlay risultato finale
                if (gs.phase == GamePhase.finished)
                  ResultOverlay(
                    gameState: gs,
                    onDisconnect: () async {
                      await provider.disconnect();
                    },
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _WaitingPlaceholder extends StatelessWidget {
  const _WaitingPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF16213E),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(
            color: Color(0xFF533483),
            strokeWidth: 3,
          ),
          const SizedBox(height: 24),
          Text(
            'In attesa di un\navversario…',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withOpacity(0.6),
              fontSize: 18,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}