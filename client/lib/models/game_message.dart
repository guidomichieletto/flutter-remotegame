/// Rappresenta un messaggio scambiato col server TCP.
class GameMessage {
  final String type;
  final Map<String, dynamic> data;

  const GameMessage({required this.type, required this.data});

  factory GameMessage.fromJson(Map<String, dynamic> json) {
    return GameMessage(
      type: json['type'] as String,
      data: json,
    );
  }

  Map<String, dynamic> toJson() => data;
}
