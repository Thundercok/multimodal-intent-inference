import XCTest
import CoreGraphics
@testable import GestureFlow

/// Guards against accidental and wrong-direction system actions in GestureEngine.
final class GestureSafetyTests: XCTestCase {
    private let faceBox = CGRect(x: 0.36, y: 0.18, width: 0.28, height: 0.38)

    private func hand(at c: CGPoint, facing: Double, depth: CGFloat, strictPalm: Bool) -> HandLandmarks {
        HandLandmarks(
            points: Array(repeating: c, count: 21), fingerCount: 5, isTwoFingers: false,
            isCrossedFingers: false, isOneFinger: false, isOpenHand: true,
            isStrictOpenPalm: strictPalm, isInInteractionRange: true, tiltAngleDegrees: 0,
            isFist: false, pinchDistance: 0.15, isPinching: false, isFramingCorner: false,
            isThreeFingerPinch: false, thumbMiddleDistance: 0.12, indexMiddleDistance: 0.06,
            pinchCenter: c, twoFingerCenter: c, indexTip: c, middleTip: c, thumbTip: c,
            wrist: CGPoint(x: c.x, y: c.y + 0.14), isRaisedHand: true, estimatedDepth: depth,
            depthVelocity: 0, isAirPush: false, featureTensor: Array(repeating: 0, count: 64),
            handCentroid: c, facingCamera: facing, faceBBox: faceBox, faceImpliedDepth: 0.56)
    }

    /// Replays 4 s of side-to-side motion (6 cm or so each way, 2 Hz) and returns the fired actions.
    private func actionsFired(y: CGFloat, facing: Double, depth: CGFloat, strictPalm: Bool) -> [String] {
        let clock = ReplayClock(initialTime: 1_000)
        let engine = GestureEngine(clock: clock, actionSink: RecordingActionSink(), arbiter: IntentArbiter(clock: clock))
        var fired: [String] = []
        engine.onAction = { fired.append($0) }
        for i in 0..<240 {
            let t = Double(i) / 60.0
            clock.advance(to: 1_000 + t)
            let x = 0.48 + 0.06 * sin(2 * .pi * 2 * t)
            engine.process(hand(at: CGPoint(x: x, y: y), facing: facing, depth: depth, strictPalm: strictPalm))
        }
        return fired
    }

    /// Landmark y grows downward (HandTracker stores 1 - visionY), so a raised hand has a falling y.
    private func actionForVerticalSwipe(from startY: CGFloat, to endY: CGFloat) -> [String] {
        let clock = ReplayClock(initialTime: 1_000)
        let sink = RecordingActionSink()
        let engine = GestureEngine(clock: clock, actionSink: sink, arbiter: IntentArbiter(clock: clock))
        for i in 0..<26 {
            clock.advance(to: 1_000 + Double(i) / 60.0)
            let progress = CGFloat(max(0, i - 20)) / 5.0
            engine.process(hand(at: CGPoint(x: 0.85, y: startY + (endY - startY) * progress),
                                facing: 0.95, depth: 0.40, strictPalm: false))
        }
        return sink.actions.filter { $0 == "triggerMissionControl" || $0 == "showDesktop" }
    }

    func testPhysicalSwipeUpOpensMissionControl() {
        XCTAssertEqual(actionForVerticalSwipe(from: 0.80, to: 0.55), ["triggerMissionControl"])
    }

    func testPhysicalSwipeDownShowsDesktop() {
        XCTAssertEqual(actionForVerticalSwipe(from: 0.55, to: 0.80), ["showDesktop"])
    }

    func testScratchingTopOfHeadFiresNothing() {
        XCTAssertEqual(actionsFired(y: 0.13, facing: 0.24, depth: 0.55, strictPalm: false), [])
    }

    func testDeliberatePalmAtTheSameSpotStillFires() {
        XCTAssertFalse(actionsFired(y: 0.13, facing: 0.90, depth: 0.40, strictPalm: true).isEmpty)
    }
}
