import 'dart:io';

import 'package:remotegame_server/remotegame_server.dart';

Future<void> main(List<String> arguments) async {
  final port = (arguments.isNotEmpty) ? int.tryParse(arguments[0]) ?? 4040 : 4040;
  final server = TcpGameServer();
  await server.start(port: port, address: InternetAddress.anyIPv4);
}
