# Final Status (2026-12-02)

The project is finished and no longer actively developed.

## What works

- The GestureFlow macOS app builds and runs: Air Scroll, Mac Navigation, Spatial Zoom, Air Cursor, app switcher.
- The Swift tests, Python tests and 40 simulated safety trials (`--test-gates`) all run in CI.
- Recorded sessions replay exactly the same way every time, for tuning and regression checks.

## What was never done

- **No test with real people.** There is no measured accuracy, misfire rate or robustness. The tables in [MODEL_CARD.md](docs/gesture/MODEL_CARD.md) and [ROBUSTNESS.md](docs/gesture/ROBUSTNESS.md) are empty for that reason.
- **The learned models are synthetic only.** Posture, click prediction, RL friction and context fusion are all off by default and should stay off until tested on real recordings.
- The 2026-12-02 fixes below were checked in simulation, not with a hand in front of a camera.
- The ideas in [RESEARCH_ROADMAP.md](RESEARCH_ROADMAP.md) and the old backlog are not planned.

## Last fixes (2026-12-02)

1. Vertical swipe and scroll directions were reversed. The synthetic fixtures had the same mistake, so tests passed.
2. Scratching the top of the head could switch desktops. The gate suite reported it but always exited 0; it now fails properly and runs in CI.
3. The click-prediction model acted on live clicks depending on which folder the app was started from. It is now off by default (`useLearnedPreClick`).
4. `make build` left the models out of `GestureFlow.app`.

## Check everything

```bash
cd GestureFlowApp && swift build && swift test && .build/debug/GestureFlow --test-gates
cd .. && python3 -m unittest discover -s tools -p "test_*.py"
```

## To reopen the validation work

Record at least 3 sessions with `GestureFlow --guided`, then run `tools/report.py` (see [GestureFlowApp/README.md](GestureFlowApp/README.md)).

## Where to look

- [System architecture](docs/gesture/ARCHITECTURE.md)
- [Findings](docs/gesture/FINDINGS.md), [changelog](docs/gesture/CHANGELOG.md), [progress log](docs/gesture/PROGRESS.md)
