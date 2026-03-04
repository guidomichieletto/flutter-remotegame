# remotegame

## Panoramica
- Questo è un progetto client/server per un gioco remoto.
- Scopo: il server Dart gestisce partite e giocatori; il client Flutter è l'interfaccia utente.

## Struttura del repository
- Server: `server/` — entrypoint `server/bin/remotegame_server.dart`.
- Client: `client/` — app Flutter, `client/lib/main.dart`.
- Documentazione protocollo: `tcp-protocol.md` e `doc/TCP_PROTOCOL.md`.

## Come funziona
- Il server accetta connessioni TCP, gestisce il matchmaking e lo stato delle partite.
- Il client si connette al server, invia input giocatore e riceve aggiornamenti di stato.
- Il protocollo di rete è descritto in `tcp-protocol.md`.

## Prerequisiti
- Flutter SDK (per il client) e Dart SDK (per il server).
- Android SDK / Xcode se si vuole compilare per mobile.

## Eseguire il server (sviluppo)
Apri una shell nella cartella `server` e poi:

```bash
dart pub get
dart run bin/remotegame_server.dart
```

Se preferisci usare Flutter SDK per eseguire il server:

```bash
flutter pub get
flutter pub run bin/remotegame_server.dart
```

Controlla `server/bin/remotegame_server.dart` per porta e opzioni.

## Eseguire il client (sviluppo)
Apri una shell nella cartella `client` e poi:

```bash
flutter pub get
flutter run
```

Per eseguire su piattaforme specifiche usare `-d` (es. `-d windows`, `-d android`).
Per build release: `flutter build apk` o `flutter build windows` ecc.

## Test
- Server: dalla cartella `server` esegui `dart test` (o `flutter test`).
- Client: esegui `flutter test` nella cartella `client` per test widget.

## Configurazioni utili
- Porta/host: modificare le costanti o gli argomenti in `server/bin/remotegame_server.dart`.
- `local.properties` (Android) viene generato dal sistema di build.
- Log: il server stampa su stdout; usare eventuali flag `--verbose` implementati.

## Link rapidi
- Entrypoint server: [server/bin/remotegame_server.dart](server/bin/remotegame_server.dart)
- Client main: [client/lib/main.dart](client/lib/main.dart)
- Protocollo TCP: [tcp-protocol.md](tcp-protocol.md) e [doc/TCP_PROTOCOL.md](doc/TCP_PROTOCOL.md)
- Test server: [server/test/remotegame_server_test.dart](server/test/remotegame_server_test.dart)

---
Se vuoi, posso aggiungere istruzioni per la configurazione avanzata, esempi di payload del protocollo, o committare questo aggiornamento al repository.
