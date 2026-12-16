import XCTest
@testable import EQApp

final class AdvancedDSPAnalysisTests: XCTestCase {
    private let frequencies: [Float] = [100, 200, 400, 800, 1600]

    func testDominantFrequency() {
        XCTAssertEqual(AdvancedDSPAnalysis.dominantFrequency(frequencies: frequencies, magnitudes: [0.1, 0.2, 1, 0.2, 0.1]), 400)
        XCTAssertNil(AdvancedDSPAnalysis.dominantFrequency(frequencies: frequencies, magnitudes: [0, 0, 0, 0, 0]))
    }

    func testCentroidAndBandwidth() {
        let centroid = AdvancedDSPAnalysis.spectralCentroid(frequencies: [100, 300], magnitudes: [1, 1])
        XCTAssertEqual(centroid ?? 0, 200, accuracy: 0.001)
        XCTAssertGreaterThan(AdvancedDSPAnalysis.spectralBandwidth(frequencies: [100, 300], magnitudes: [1, 1]) ?? 0, 0)
    }

    func testRolloffUsesPowerAndFractionClamp() {
        let result = AdvancedDSPAnalysis.spectralRolloff(frequencies: [100, 200, 400], magnitudes: [1, 1, 10], fraction: 0.85)
        XCTAssertEqual(result, 400)
        XCTAssertEqual(AdvancedDSPAnalysis.spectralRolloff(frequencies: [100, 200], magnitudes: [1, 1], fraction: 4), 200)
    }

    func testFlatnessDistinguishesToneAndNoiseLikeSpectrum() {
        let tone = AdvancedDSPAnalysis.spectralFlatness(magnitudes: [0, 0, 1, 0, 0]) ?? 1
        let flat = AdvancedDSPAnalysis.spectralFlatness(magnitudes: [1, 1, 1, 1, 1]) ?? 0
        XCTAssertLessThan(tone, flat)
        XCTAssertEqual(flat, 1, accuracy: 0.0001)
    }

    func testBandLevelAndCrestFactor() {
        XCTAssertEqual(AdvancedDSPAnalysis.bandLevelDB(frequencies: frequencies, magnitudes: [1, 1, 1, 1, 1], lowerHz: 200, upperHz: 800) ?? 0, 0, accuracy: 0.001)
        XCTAssertEqual(AdvancedDSPAnalysis.spectralCrestDB(magnitudes: [0, 0, 1, 0]) ?? 0, 6.0206, accuracy: 0.01)
    }

    func testBandEnergyAndBandwidthRemainFinite() {
        let bandwidth = AdvancedDSPAnalysis.spectralBandwidth(frequencies: [100, 300, 500], magnitudes: [1, 1, 1])
        XCTAssertNotNil(bandwidth)
        let sub = AdvancedDSPAnalysis.bandLevelDB(frequencies: [25, 50, 80, 100], magnitudes: [1, 1, 1, 1],
                                                  lowerHz: 25, upperHz: 80)
        XCTAssertEqual(sub ?? -999, 0, accuracy: 0.001)
    }

    func testSpectralFluxOnlyCountsPositiveChange() {
        XCTAssertEqual(AdvancedDSPAnalysis.spectralFlux(previous: [1, 1], current: [0, 0]), 0, accuracy: 0.0001)
        XCTAssertEqual(AdvancedDSPAnalysis.spectralFlux(previous: [0, 0], current: [3, 4]), 5, accuracy: 0.0001)
    }

    func testSpectralSlope() {
        let slope = AdvancedDSPAnalysis.spectralSlopeDBPerOctave(frequencies: [100, 200, 400], magnitudes: [1, 0.5, 0.25])
        XCTAssertEqual(slope ?? 0, -6.0206, accuracy: 0.01)
    }

    func testMismatchedAndInvalidArraysDoNotCrash() {
        XCTAssertNil(AdvancedDSPAnalysis.spectralCentroid(frequencies: [], magnitudes: []))
        XCTAssertNil(AdvancedDSPAnalysis.spectralRolloff(frequencies: [100], magnitudes: [0]))
        XCTAssertNil(AdvancedDSPAnalysis.bandLevelDB(frequencies: [100], magnitudes: [1], lowerHz: -1, upperHz: 100))
        XCTAssertNil(AdvancedDSPAnalysis.spectralSlopeDBPerOctave(frequencies: [100], magnitudes: [1]))
    }
}
