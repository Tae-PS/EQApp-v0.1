import Foundation

/// Stateful, allocation-free block compressor core.
/// Call from the existing audio render path with buffers owned by that path.
/// One instance must be retained per DSP channel pair; do not construct it per render block.
struct AdvancedDSPCompressorConfiguration: Equatable {
    var thresholdDB: Float = -18
    var ratio: Float = 3
    var kneeDB: Float = 6
    var attackMilliseconds: Float = 10
    var releaseMilliseconds: Float = 120
    var makeupGainDB: Float = 0
    var stereoLinked: Bool = true

    func sanitized() -> Self {
        var value = self
        value.thresholdDB = AdvancedDSPToolkit.clamp(value.thresholdDB, -60...0, fallback: -18)
        value.ratio = AdvancedDSPToolkit.clamp(value.ratio, 1...20, fallback: 3)
        value.kneeDB = AdvancedDSPToolkit.clamp(value.kneeDB, 0...24, fallback: 6)
        value.attackMilliseconds = AdvancedDSPToolkit.clamp(value.attackMilliseconds, 0.1...200, fallback: 10)
        value.releaseMilliseconds = AdvancedDSPToolkit.clamp(value.releaseMilliseconds, 5...2_000, fallback: 120)
        value.makeupGainDB = AdvancedDSPToolkit.clamp(value.makeupGainDB, -24...24)
        return value
    }
}

/// Per-instance detector memory. Keep this value alive between render callbacks.
struct AdvancedDSPCompressorState {
    fileprivate(set) var leftEnvelope: Float = 0
    fileprivate(set) var rightEnvelope: Float = 0
    fileprivate(set) var gainReductionDB: Float = 0

    mutating func reset() {
        leftEnvelope = 0
        rightEnvelope = 0
        gainReductionDB = 0
    }
}

enum AdvancedDSPCompressor {
    /// Static soft-knee curve. Input and output are dBFS; output is never above input
    /// when makeup gain is zero and ratio is >= 1.
    static func outputLevelDB(inputDB: Float, configuration: AdvancedDSPCompressorConfiguration) -> Float {
        outputLevelDB(inputDB: inputDB, sanitizedConfiguration: configuration.sanitized())
    }

    /// Internal fast path: configuration is sanitized once before entering the sample loop.
    private static func outputLevelDB(
        inputDB: Float,
        sanitizedConfiguration config: AdvancedDSPCompressorConfiguration
    ) -> Float {
        let input = AdvancedDSPToolkit.clamp(inputDB, -160...24)
        let over = input - config.thresholdDB
        let halfKnee = config.kneeDB * 0.5
        let compressedOver: Float
        if config.kneeDB > 0 && over > -halfKnee && over < halfKnee {
            let x = over + halfKnee
            compressedOver = over + (1 / config.ratio - 1) * x * x / (2 * config.kneeDB)
        } else if over >= halfKnee {
            compressedOver = over / config.ratio
        } else {
            compressedOver = over
        }
        return input + (compressedOver - over)
    }

    /// Processes aligned mono/stereo buffers in place without allocating.
    /// The detector is peak-based; stereoLinked uses the larger channel envelope.
    /// Returns the number of frames processed.
    @discardableResult
    static func process(
        left: inout [Float],
        right: inout [Float],
        sampleRate: Float,
        configuration: AdvancedDSPCompressorConfiguration,
        state: inout AdvancedDSPCompressorState
    ) -> Int {
        let count = min(left.count, right.count)
        guard count > 0, sampleRate.isFinite, sampleRate > 0 else { return 0 }

        let config = configuration.sanitized()
        let attack = exp(-1 / (config.attackMilliseconds * 0.001 * sampleRate))
        let release = exp(-1 / (config.releaseMilliseconds * 0.001 * sampleRate))
        let makeup = AdvancedDSPToolkit.decibelsToLinear(config.makeupGainDB)
        var maximumReduction: Float = 0

        for index in 0..<count {
            let l = left[index].isFinite ? left[index] : 0
            let r = right[index].isFinite ? right[index] : 0
            let detectorL = abs(l)
            let detectorR = abs(r)

            state.leftEnvelope = detectorL > state.leftEnvelope
                ? attack * state.leftEnvelope + (1 - attack) * detectorL
                : release * state.leftEnvelope + (1 - release) * detectorL
            state.rightEnvelope = detectorR > state.rightEnvelope
                ? attack * state.rightEnvelope + (1 - attack) * detectorR
                : release * state.rightEnvelope + (1 - release) * detectorR

            let gainDetectorL = config.stereoLinked
                ? max(state.leftEnvelope, state.rightEnvelope)
                : state.leftEnvelope
            let gainDetectorR = config.stereoLinked
                ? gainDetectorL
                : state.rightEnvelope
            let inputLDB = AdvancedDSPToolkit.linearToDecibels(gainDetectorL, floorDB: -160)
            let inputRDB = AdvancedDSPToolkit.linearToDecibels(gainDetectorR, floorDB: -160)
            let reductionL = min(outputLevelDB(inputDB: inputLDB, sanitizedConfiguration: config) - inputLDB, 0)
            let reductionR = min(outputLevelDB(inputDB: inputRDB, sanitizedConfiguration: config) - inputRDB, 0)
            maximumReduction = min(maximumReduction, min(reductionL, reductionR))
            let gainL = AdvancedDSPToolkit.decibelsToLinear(reductionL) * makeup
            let gainR = AdvancedDSPToolkit.decibelsToLinear(reductionR) * makeup

            left[index] = AdvancedDSPToolkit.finite(l * gainL)
            right[index] = AdvancedDSPToolkit.finite(r * gainR)
        }

        state.gainReductionDB = maximumReduction
        return count
    }
}
