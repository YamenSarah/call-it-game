---
name: flutter-flame-bloc
description: Call It conventions for Flutter + Flame + bloc code in app/. Use before writing or changing any Dart under app/lib, a bloc, a widget, or a Flame component.
---

# Flutter, Flame and bloc in Call It

Read `docs/architecture/flutter-flame-bloc.md` once; this is the working checklist.

## Structure

- Feature folders under `app/lib/<feature>/` with `bloc/`, `models/`, `data/`, `view/` (and
  `view/widgets/`). Flame scenes get their own feature folder (`bedside/`, `office/`) with
  the `FlameGame` at the top and components in `components/`.
- Screens are built from the UI kit in `app/lib/ui/` (`docs/ui-kit.md`): `PixelPanel`,
  `PixelButton`, `PixelSheet`, `PixelChip`, `GameText`, `Palette`, `Space`. No raw colours, font
  sizes or Material buttons in feature code.
- One file per public widget or component. `main.dart` only builds dependencies and calls
  `runApp`.
- Import with `package:app/...` (lint `always_use_package_imports`). Import
  `package:material_ui/material_ui.dart`, never `package:flutter/material.dart`.
- Constructors use the Dart 3.14 `new(...)` form; `dart fix --apply` converts old ones.

## State

- All game state is in a bloc. Events are past-tense facts (`CardPlayed`, `DiagnosisCalled`),
  states are one `Equatable` class with a `status` enum and `copyWith`.
- Blocs depend on repository interfaces (`CaseRepository`), never on `http` directly.
- The server judges answers and computes scores. The client only mirrors the result; don't
  duplicate scoring rules in Dart.

## Flame

- The game takes the bloc in its constructor and provides it with
  `FlameBlocProvider<B, S>.value(value: bloc, children: [...])`. Flame never creates or closes a
  bloc Flutter reads.
- Components that react mix in `FlameBlocListenable<B, S>`: filter in `listenWhen`, copy what you
  draw into fields in `onNewState`, draw in `render`. Components that send events use
  `FlameBlocReader<B, S>` and call `bloc.add(...)`.
- No rules in components. Animation timing is fine; anything that changes tokens, hearts,
  verdicts or score is not.
- No allocation in `update`/`render`: keep `Paint`, `Vector2`, `Rect` in fields.
- The scene is drawn in logical art pixels with `CameraComponent.withFixedResolution` (bedside
  192x144). Pixel art: no anti-aliasing, whole-pixel positions.

## Official Flame skill, and where we differ

`flame-best-practices` is useful for components, lifecycle, effects, input and performance, but it
targets Flame 2 (a dev release). We are on Flame 1.38: `HasGameReference<T>` with `game` is the
current API there, and our lint set is `very_good_analysis`, not `flame_lint`. Don't upgrade to
Flame 2 without a decision from Yamen.

## UI

- Responsive by `LayoutBuilder`: landscape (width > 1.6 x height) puts the scene left and the
  controls right; otherwise a centred column at most 480 wide with the scene at most 40% of the
  height. New panels go inside `_Controls` and must fit all five golden viewports.
- Give interactive widgets stable `Key('...')`s and `Semantics` labels; tests find them by key.
- Touch targets at least 48x48 (cards are 64 high).

Before you finish: load the `testing` skill and run its checks.
