Protocollo TCP per RemoteGame (TicTacToe)

Descrizione generale
- Connessione: i client (due giocatori) si connettono ad un server TCP condiviso.
- Formato messaggi: JSON testuale, un messaggio per riga (newline \n terminatore). Il server deve processare ogni riga come un JSON indipendente.
- Uso: l'app Flutter invia/ricava messaggi JSON. Il server coordina l'assegnazione di simboli e il forwarding dei messaggi di gioco.

Tipi messaggi (dal client -> server)

1) join
- Scopo: richiedere di entrare in partita (o in coda)
- Esempio inviato dal client:
  {"type":"join", "name":"Alice"}
- Note: il server risponderà con un messaggio `assign` quando assegna simbolo/ruolo.

2) move
- Scopo: comunicare una mossa effettuata dal client
- Esempio:
  {"type":"move", "index":4}
- Dove `index` è un intero 0..8 (posizione nella griglia, ordine riga-major)
- Il server deve validare che sia il turno del mittente e che la cella sia libera, applicare la mossa al game-state e poi notificare gli altri client.

3) ping / keepalive (opzionale)
- Scopo: mantenere viva la connessione / verificare latenza
- Esempio:
  {"type":"ping", "ts":1670000000}
- Il server può rispondere con `pong` o ignorare.


Tipi messaggi (dal server -> client)

1) assign
- Scopo: indicare simbolo assegnato e chi inizia
- Esempio:
  {"type":"assign", "symbol":"X", "firstTurn":true}
- `symbol`: "X" o "O"
- `firstTurn`: true se il client deve iniziare

2) start
- Scopo: (opzionale) inviare stato iniziale della partita
- Esempio:
  {"type":"start", "board":["","","","","","","","",""], "first":"X"}

3) move
- Scopo: notificare che una mossa è stata applicata
- Esempio:
  {"type":"move", "index":4, "symbol":"O"}
- Il server invia questo messaggio a entrambi i client (o almeno all'avversario), così l'interfaccia aggiorna la cella.

4) update
- Scopo: sincronizzare lo stato della board e indicare il prossimo turno
- Esempio:
  {"type":"update", "board":["X","","","","O","","","",""], "next":"X"}
- Utile in caso di riasincronizzazione o dopo una mossa validata.

5) result
- Scopo: segnalare il risultato della partita
- Esempio vittoria:
  {"type":"result", "winner":"X", "board":[...], "winningLine":[0,1,2]}
- Esempio pareggio:
  {"type":"result", "winner":"draw", "board":[...]} 

6) error
- Scopo: comunicare problemi (mossa non valida, sessione non trovata, ecc.)
- Esempio:
  {"type":"error", "message":"Not your turn"}

7) pong (opzionale)
- Risposta a `ping`:
  {"type":"pong","ts":1670000001}


Flusso consigliato (server-side)
1. Client A si connette e invia `join` con nome.
2. Server mette in coda i client; quando ci sono due client disponibili, crea una nuova partita e assegna simboli (es. A->X, B->O) e decide chi inizia.
3. Server manda `assign` a ciascun client con il relativo `symbol` e `firstTurn`.
4. Server può inviare anche `start` con la board vuota.
5. Quando riceve `move` da un client, valida che sia il suo turno e che la cella sia libera.
   - Se valida: aggiorna lo stato della partita internamente, e invia `move` e/o `update` a entrambi i client.
   - Se la mossa termina la partita, invia `result` a entrambi con `winner` o `draw`.
   - Se non valida: invia `error` al mittente.
6. Gestire disconnessioni: se un client si disconnette, notificare l'altro con `error` o messaggio di abbandono; eventualmente chiudere la partita.

Requisiti implementativi per il server
- Supportare connessioni TCP raw (newline-delimited JSON). Ogni messaggio termina con '\n'.
- Gestire più partite contemporanee (matchmaking o associazione manuale)
- Validare sempre le mosse (turno e cella libera)
- Tenere lo stato di gioco per partita (board, turn, players, scores se desiderato)
- Ridurre la latenza: inviare aggiornamenti brevi (preferibilmente messaggi `move` e `update`)

Esempio minimo server (concetti)
- Parse ogni riga come JSON
- Map client -> partita
- Quando entrano due client, creare partita e inviare `assign` a ciascuno
- Al ricevere `move`, validare, aggiornare e inviare `move` e `result` quando necessario

Note di debug
- Verificare che i messaggi siano effettivamente newline-terminated; il client Flutter manda JSON + "\n".
- Il client mostra l'interfaccia anche in modalità offline (partita locale) se non connesso.

Fine documento
