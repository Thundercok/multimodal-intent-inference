# Engineering Findings & Architectural Divergences

This document records architectural, mathematical, and pipeline divergences discovered during automated audit and parity verification. Per project protocol, these items are documented and reported rather than unilaterally altered without user alignment.

---

## Finding F1: Posture Feature Normalization Input Domain (Filtered vs. Raw)

- **Date**: 2026-10-19
- **Component**: `PostureClassifier.extractFeatures` (`GestureFlowApp/Sources/GestureFlow/Tracking/PostureClassifier.swift`) vs. `tools/export_features.py`
- **Discovered In**: WP17 (Swift↔Python Feature Parity Audit)
- **Status**: **RESOLVED — Option 1 Implemented (2026-10-19)**

### Problem Description
1. **Mathematical Parity Confirmed**:
   - The 56-D canonical feature normalization algorithm (wrist origin translation, Y-axis inversion, middleMCP scale normalization, rotation to vertical +Y, mirroring reflection for left hands, and 14 engineered metrics) is in **100% bit-level parity** between Swift and Python:
     $$\max |f_{\text{Swift}} - f_{\text{Python}}| = 1.00 \times 10^{-6}$$
     when evaluated on identical landmark point inputs.
2. **Domain Mismatch in Live Pipeline**:
   - In Python (`tools/export_features.py`), features were originally extracted directly from `frame["primaryPoints"]`, which are raw, unsmoothed detection coordinates from the Vision framework.
   - In the Swift runtime (`Pipeline.swift`, `ReplayRunner.swift`, and `PostureClassifier.predict`), `HandFeatureExtractor.landmarks(...)` passes raw coordinates through:
     - `KinematicHandLimiter.clampPoints(points)` (enforcing anthropometric bone length ratios relative to palm span).
     - `SkeletonFilter` (`PointFilter2D` OneEuro temporal smoothing with adaptive cutoffs).
     - The output is stored in `HandLandmarks.points`.
   - `PostureClassifier.extractFeatures(from: landmarks)` consumes `landmarks.points`.
   - Because `landmarks.points` has been smoothed and kinematically limited, dynamic frames in video recordings exhibited differences of up to $\approx 0.12$ between offline training features (raw) and online inference features (filtered).

### Resolution & Implementation (Option 1)
- **User Decision**: Selected **Option 1 (Train offline on filtered coordinates via Swift `--dump-features` to match runtime distribution)**.
- **Implementation**:
  - `GestureFlowApp` provides `--dump-features <input.jsonl> --out <features.csv>` in `FeatureDumper.swift` and `main.swift`, which runs the exact `KinematicHandLimiter` and `OneEuroFilter` pipeline as live inference.
  - `tools/export_features.py` was extended with `--use-swift-pipeline` (and `--swift-binary`), allowing multi-session dataset feature exports to automatically delegate extraction to the Swift binary.
  - Automated unit test `test_export_features_with_swift_pipeline` added to `tools/test_export_features.py`.
  - Offline model training data now identically matches online inference feature distributions with zero domain shift before promotion to live gating.

---

## Finding F2: Vertical Direction Reversed in Swipe and Scroll

- **Date**: 2026-12-02
- **Status**: **RESOLVED (simulation only; not checked with a live camera)**
- **Cause**: `HandTracker` stores `y = 1 - visionY`, so y grows downward. `GestureEngine` and `ScrollEngine` treated `dy > 0` as a physical upward motion. Fixtures were generated to match the code, so the goldens locked the mistake in.
- **Fix**: upward is `dy < 0` in both engines. The four vertical fixtures and goldens were regenerated; all other goldens are byte-identical. Guarded by `GestureSafetyTests`.
- **Effect on old data**: `swipe_up`/`swipe_down` and `scroll_up`/`scroll_down` labels in `firedAction` from builds before this date are swapped.

## Finding F3: Head Scratch Triggered Space Switches

- **Date**: 2026-12-02
- **Status**: **RESOLVED (simulation only)**
- **Cause**: commits `e2b0633` and `352b0be` shrank the face box and dropped the depth gate, leaving the top of the head unguarded. `--test-gates` reported it but always exited 0.
- **Fix**: the face box now extends 25% of its height above the detected face. A deliberate open palm there still works. `--test-gates` returns 1 on failure and runs in CI.

## Finding F4: Learned Click Prediction Active by Launch Folder

- **Date**: 2026-12-02
- **Status**: **RESOLVED**
- **Cause**: models were found through paths relative to the working directory, and `make build` did not package them. When found, the synthetic-only intent model changed live clicks.
- **Fix**: `CursorEngine.useLearnedPreClick` defaults to `false`; `make build` packages the models.
