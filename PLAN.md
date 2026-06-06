# Voice-Checkers — Implementation Plan

> Status: **Draft for review**. Drop comments inline or reply with changes.
> Target platform: **Android** (Flutter project, structured to also run on web/iOS later).

---

## 1. Concept

An Android checkers (American draughts) game where **voice is a first-class input**:
you can speak your moves (speech-to-text) and the app announces the opponent's
moves aloud (text-to-speech), so the game can be played largely hands-free.
Tapping the board is always available as a fallback.

Inspired by:
- **[Verbal Chess](https://play.google.com/store/apps/details?id=com.conceptual.verbalchess&hl=en)** — every move and menu is voice-controllable; announces the opponent's moves so you never have to look at the screen. Accessibility-first.
- **[Chess H5: Talk & Voice control](https://play.google.com/store/apps/details?id=com.game.hands.h5_chess&hl=en)** — move pieces with spoken commands/phrases (English only).

## 2. Decisions (confirmed)

| Topic | Decision |
|---|---|
| Voice | **Core**: speak moves (STT) + announce moves/turns (TTS). Tap is fallback. **Coordinate notation only** (e.g. "C3 to D4", NATO phonetic). |
| 1v1 Human | **Online multiplayer** — but **deferred to a follow-up release**. v1 ships offline (CPU + local). |
| 1v1 CPU | Offline, adjustable AI. |
| Rules | **American 8×8 standard**: 12 pieces each, men move/capture diagonally forward, kings any diagonal one square, **captures mandatory**, multi-jumps required. Any legal capture allowed (**no** "maximum capture" rule). |
| CPU strength | **Adjustable**: Easy / Medium / Hard. |
| Identity | Random generated display name, **editable on the first (Play) screen**. |
| Backend | **Supabase** (free tier) for the online follow-up. |
| Platform | Package `com.degreat.voicecheckers`, **minSdk 24**. No ads / accounts / monetization. |

## 3. First-screen / flow spec (from request)

- **Play screen is the launch screen.** Shows the player's random name (editable) and two mode buttons:
  - `1v1 CPU`
  - `1v1 Human`
- Both modes open a **Match screen** with the checkers board.
  - **Bottom**: your name. **Top**: enemy/CPU name.
  - An **audio icon next to the name whose turn it is** — animated while that side is "speaking" (TTS) or "listening" (STT).
- Standard checkers rules apply.

---

## 4. Tech stack & dependencies

Project rules prefer Flutter's **built-in** state management; we use **MVVM with
`ChangeNotifier` + manual constructor DI**, and `StreamBuilder` for live data.
Third-party packages below are introduced only where a built-in option does not
exist (voice, backend). Each is justified.

| Package | Purpose | Why |
|---|---|---|
| `speech_to_text` | Speech recognition (move dictation) | De-facto STT plugin; uses on-device Android recognizer, handles mic permission. No built-in equivalent. |
| `flutter_tts` | Text-to-speech (announce moves/turns) | Standard TTS plugin wrapping Android TTS engine. |
| `shared_preferences` | Persist the player profile (random/edited name) locally | Built-in needs for v1 offline; no backend required. |
| `supabase_flutter` *(Phase 4 only)* | Online multiplayer: anonymous identity, matchmaking, real-time game sync | **Free tier**. Postgres + **Realtime** (websocket subscriptions on row changes) for live sync; **anonymous sign-in** for a stable per-device id. Not added until the online follow-up. |
| `google_fonts` | Typography / theming | Per project visual-design rules. |
| `uuid` | Generate ids for matches/moves | Tiny, avoids hand-rolling. |
| `provider` *(optional)* | DI of ViewModels into the widget tree | Only if manual `InheritedWidget` wiring gets noisy; otherwise omitted. |

Dev: `flutter_test`, `package:checks`, `mocktail` (fakes/stubs preferred over mocks),
`build_runner` + `json_serializable` (model (de)serialization for Firestore docs).

> **Decision needed (see §13):** Firebase is the assumed backend. If you'd rather
> avoid Google/Firebase, the alternative is a small custom WebSocket server — more
> infra work. Plan currently assumes **Firebase**.

---

## 5. Architecture

Feature-based, layered per project rules (Presentation / Domain / Data / Core).
The **checkers engine and the voice subsystem are pure-Dart, platform-agnostic
domain code** — independently unit-testable (TDD), no Flutter or Firebase imports.

```
voice_checkers/
  lib/
    main.dart
    app.dart                      # MaterialApp.router, theme, providers
    core/
      theme/                      # ThemeData, ColorScheme.fromSeed, text theme
      routing/                    # go_router config
      utils/                      # result types, logging (dart:developer)
      di.dart                     # composition root (manual DI)
    features/
      play/                       # launch screen: name + mode select
        presentation/
        domain/                   # name generator, profile
        data/                     # profile persistence (shared_prefs/firestore)
      match/                      # the board / gameplay
        presentation/
          match_screen.dart
          widgets/                # board, square, piece, name_plate, audio_icon
        domain/
          checkers/               # PURE engine (board, rules, move-gen, apply)
          game_controller.dart    # ChangeNotifier ViewModel orchestrating a game
        data/
      cpu/                        # AI opponent
        domain/                   # minimax + evaluation + difficulty
      voice/                      # STT + TTS abstraction
        domain/                   # MoveSpeechParser (string -> Move), grammar
        data/                     # SpeechService (stt), AnnouncerService (tts)
      online/                     # multiplayer
        domain/                   # matchmaking + remote game contracts
        data/                     # Firestore repositories
  test/                           # mirrors lib/ ; engine + parser have heavy coverage
```

### State management
- One `GameController extends ChangeNotifier` per active match. It owns
  `GameState` and exposes intents: `selectSquare`, `submitMove(Move)`,
  `onSpeechResult(String)`. UI listens via `ListenableBuilder`.
- For **CPU mode**, `GameController` drives a local opponent via `CpuPlayer`.
- For **online mode**, `GameController` is fed by a Firestore stream and writes
  the local player's moves back. Same UI for both modes.

---

## 6. The checkers engine (pure domain) — `features/match/domain/checkers/`

Immutable data model; all rules pure functions → fully unit-testable.

```dart
enum PieceColor { red, black }          // red = bottom/player by convention
enum PieceKind  { man, king }
class Piece { final PieceColor color; final PieceKind kind; }

// 8x8; only 32 dark squares are playable. Internally index 0..63 or (row,col).
class Position { final int row; final int col; }     // 0..7
class Board    { /* immutable; Map<Position,Piece> or 64-slot list */ }

class Move {
  final Position from;
  final Position to;
  final List<Position> captured;   // empty for a simple step; 1+ for jumps
}

enum GameStatus { redToMove, blackToMove, redWins, blackWins, draw }
class GameState { final Board board; final GameStatus status; ... }
```

Rules implemented (American/English standard):
1. Men move one square diagonally **forward**; kings one square any diagonal.
2. Capture = jump over an adjacent enemy to the empty square beyond.
3. **Captures are mandatory.** If any capture exists, only capture moves are legal.
4. **Multi-jump**: after a jump, if the same piece can jump again it **must** continue.
5. Men capture forward only; kings capture any diagonal direction.
6. Promotion: a man reaching the far row becomes a king (ends the turn even mid-chain, per standard rule).
7. Win = opponent has no pieces or no legal moves. Draw by agreement / 40-move no-capture (configurable, simple version first).

Public API (the only thing UI/AI/voice depend on):
```dart
List<Move> legalMoves(GameState s);                 // honors mandatory capture
GameState  applyMove(GameState s, Move m);          // returns new state
GameStatus outcome(GameState s);
```

## 7. CPU AI — `features/cpu/domain/`

`CpuPlayer.chooseMove(GameState) -> Move`, built on the engine's `legalMoves`/`applyMove`.

- **Easy**: random legal move (still forced to capture when required).
- **Medium**: minimax depth ~4 with alpha-beta pruning.
- **Hard**: minimax depth ~7–8 with alpha-beta + move ordering.
- **Evaluation**: material (king > man), advancement/back-row control, mobility,
  center control. Tunable weights.
- Runs in an **isolate via `compute()`** so deep search never blocks the UI thread.

## 8. Voice subsystem — `features/voice/`

Two independent services behind interfaces (so they can be faked in tests):

- `AnnouncerService` (TTS, `flutter_tts`): speaks "Your turn", "Black moves C3 to D4",
  "King me", "Red wins". Queueing + interrupt handling.
- `SpeechService` (STT, `speech_to_text`): start/stop listening, emits recognized text.

**Move grammar** — `MoveSpeechParser` (pure Dart, heavily unit-tested). **Coordinate notation only:**
- *"C3 to D4"*, *"C three D four"*, *"charlie three delta four"* (NATO phonetic for robustness).
- Files a–h, ranks 1–8 (red is bottom, so a1 is bottom-left from the player's view).
- Normalizes homophones (to/two/too, for/four, ate/eight), strips filler words.
- Returns a candidate `Move`; `GameController` validates against `legalMoves`.
  - If illegal/ambiguous → `AnnouncerService` says why ("that piece can't move there", "you must capture").

**Audio icon states** (next to the active name plate):
- `idle` (other side's turn, not yet announced),
- `speaking` (TTS animating the announcement),
- `listening` (mic open, waveform animation),
- `error` (didn't catch that).

Mic permission requested on first voice use, with a graceful tap-only fallback if denied.

## 9. Online multiplayer — `features/online/` (Supabase, **follow-up release**)

> **Not in v1.** v1 ships offline (Phases 0–3). This section is the forward design
> so the offline architecture stays compatible (same `GameController`, serializable
> `GameState`).

- **Identity**: Supabase **anonymous sign-in** on first launch → stable user id.
  Random display name stored on the profile row; editable from the Play screen.
- **Matchmaking**: a `matchmaking_queue` table; first waiting player inserts a row,
  the next player claims it and a `matches` row is created. Simple lobby, no ELO at first.
- **Game sync**: a `matches` row holds serialized `GameState` + `turn` + both
  players' names. Each client:
  - subscribes via **Supabase Realtime** to that row → updates local `GameController`,
  - writes its own validated move back (trust-light: each client validates with the
    same pure engine; later a Postgres function / RLS policy can act as referee).
- **Disconnect / resign / rematch** handled via a `status` column.
- **Voice in online**: your STT produces a move locally → validated → written to
  Supabase; the remote move arrives via Realtime → announced via TTS with the
  audio icon on the **top** (enemy) name plate.

> **Row-Level Security** policies + a server-side move validator (Postgres function)
> are a hardening step within the online release, not the first online cut.

## 10. Screens & navigation (`go_router`)

- `/` **PlayScreen** — name (editable inline) + `1v1 CPU` / `1v1 Human`.
  - CPU tap → difficulty pick (Easy/Med/Hard) → `/match?mode=cpu&level=...`.
  - Human tap (**v1**): local pass-and-play on the same device → `/match?mode=local`
    (reuses the Phase 1 hot-seat board; labels/board orientation swap per turn).
  - Human tap (**online follow-up**): matchmaking sheet → `/match?mode=online&id=...`.
- `/match` **MatchScreen** — board, top name plate (enemy/CPU + audio icon),
  bottom name plate (you + audio icon), mic button, resign/menu.
- Result dialog → rematch / back to Play.

## 11. Theming & UX (per project visual rules)
- `ColorScheme.fromSeed` light + dark themes; `themeMode: system`.
- `google_fonts` text theme; clear name-plate typography.
- Board: classic 8×8, soft shadows; legal-move highlights on selection; capture
  animation. Accessibility: `Semantics` labels on squares/pieces, large-text safe,
  4.5:1 contrast — important given the accessibility lineage of the references.

## 12. Testing strategy (TDD — tests first, per repo rules)

Highest-value pure units (write tests before implementation):
- **Engine**: `legalMoves` (forced capture, multi-jump, promotion, edge squares),
  `applyMove`, `outcome`. Real board fixtures, not mocks.
- **MoveSpeechParser**: each grammar form, homophones, phonetic alphabet, garbage input.
- **CpuPlayer**: Easy returns a legal move; Medium/Hard prefer a winning capture in a contrived position; always obeys forced capture.
- **GameController** (ViewModel): turn transitions, illegal-move rejection, win detection.

Widget tests: board renders pieces from a `GameState`; tapping a piece highlights
legal targets; name plates show correct names and audio-icon state.

Boundaries faked/stubbed (never mock our own code): `SpeechService`,
`AnnouncerService`, Supabase repos, Auth. `package:checks` for assertions.

---

## 13. Phased delivery (atomic, layer-ordered)

Each phase is shippable/verifiable on its own. Within a phase, work bottom-up:
types → engine → logic → store → tests → UI → wiring.
**v1 = Phases 0–3 (offline). Phase 4 (online) is a follow-up release.**

**Phase 0 — Scaffold**
- `flutter create voice_checkers --org com.degreat`, `minSdk 24`, analysis_options,
  theme, go_router, folders, CI running `flutter test`.

**Phase 1 — Engine + local hot-seat board (no voice, no AI)**
- Pure engine + full test suite. Board UI + tap-to-move. Two humans, same device
  (this is also what `1v1 Human` runs in v1).
- *Verifiable: a complete legal game by tapping.*

**Phase 2 — CPU mode**
- `CpuPlayer` (Easy→Hard) in an isolate. Difficulty picker. Play screen + name
  generator/edit + local profile persistence (`shared_preferences`).
- *Verifiable: beat/lose to each difficulty.*

**Phase 3 — Voice (completes v1)**
- `AnnouncerService` (TTS) + audio-icon states first (output-only, lower risk).
- `SpeechService` (STT) + `MoveSpeechParser` (coordinates) + mic permission + tap fallback.
- *Verifiable: play a full CPU game by voice; opponent moves announced.*

**Phase 4 — Online multiplayer (follow-up release)**
- Supabase setup, anonymous auth, profile/name sync, matchmaking, match sync (Realtime),
  resign/rematch; upgrade the `1v1 Human` button from local to online.
- Then hardening: RLS policies + optional Postgres move-validator function.
- *Verifiable: two devices play a full game; voice works end-to-end.*

---

## 14. Resolved decisions & remaining risks

**Resolved:**
1. **Backend = Supabase** (free tier; Realtime + anonymous auth). ✅
2. **Voice notation = coordinates only** ("C3 to D4", NATO phonetic). ✅
3. **Online deferred** — v1 ships offline (Phases 0–3); online is a follow-up. ✅
4. **Forced capture = standard American** (any legal capture; no "maximum capture"). ✅
5. **Identity**: `com.degreat.voicecheckers`, `minSdk 24`. ✅
6. **No monetization / ads / accounts** for now. ✅

**Remaining risks to watch (no blocker):**
- STT accuracy for single-letter files ("B" vs "D" vs "P") — NATO phonetic input and
  a "say again" re-prompt mitigate this; tap fallback always available.
- On-device Android speech recognition availability varies by device/locale (English only).
- TTS/STT can conflict if mic opens before an announcement finishes — serialize via the
  audio-icon state machine (never `listening` while `speaking`).
