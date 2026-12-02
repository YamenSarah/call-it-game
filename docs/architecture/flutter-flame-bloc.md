# Flutter, Flame and bloc

Status: accepted, Dec 2, 2026.

## Decision

Use bloc for all game state, and share one bloc between the Flutter widgets and the Flame scene.
Flame components only draw state and send events; they never hold game rules. The server is the
only judge of answers and scores.

```
 Server (judge)  <--HTTP-->  CaseRepository
                                  |
                              CaseBloc  ------------------------------+
                          /       |       \                           |
              CardHand  FindingsPanel  CallBox      (Flutter widgets) |
                                                                       |
     BedsideGame (FlameGame) -> FlameBlocProvider.value(CaseBloc) -> Patient
                                                  (FlameBlocListenable, renders mood)
```

## Why

Call It is a card-and-text game with a small animated scene, not a physics game. Nearly all the
state (tokens, hearts, flipped cards, verdicts, debrief) drives Flutter UI, and the scene only
reacts to it (the patient talks, worries, relaxes). One bloc keeps a single source of truth, and
the Flutter half of the screen stays fully testable with `bloc_test` and widget tests.

`flame_bloc` is the official bridge and it stays small: `FlameBlocProvider.value` hands an
existing bloc into the component tree, and `FlameBlocListenable` gives a component
`listenWhen`/`onNewState`. We checked the alternative of letting the FlameGame own the state and
exposing it to Flutter through overlays; it puts rules inside the render loop and makes widget
tests depend on a running game, so we did not take it.

Per-frame motion can live in Flame components, and the office does this: `OfficeCubit` only
says which opening scene to play and whether the room is in its intro or idling (the Flutter
banner and Skip button read the same state), while `SceneDirector` and `OfficeCharacter` own
where everyone stands and walks. Anything that affects the score or what the player is allowed
to do still goes through a bloc and the server.

## Rules

1. One bloc per feature (`CaseBloc` for the daily case). Create it above both halves of the
   screen with `BlocProvider`, and pass it into the game with `FlameBlocProvider.value`. Never let
   Flame create or close a bloc that Flutter also reads.
2. Flame components mix in `FlameBlocListenable<B, S>` (or `FlameBlocReader` to send events).
   Filter with `listenWhen` on the fields the component draws, update fields in `onNewState`, and
   draw in `render`.
3. No rules in components: no token counting, scoring, answer checking or timers that change the
   outcome. If a component needs to cause a change, it adds an event to the bloc.
4. The game takes its dependencies in the constructor (`BedsideGame(caseBloc: ...)`), so tests can
   pass a `MockBloc`.
5. Keep allocations out of `update` and `render`: store `Paint`, `Vector2` and `Rect` objects in
   fields and mutate them.

## Testing

- Bloc logic: `blocTest` in `test/<feature>/*_bloc_test.dart`, with a fake repository.
- Widgets: `testWidgets` with a real bloc and a fake repository. Create the bloc inside the test
  body, not in `setUp`, or its stream runs outside the test's fake-async zone and the UI never
  updates.
- Flame components: `testWithGame` from `flame_test`, a `MockBloc` with `whenListen`, then
  `await game.ready()` and assert on component fields (see `test/bedside/patient_test.dart`).
- Layout: goldens of the whole case page at the five WordLevs viewports, with the Flame scene
  swapped out (`CasePage(showScene: false)`), since the game loop does not settle in a golden.

## Flame versions

We use Flame 1.38 (the latest stable). The official `flame-best-practices` skill targets Flame 2,
which is still a dev release. Where they differ, follow Flame 1.38: `HasGameReference` with
`game`, and constructors as in our code. Revisit when Flame 2 is stable.
