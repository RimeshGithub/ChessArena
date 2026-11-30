# ChessArena

Flutter rebuild of the Next.js **Online Chess** game — realtime multiplayer
chess for **Android** and **Windows desktop**, backed by **Firebase Cloud
Firestore**.

## Features (carried over from the web app)

- Name-only entry (no accounts); name is remembered on the device
- Home screen with separate buttons for Online Multiplayer, Local Multiplayer, Wi-Fi / Hotspot Multiplayer and Play vs Computer
- Online Multiplayer: **Quick Start** (matchmaking queue) and **Private Game** (shareable Game ID)
- Realtime sync through Firestore snapshot listeners (no polling)
- Full move validation: all piece moves, pawn double-step, can't leave your king in check, check / checkmate / stalemate detection, pawn promotion (choose Queen, Rook, Bishop or Knight)
- Board flips for Black; selected square, legal-move dots, capture rings
- Quit-with-confirmation (forfeit), disconnect forfeit on window/app close, results banners, finished games cleaned up from the database

### New in the Flutter version

Staunton-style pieces (the `staunty` set) and the board are rendered by the
[`chessground`](https://pub.dev/packages/chessground) package, with animated
moves and both tap-to-move and drag-and-drop. Swap the set in
`lib/theme/board_theme.dart`.

Last-move and king-in-check highlighting, captured pieces, a live move
history, board coordinates, animated turn indicator, responsive layouts
(two-pane desktop / single-column phone), and atomic moves (a Firestore
transaction rejects a move if the turn already changed).

> Rules note: like the original, castling and en passant are **not**
> implemented, and pawns promote to a piece of your choice (the computer always picks a queen).

### Online Multiplayer

Both options first open a time-control menu (the same one Local Multiplayer
uses), then a waiting screen.

- **Quick Start** — creates a room in the matchmaking queue and searches for
  another player who picked the *same time control*. When two players search at
  once, the newer room folds into the older one in a single Firestore
  transaction, so both always land in the same game. Rooms whose owner stopped
  sending heartbeats (app killed) are ignored. Cancelling deletes the room.
- **Private Game** — **Create Private Room** generates a unique 6-character
  Game ID (no 0/O/1/I), shown with **Copy ID** and **Share** buttons. Anyone
  who enters that exact ID under **Join with a Game ID** takes the Black seat.
  Private rooms never appear in the quick queue, and there is no public list of
  games. Both players need different display names.

Every multiplayer game (local, quick-start and private, custom boards included) begins with a countdown (**3 seconds** in Local Multiplayer, **5 seconds** online): moves are blocked and clocks stay stopped until it ends, and Restart in Local Multiplayer counts down again. Play vs Computer is unaffected. Online, each player counts down on their own screen from the moment the game is live, so the two may differ by a fraction of a second.

Quick Start adds `queue_key` and `heartbeat_at` to the game document, and
private rooms set `is_private`; the existing `firestore.rules` already allow
this. Sharing uses the `share_plus` package (run `flutter pub get`); where a
platform has no share sheet the invite text is copied instead.

### Custom Board Mode

The home screen's **Custom Board Mode** opens your saved boards.

- **Editor** — **Create New Board** starts from an empty board. Pick a White or
  Black piece (King, Queen, Rook, Bishop, Knight, Pawn) and tap squares to
  place it; tap a piece again, or use the **Eraser**, to remove it. Any number
  of pieces is allowed, but a second King of the same colour *moves* the first
  so there is always at most one per side. **Clear Board** and **Standard**
  (the normal starting position) ask before replacing a non-empty board.
- **Validation** — shown live and again on **Save**; offending squares turn
  red and every problem is listed. A board must have exactly one White and one
  Black King, no pawns on the first/last rank, Black not in check (White moves
  first, so kings can't touch either), White not already mated or stalemated,
  and enough material to win. Names are required, at most 24 characters and
  unique.
- **Saved boards** — stored on the device (`shared_preferences`); each can be
  **played**, **edited** or **deleted**.
- **Playing** — **Local Multiplayer** (pass and play, with the usual time
  control menu; Restart returns to the custom position), **Private Online
  Multiplayer** (time control menu, then a Game ID to share) or
  **Wi-Fi / Hotspot Multiplayer** (no internet: **Host with this Board** opens
  a room on the local network; the friend uses **Join a Game** and the board
  is sent to them in the `welcome` message — `board` + `cname` — so nothing has
  to be saved on their device. The room list shows the board's name). The friend joins
  from Online Multiplayer → Private Game → Join with a Game ID; the board
  travels in the game document (`board_state`, plus `initial_board` and
  `custom_name`), so nothing has to be saved on their device. Captured-piece
  trays are measured against the custom starting position.

### Play vs Computer (offline)

The home screen has **Play vs Computer** and **Local Multiplayer** buttons (also reachable before Firebase is
configured), neither of which needs internet. **Play vs Computer**: Choose White or Black and a difficulty — Novice, Easy, Medium,
Hard or Expert — and play a local game that needs no account, server or
internet. The computer replies automatically while a "thinking" indicator
shows. Undo takes back your last move (and the computer's reply), Restart
replays with the same settings, and New game returns to the setup screen.
Checkmate, stalemate and the automatic draws (insufficient material, threefold
repetition, fifty-move rule) are detected.

The engine is a single pure-Dart alpha-beta searcher (`lib/ai/`) that runs in
a background isolate, so Android and Windows behave identically and the UI
never freezes. It uses the same rules as multiplayer. Difficulty is search
depth, a thinking-time cap, and a deliberate mistake margin.

### Local Multiplayer (one device)

**Local Multiplayer** lets two people share one phone, tablet or PC. After every
move the board turns around (a spin about the screen's z axis, with the
orientation swapped at the midpoint while the board has shrunk to a point) so the player to move always has their pieces at the bottom; pieces,
highlights, coordinates and the captured-pieces bars all turn together. A large
banner shows whose move it is (and "Check!"). The board is locked while it
turns. **Auto-rotate** can be switched off (it's remembered) and **Flip**
turns the board by hand. Undo, Restart, move history and all rules —
checkmate, stalemate, and the automatic draws — work as in the other modes.
With the system's "reduce motion" setting on, the board swaps without animating.

### Wi-Fi / Hotspot Multiplayer (two devices, no internet)

**Wi-Fi / Hotspot Multiplayer** lets two people play on *different* devices
(Android ↔ Android, Android ↔ Windows, Windows ↔ Windows) with **no internet and
no server**: both devices only need to be on the same Wi-Fi network, or one can
create a phone hotspot (Windows: *Settings → Network → Mobile hotspot*) and the
other joins it. It is also reachable before Firebase is configured.

- **Host a Game** — pick your side (White / Black / Random) and a time control,
  then *Open Room*. The room is announced to the network under your name.
- **Join a Game** — lists every waiting game on the network, with the host's
  name, time control and the side you would play; tap one to join. The list is
  live (rooms appear and disappear as hosts open and leave).
- **Can't see the game?** Some networks block broadcasts. The host's waiting
  screen shows its IP address; the joiner opens *Join by IP address* and types it.
- Moves, turns, clocks, resignations and results stay in sync in real time. Your
  own move shows instantly; the host (the referee) confirms it. The host also owns
  the clocks and rules on a flag fall. If the two devices ever disagree, the
  host's game replaces the guest's.
- **Drop-outs:** if the connection goes quiet (a heartbeat notices within ~7 s) the
  game freezes with the clocks paused and the guest retries automatically for
  **30 seconds**. If it gets back, play resumes exactly where it stopped. If not,
  the player who stayed wins. Pressing *Leave* is an immediate forfeit; leaving
  before the first move just reopens the host's room for someone else.

How it works: the host sends a small UDP broadcast every second (port `45871`)
so other devices can list the room; the game itself is one TCP connection (port
`45872`, or a free port if that is taken — the beacon says which) carrying one JSON
message per line. It uses only Dart's built-in `dart:io` sockets, so there is no
extra package and nothing leaves your local network.

Notes:

- **Windows:** the first time you host, Windows Firewall asks whether to allow
  ChessArena on private networks — choose *Allow*, or other devices can't connect.
- **Android:** the `INTERNET` permission is what lets an app use sockets, even
  on a local network, and `setup.sh` / `setup.ps1` add it. Apps that **target
  Android 17 (API 37) or newer** additionally need the `ACCESS_LOCAL_NETWORK`
  permission *granted at runtime*, otherwise Android blocks all local-network
  traffic. The setup scripts declare it, but this app does not yet show the
  runtime prompt. If Wi-Fi play fails on an Android 17+ device, build with
  `targetSdk = 36` (in `android/app/build.gradle.kts`) or grant *Nearby devices*
  to the app in system settings. Apps targeting 36 or lower are unaffected.
- **Android, Wi-Fi without internet:** if a phone has mobile data on and the Wi-Fi
  network has no internet, Android may send traffic over mobile data instead of
  the Wi-Fi. Turn mobile data off on that phone (a hotspot that shares the host
  phone's data is fine).
- Only a standard starting position is supported in this mode (no custom boards
  yet), and there are no draw offers or rematch button — leave and host again.

**Swapping the engine:** everything outside `lib/ai/` talks to the
`ChessAiEngine` interface (`lib/ai/ai_engine.dart`). Implement it (for example
a Stockfish wrapper) and change the default in `lib/ai/ai_service.dart`; the
board, rules, offline controller and multiplayer code don't change.

### Game Review (post-game analysis)

Every finished game — against the computer, pass-and-play, Wi-Fi/hotspot or
online — shows a **Game review** button under the result banner. It analyses
every move with the built-in engine and opens a review screen:

- **Move classes** with Chess.com-style badges beside every move (in the review
  and, afterwards, in the in-game move list): Brilliant `!!`, Great `!`, Best,
  Excellent, Good, Inaccuracy `?!`, Mistake `?`, Blunder `??` and Miss.
- **Accuracy** for White and Black (0–100 %), average centipawn loss, and a
  table counting each class per player.
- **Move-by-move evaluation:** eval bar and board that step through the game
  (buttons, tapping a move, tapping/dragging the graph, or ← → keys on desktop),
  an evaluation graph with the notable moves marked, and the engine's preferred
  move drawn as an arrow.
- **Missed opportunities:** every miss, mistake and blunder with what was
  missed ("Missed a forced mate in 2 — Qxh7+ was best"); tap one to jump to it.
- **Depth:** Quick (4), Standard (6, default) or Deep (8) plies. The search is
  bounded by depth and node count, never by the clock, so the same game gives
  the same review on every device. Positions are shared out between background
  isolates, so the UI stays smooth.

How a move is judged: the engine scores the position before the move (best
move), and the move that was actually played, **searched to the same depth**.
Scores become *win chances* (so +1.0 matters more in a level game than at
+9.0), and the drop in win chance — "expected points lost" — decides the class:

| Class | Rule (expected points lost unless noted) |
| --- | --- |
| Best / Excellent / Good | engine's best (or ≈0) / < 0.02 / < 0.05 |
| Inaccuracy / Mistake / Blunder | < 0.10 / < 0.20 / ≥ 0.20 |
| Great | essentially best **and** the runner-up is ≥ 0.15 worse (an only move); not a recapture, a free capture or a mating blow |
| Brilliant | best or within 0.02, gives up ≥ 150 cp of material after the obvious exchanges (a real sacrifice), still ≥ 45 % afterwards, and you were not already winning |
| Miss | lost ≥ 0.10 (or missed a forced mate) while the best move was clearly winning (≥ 70 %) and you are still roughly level or better; if the game is thrown away it is a Blunder instead |

Accuracy uses the published Lichess win-chance and accuracy formulas (the
volatility-weighted mean and harmonic mean of the move accuracies). Chess.com's
own CAPS system is proprietary, so percentages will not match theirs exactly.
All thresholds live in `lib/analysis/move_classifier.dart`.

Limits: the review is only as good as the built-in engine (a shallow
material-and-position evaluator, not Stockfish — implement the same
`analyzePosition` contract to swap it), there is no opening-book class, and
under-promotions are scored as queen promotions. Online games can only be
reviewed while their move list is still available (it is deleted when the
players leave).

### Game History

The **history** button on the main menu (next to the sound and theme buttons)
lists every finished game saved on this device: opponent, mode (vs Computer,
Pass & play, Hotspot, Online), number of moves, date and result (Won / Lost /
Draw). From there you can:

- **Review** any game (opens the Game Review above; once reviewed, the
  accuracy of both players is shown on the card);
- **Delete** one game, or **Delete all** — both ask for confirmation.

Games are saved automatically the moment they end (checkmate, draw, clock,
resignation, or the opponent leaving), exactly once; if a finished game is
undone or resumed it is taken out of the history again. A Hotspot game that
ends because the connection dropped is not saved. History lives in
SharedPreferences (`game_history_v1`) and keeps the latest 100 games. Online
games are saved on this device when they finish, so they can be reviewed even
after the server deletes them.

## 1. Firebase project

1. Create a project at <https://console.firebase.google.com>.
2. **Build → Firestore Database → Create database** (production mode is fine).
3. **Firestore → Rules**: paste the contents of `firestore.rules` and publish.
   (Like the original app there is no sign-in, so the rules are open apart
   from basic validation — fine for friends/testing, tighten before wider use.
   Adding Firebase Anonymous Auth is the natural next step.)

No indexes are required.

## 2. Build setup

Requires **Flutter 3.29+** (Dart 3.7+, needed by `chessground`):

```bash
# macOS/Linux shell or Git Bash         # Windows PowerShell
./setup.sh                              ./setup.ps1
```

This runs `flutter create` for Android + Windows, adds the Android `INTERNET`
permission, raises `minSdk` to 23 (Firebase), names the app ChessArena and
generates launcher icons. Then connect Firebase:

```bash
dart pub global activate flutterfire_cli
flutterfire configure --platforms=android,windows
```

That generates the real `lib/firebase_options.dart` (the checked-in one is a
placeholder — until it's replaced the app shows a setup screen) and, for
Android, `google-services.json` and the Gradle plugin entries.

## 3. Run

```bash
flutter run -d windows
flutter run -d <android-device-id>
flutter test
```

Windows notes: enable **Developer Mode** (Settings → For developers) for plugin
symlinks, install Visual Studio with the "Desktop development with C++"
workload, and expect the **first Windows build to be slow** (it downloads the
Firebase C++ SDK). Keep the project path short.

Release builds: `flutter build windows` / `flutter build apk --release`.

## Timed games

Every game mode can be played **untimed** (classical, the default) or with a
clock. Pick a time control when creating an online game or starting a local
two-player game:

| Category | Presets            |
|----------|--------------------|
| Bullet   | 1+0, 2+1           |
| Blitz    | 3+0, 5+0           |
| Rapid    | 10+0, 15+10        |
| Custom   | 1–180 min, 0–60 s increment |

"5+3" means 5 minutes each plus 3 seconds added after every move you complete
(Fischer increment). The side to move's clock counts down, the clocks swap the
moment a legal move is made, and a player who reaches zero loses on time. If
the opponent could never checkmate (bare king, or king + one minor piece) the
game is a draw instead, as in FIDE rules.

**Online sync.** Firestore stores each side's time *as of the last move*.
Every client anchors a local monotonic clock to those values when a move
arrives, so the countdown costs no writes. The mover reports their own
remaining time (increment included) together with the move, in the same
transaction. Either player's client may claim a flag fall; `flagTimeout` is a
transaction guarded on the game being active, the flagged side being on move
and the move counter (`ply`) matching, so exactly one claim wins and a move
that lands first beats a late claim. Clocks start when the opponent joins.
Network latency (typically tens of ms per move) is not compensated for.

**Interruptions.**
- *Online:* clocks can't be paused (that would be unfair to the opponent).
  Backgrounding the app doesn't stop them; on return the app re-checks the
  flag. If a claim fails because you're offline it retries every few seconds.
  Quitting still forfeits as before.
- *Local pass-and-play:* there's a Pause/Resume button, clocks stop while a
  confirm dialog (Leave/Restart) is open, and they stop automatically when the
  app is sent to the background or minimised — staying paused until someone
  taps Resume. Undo restores the clocks to just before the undone move (time
  already spent thinking is not refunded) and reopens a game that ended on time.

Vs-Computer games remain untimed.

> After pulling this change, redeploy the rules:
> `firebase deploy --only firestore:rules`

## Data model

```
games/{gameId}
  white_player_name, black_player_name, current_turn,
  board_state  (64 strings, a8 first: '' empty, 'wP' 'bK' ...),
  game_status  (waiting|active|checkmate|stalemate|draw|resigned|timeout),
  winner, quit_by, created_at, updated_at,
  time_initial_ms, time_increment_ms   (both null = untimed classical game),
  white_time_ms, black_time_ms         (time left as of the last move),
  ply, turn_started_at, end_reason
games/{gameId}/moves/{moveId}
  player_name, from_square, to_square, piece, captured_piece,
  is_check, is_checkmate, created_at
```

`board_state` is a flat list because Firestore forbids nested arrays. This data
is **not** compatible with the old Supabase/Next.js client.

## Layout

```
lib/
  chess/      rules engine (pure Dart): models, move validation, notation,
              time controls, chess clock, timeout rules
  ai/         computer opponent: engine interface, minimax engine, service
              (also `analyzePosition`, the single-position search the game
              review uses)
  analysis/   game review (pure Dart): move classes, win-chance/accuracy maths,
              classifier, SAN, background analysis job, result cache
  offline/    local game rules (draws, undo), vs-Computer + two-player controllers
  lan/        Wi-Fi / hotspot play (pure Dart, dart:io only): wire protocol, TCP
              connection with heartbeat, UDP room discovery, host/guest session
  services/   Firestore repository, local name store, data models, saved game
              history
  screens/    name entry, lobby, game
  widgets/    board, pieces, player bars, status card, move history
  theme/      colors + Material 3 theme
firestore.rules, firebase.json
```
