import Foundation

/// Allocation-friendly reference utilities for deterministic offline DSP and analysis.
/// These helpers are not called from the real-time render callback.
enum AdvancedDSPToolkit {
    static func finite(_ value: Float, fallback: Float = 0) -> Float {
        value.isFinite ? value : fallback
    }

    static func clamp(_ value: Float, _ range: ClosedRange<Float>, fallback: Float = 0) -> Float {
        min(max(finite(value, fallback: fallback), range.lowerBound), range.upperBound)
    }

    static func decibelsToLinear(_ db: Float) -> Float {
        pow(10, clamp(db, -160...24) / 20)
    }

    static func linearToDecibels(_ value: Float, floorDB: Float = -120) -> Float {
        guard value.isFinite, value > 0 else { return floorDB }
        return max(20 * log10(value), floorDB)
    }

    static func peak(_ samples: [Float]) -> Float {
        samples.reduce(Float.zero) { max($0, abs(finite($1))) }
    }

    static func rms(_ samples: [Float]) -> Float {
        guard !samples.isEmpty else { return 0 }
        let energy = samples.reduce(0.0) { $0 + Double(finite($1)) * Double(finite($1)) }
        return Float((energy / Double(samples.count)).squareRoot())
    }

    static func dcOffset(_ samples: [Float]) -> Float {
        guard !samples.isEmpty else { return 0 }
        let sum = samples.reduce(0.0) { $0 + Double(finite($1)) }
        return Float(sum / Double(samples.count))
    }

    static func crestFactorDB(_ samples: [Float]) -> Float {
        let average = rms(samples)
        guard average > 1e-9 else { return 0 }
        return linearToDecibels(peak(samples) / average)
    }

    static func zeroCrossingRate(_ samples: [Float]) -> Float {
        guard samples.count > 1 else { return 0 }
        var crossings = 0
        for index in 1..<samples.count {
            let previous = finite(samples[index - 1])
            let current = finite(samples[index])
            if (previous < 0 && current >= 0) || (previous >= 0 && current < 0) {
                crossings += 1
            }
        }
        return Float(crossings) / Float(samples.count - 1)
    }

    /// Normalized cross-correlation for two aligned channels. Returns zero for silence.
    static func correlation(_ left: [Float], _ right: [Float]) -> Float {
        let count = min(left.count, right.count)
        guard count > 0 else { return 0 }
        var cross = 0.0, leftEnergy = 0.0, rightEnergy = 0.0
        for index in 0..<count {
            let l = Double(finite(left[index])), r = Double(finite(right[index]))
            cross += l * r
            leftEnergy += l * l
            rightEnergy += r * r
        }
        let denominator = (leftEnergy * rightEnergy).squareRoot()
        guard denominator > 1e-18 else { return 0 }
        return clamp(Float(cross / denominator), -1...1)
    }

    static func removeDC(_ samples: [Float]) -> [Float] {
        let offset = dcOffset(samples)
        return samples.map { finite($0) - offset }
    }

    /// Peak-normalize without amplifying silence and never exceed the requested ceiling.
    static func normalizePeak(_ samples: [Float], targetDBFS: Float = -1) -> [Float] {
        let currentPeak = peak(samples)
        guard currentPeak > 1e-9 else { return samples.map { finite($0) } }
        let target = decibelsToLinear(clamp(targetDBFS, -24...0))
        let gain = target / currentPeak
        return samples.map { clamp(finite($0) * gain, -1...1) }
    }

    static func applyFade(_ samples: [Float], fadeInFrames: Int, fadeOutFrames: Int) -> [Float] {
        guard !samples.isEmpty else { return [] }
        let count = samples.count
        let fadeIn = min(max(fadeInFrames, 0), count)
        let fadeOut = min(max(fadeOutFrames, 0), count)
        return samples.enumerated().map { index, sample in
            var gain: Float = 1
            if fadeIn > 1 && index < fadeIn {
                gain = min(gain, Float(index) / Float(fadeIn - 1))
            } else if fadeIn == 1 && index == 0 {
                gain = 0
            }
            let remaining = count - 1 - index
            if fadeOut > 1 && remaining < fadeOut {
                gain = min(gain, Float(remaining) / Float(fadeOut - 1))
            } else if fadeOut == 1 && remaining == 0 {
                gain = 0
            }
            return finite(sample) * gain
        }
    }

    /// Smooth bounded saturation. A drive of 1 is a near-transparent soft knee.
    static func softClip(_ samples: [Float], drive: Float = 1) -> [Float] {
        let amount = max(abs(finite(drive, fallback: 1)), 0.01)
        let normalizer = tanh(amount)
        return samples.map { min(max(tanh(finite($0) * amount) / normalizer, -1), 1) }
    }

    static func monoMix(left: [Float], right: [Float]) -> [Float] {
        let count = min(left.count, right.count)
        return (0..<count).map { (finite(left[$0]) + finite(right[$0])) * 0.5 }
    }

    /// Mid/side width transform. width=0 is mono, width=1 is unchanged stereo.
    static func stereoWidth(left: [Float], right: [Float], width: Float) -> (left: [Float], right: [Float]) {
        let count = min(left.count, right.count)
        let amount = clamp(width, 0...2, fallback: 1)
        var outL = [Float](); outL.reserveCapacity(count)
        var outR = [Float](); outR.reserveCapacity(count)
        for index in 0..<count {
            let l = finite(left[index]), r = finite(right[index])
            let mid = (l + r) * 0.5
            let side = (l - r) * 0.5 * amount
            outL.append(mid + side)
            outR.append(mid - side)
        }
        return (outL, outR)
    }

    static func midSide(left: [Float], right: [Float]) -> (mid: [Float], side: [Float]) {
        let count = min(left.count, right.count)
        var mid = [Float](); mid.reserveCapacity(count)
        var side = [Float](); side.reserveCapacity(count)
        for index in 0..<count {
            let l = finite(left[index]), r = finite(right[index])
            mid.append((l + r) * 0.5)
            side.append((l - r) * 0.5)
        }
        return (mid, side)
    }
}
