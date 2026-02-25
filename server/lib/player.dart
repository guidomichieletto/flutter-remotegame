import 'dart:convert';
import 'dart:io';

class Player {
  final String id;
  String name;
  final Socket socket;
  String? symbol;
  Player(this.id, this.name, this.socket);

  void send(Map msg) {
    try {
      socket.write(jsonEncode(msg));
      socket.write('\n');
    } catch (e) {
      // ignore send errors
    }
  }

  Future close() async {
    try {
      await socket.close();
    } catch (e) {}
  }
}