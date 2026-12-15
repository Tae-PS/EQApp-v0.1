import XCTest
@testable import EQApp

final class AdvancedDSPDynamicsTests: XCTestCase {
    func testUnityRatioDoesNotCompress() {
        var config = AdvancedDSPCompressorConfiguration(thresholdDB: -24, ratio: 1, kneeDB: 0)
        config.makeupGainDB = 0
        let output = AdvancedDSPCompressor.outputLevelDB(inputDB: -6, configuration: config)
        XCTAssertEqual(output, -6, accuracy: 0.0001)
    }

    func testAboveThresholdFollowsRatio() {
        let config = AdvancedDSPCompressorConfiguration(thresholdDB: -20, ratio: 4, kneeDB: 0)
        let output = AdvancedDSPCompressor.outputLevelDB(inputDB: 0, configuration: config)
        XCTAssertEqual(output, -15, accuracy: 0.001)
    }

    func testSoftKneeIsContinuousAtBoundaries() {
        let config = AdvancedDSPCompressorConfiguration(thresholdDB: -18, ratio: 4, kneeDB: 6)
        let lowerA = AdvancedDSPCompressor.outputLevelDB(inputDB: -21.001, configuration: config)
        let lowerB = AdvancedDSPCompressor.outputLevelDB(inputDB: -20.999, configuration: config)
        let upperA = AdvancedDSPCompressor.outputLevelDB(inputDB: -15.001, configuration: config)
        let upperB = AdvancedDSPCompressor.outputLevelDB(inputDB: -14.999, configuration: config)
        XCTAssertLessThan(abs(lowerB - lowerA), 0.01)
        XCTAssertLessThan(abs(upperB - upperA), 0.01)
    }

    func testStereoLinkedGainPreservesBalance() {
        var left: [Float] = [0.8, 0.8, 0.8, 0.8]
        var right: [Float] = [0.4, 0.4, 0.4, 0.4]
        var state = AdvancedDSPCompressorState()
        let config = AdvancedDSPCompressorConfiguration(
            thresholdDB: -24, ratio: 4, kneeDB: 0,
            attackMilliseconds: 0.1, releaseMilliseconds: 5,
            stereoLinked: true
        )
        let processed = AdvancedDSPCompressor.process(
            left: &left, right: &right, sampleRate: 48_000,
            configuration: config, state: &state
        )
        XCTAssertEqual(processed, 4)
        XCTAssertEqual(left[3] / right[3], 2, accuracy: 0.0001)
        XCTAssertLessThan(state.gainReductionDB, 0)
    }

    func testUnlinkedStereoUsesIndependentChannelGain() {
        var left: [Float] = [0.8, 0.8, 0.8, 0.8]
        var right: [Float] = [0.08, 0.08, 0.08, 0.08]
        var state = AdvancedDSPCompressorState()
        let config = AdvancedDSPCompressorConfiguration(
            thresholdDB: -24, ratio: 4, kneeDB: 0,
            attackMilliseconds: 0.1, releaseMilliseconds: 5,
            stereoLinked: false
        )
        _ = AdvancedDSPCompressor.process(
            left: &left, right: &right, sampleRate: 48_000,
            configuration: config, state: &state
        )
        XCTAssertLessThan(left[3], 0.8)
        XCTAssertEqual(right[3], 0.08, accuracy: 0.001)
    }

    func testInvalidSampleRateDoesNotMutateBuffers() {
        var left: [Float] = [0.5, 0.25]
        var right: [Float] = [0.5, 0.25]
        let originalLeft = left
        let originalRight = right
        var state = AdvancedDSPCompressorState()
        let count = AdvancedDSPCompressor.process(
            left: &left, right: &right, sampleRate: .nan,
            configuration: .init(), state: &state
        )
        XCTAssertEqual(count, 0)
        XCTAssertEqual(left, originalLeft)
        XCTAssertEqual(right, originalRight)
    }

    func testNonFiniteSamplesAreSanitized() {
        var left: [Float] = [.nan, .infinity, 0.5]
        var right: [Float] = [0.2, 0.2, 0.5]
        var state = AdvancedDSPCompressorState()
        _ = AdvancedDSPCompressor.process(
            left: &left, right: &right, sampleRate: 48_000,
            configuration: .init(), state: &state
        )
        XCTAssertTrue(left.allSatisfy(\.isFinite))
        XCTAssertTrue(right.allSatisfy(\.isFinite))
    }

    func testConfigurationIsClamped() {
        let config = AdvancedDSPCompressorConfiguration(
            thresholdDB: -200, ratio: 100, kneeDB: 100,
            attackMilliseconds: 0, releaseMilliseconds: 0,
            makeupGainDB: 100
        ).sanitized()
        XCTAssertEqual(config.thresholdDB, -60)
        XCTAssertEqual(config.ratio, 20)
        XCTAssertEqual(config.kneeDB, 24)
        XCTAssertEqual(config.attackMilliseconds, 0.1)
        XCTAssertEqual(config.releaseMilliseconds, 5)
        XCTAssertEqual(config.makeupGainDB, 24)
    }
}
