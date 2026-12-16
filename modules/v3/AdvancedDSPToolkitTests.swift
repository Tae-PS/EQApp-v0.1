import XCTest
@testable import EQApp

final class AdvancedDSPToolkitTests: XCTestCase {
    func testDecibelConversionsRoundTrip() {
        for db: Float in [-60, -24, -6, 0, 6] {
            XCTAssertEqual(AdvancedDSPToolkit.linearToDecibels(AdvancedDSPToolkit.decibelsToLinear(db)), db, accuracy: 0.001)
        }
    }

    func testSilenceMetricsAreFinite() {
        XCTAssertEqual(AdvancedDSPToolkit.peak([]), 0)
        XCTAssertEqual(AdvancedDSPToolkit.rms([]), 0)
        XCTAssertEqual(AdvancedDSPToolkit.dcOffset([]), 0)
        XCTAssertEqual(AdvancedDSPToolkit.crestFactorDB([0, 0, 0]), 0)
        XCTAssertEqual(AdvancedDSPToolkit.correlation([0, 0], [0, 0]), 0)
    }

    func testPeakAndRMS() {
        let samples: [Float] = [1, -1, 1, -1]
        XCTAssertEqual(AdvancedDSPToolkit.peak(samples), 1, accuracy: 0.0001)
        XCTAssertEqual(AdvancedDSPToolkit.rms(samples), 1, accuracy: 0.0001)
    }

    func testDCRemoval() {
        let output = AdvancedDSPToolkit.removeDC([1, 2, 3, 4])
        XCTAssertEqual(AdvancedDSPToolkit.dcOffset(output), 0, accuracy: 0.0001)
    }

    func testZeroCrossingRate() {
        XCTAssertEqual(AdvancedDSPToolkit.zeroCrossingRate([-1, 1, -1, 1]), 1, accuracy: 0.0001)
        XCTAssertEqual(AdvancedDSPToolkit.zeroCrossingRate([1, 2, 3]), 0, accuracy: 0.0001)
    }

    func testCorrelationPolarity() {
        XCTAssertEqual(AdvancedDSPToolkit.correlation([1, 0.5, -1], [1, 0.5, -1]), 1, accuracy: 0.0001)
        XCTAssertEqual(AdvancedDSPToolkit.correlation([1, 0.5, -1], [-1, -0.5, 1]), -1, accuracy: 0.0001)
    }

    func testPeakNormalizationDoesNotAmplifySilence() {
        XCTAssertEqual(AdvancedDSPToolkit.normalizePeak([0, 0, 0]), [0, 0, 0])
        let normalized = AdvancedDSPToolkit.normalizePeak([0.25, -0.5], targetDBFS: -6)
        XCTAssertEqual(AdvancedDSPToolkit.peak(normalized), AdvancedDSPToolkit.decibelsToLinear(-6), accuracy: 0.001)
    }

    func testFadeEndpoints() {
        let faded = AdvancedDSPToolkit.applyFade([1, 1, 1, 1, 1], fadeInFrames: 3, fadeOutFrames: 3)
        XCTAssertEqual(faded.first ?? -1, 0, accuracy: 0.0001)
        XCTAssertEqual(faded.last ?? -1, 0, accuracy: 0.0001)
        XCTAssertTrue(faded.allSatisfy { $0 >= 0 && $0 <= 1 })
    }

    func testSoftClipIsBounded() {
        let clipped = AdvancedDSPToolkit.softClip([-10, -1, 0, 1, 10], drive: 2)
        XCTAssertTrue(clipped.allSatisfy { $0.isFinite && abs($0) <= 1.0001 })
    }

    func testMonoAndStereoWidth() {
        let mono = AdvancedDSPToolkit.monoMix(left: [1, 0], right: [0, 1])
        XCTAssertEqual(mono, [0.5, 0.5])
        let collapsed = AdvancedDSPToolkit.stereoWidth(left: [1], right: [-1], width: 0)
        XCTAssertEqual(collapsed.left, [0])
        XCTAssertEqual(collapsed.right, [0])
        let unchanged = AdvancedDSPToolkit.stereoWidth(left: [1, 0.5], right: [0, -0.5], width: 1)
        XCTAssertEqual(unchanged.left.count, 2)
        XCTAssertEqual(unchanged.right.count, 2)
        for index in 0..<2 {
            XCTAssertEqual(unchanged.left[index], [Float(1), 0.5][index], accuracy: 0.0001)
            XCTAssertEqual(unchanged.right[index], [Float(0), -0.5][index], accuracy: 0.0001)
        }
    }
}
