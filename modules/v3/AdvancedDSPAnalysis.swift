import Foundation

/// Deterministic spectrum-domain measurements. Magnitudes are linear amplitude values.
enum AdvancedDSPAnalysis {
    private static func validPairs(frequencies: [Float], magnitudes: [Float]) -> [(Float, Float)] {
        let count = min(frequencies.count, magnitudes.count)
        guard count > 0 else { return [] }
        return (0..<count).compactMap { index in
            let frequency = frequencies[index], magnitude = magnitudes[index]
            guard frequency.isFinite, frequency > 0, magnitude.isFinite, magnitude >= 0 else { return nil }
            return (frequency, magnitude)
        }
    }

    static func dominantFrequency(frequencies: [Float], magnitudes: [Float]) -> Float? {
        let pairs = validPairs(frequencies: frequencies, magnitudes: magnitudes)
        guard let peak = pairs.max(by: { $0.1 < $1.1 }), peak.1 > 0 else { return nil }
        return peak.0
    }

    static func spectralCentroid(frequencies: [Float], magnitudes: [Float]) -> Float? {
        let pairs = validPairs(frequencies: frequencies, magnitudes: magnitudes)
        let total = pairs.reduce(0.0) { $0 + Double($1.1) }
        guard total > 1e-18 else { return nil }
        let weighted = pairs.reduce(0.0) { $0 + Double($1.0) * Double($1.1) }
        return Float(weighted / total)
    }

    static func spectralBandwidth(frequencies: [Float], magnitudes: [Float]) -> Float? {
        let pairs = validPairs(frequencies: frequencies, magnitudes: magnitudes)
        guard let centroid = spectralCentroid(frequencies: frequencies, magnitudes: magnitudes) else { return nil }
        let total = pairs.reduce(0.0) { $0 + Double($1.1) }
        let variance = pairs.reduce(0.0) {
            let delta = Double($1.0 - centroid)
            return $0 + delta * delta * Double($1.1)
        } / total
        return Float(variance.squareRoot())
    }

    /// Returns the first frequency containing the requested fraction of total spectral power.
    static func spectralRolloff(frequencies: [Float], magnitudes: [Float], fraction: Float = 0.85) -> Float? {
        let pairs = validPairs(frequencies: frequencies, magnitudes: magnitudes).sorted { $0.0 < $1.0 }
        let power = pairs.map { Double($0.1) * Double($0.1) }
        let total = power.reduce(0, +)
        guard total > 1e-18 else { return nil }
        let threshold = total * Double(min(max(fraction.isFinite ? fraction : 0.85, 0.01), 1))
        var accumulated = 0.0
        for index in pairs.indices {
            accumulated += power[index]
            if accumulated >= threshold { return pairs[index].0 }
        }
        return pairs.last?.0
    }

    static func spectralFlatness(magnitudes: [Float]) -> Float? {
        let values = magnitudes.filter { $0.isFinite && $0 >= 0 }
        guard !values.isEmpty else { return nil }
        let floor: Double = 1e-12
        let logs = values.reduce(0.0) { $0 + log(max(Double($1) * Double($1), floor)) }
        let geometric = exp(logs / Double(values.count))
        let arithmetic = values.reduce(0.0) { $0 + Double($1) * Double($1) } / Double(values.count)
        guard arithmetic > floor else { return 0 }
        return Float(min(max(geometric / arithmetic, 0), 1))
    }

    static func spectralCrestDB(magnitudes: [Float]) -> Float? {
        let values = magnitudes.filter { $0.isFinite && $0 >= 0 }
        guard !values.isEmpty else { return nil }
        let rms = (values.reduce(0.0) { $0 + Double($1) * Double($1) } / Double(values.count)).squareRoot()
        let peak = values.max() ?? 0
        guard rms > 1e-12 else { return nil }
        return Float(20 * log10(Double(peak) / rms))
    }

    static func bandLevelDB(frequencies: [Float], magnitudes: [Float], lowerHz: Float, upperHz: Float) -> Float? {
        guard lowerHz.isFinite, upperHz.isFinite, lowerHz > 0, upperHz >= lowerHz else { return nil }
        let values = validPairs(frequencies: frequencies, magnitudes: magnitudes)
            .filter { $0.0 >= lowerHz && $0.0 <= upperHz }
            .map { Double($0.1) * Double($0.1) }
        guard !values.isEmpty else { return nil }
        let rms = (values.reduce(0, +) / Double(values.count)).squareRoot()
        guard rms > 1e-12 else { return -120 }
        return Float(max(20 * log10(rms), -120))
    }

    /// Positive spectral change only; useful for transient/beat activity estimation.
    static func spectralFlux(previous: [Float], current: [Float]) -> Float {
        let count = min(previous.count, current.count)
        guard count > 0 else { return 0 }
        var sum = 0.0
        for index in 0..<count {
            let old = previous[index].isFinite ? max(previous[index], 0) : 0
            let new = current[index].isFinite ? max(current[index], 0) : 0
            let delta = max(new - old, 0)
            sum += Double(delta) * Double(delta)
        }
        return Float(sum.squareRoot())
    }

    /// Least-squares spectral tilt in dB per octave.
    static func spectralSlopeDBPerOctave(frequencies: [Float], magnitudes: [Float]) -> Float? {
        let pairs = validPairs(frequencies: frequencies, magnitudes: magnitudes)
            .filter { $0.1 > 1e-9 }
        guard pairs.count >= 2 else { return nil }
        let xs = pairs.map { log2(Double($0.0)) }
        let ys = pairs.map { 20 * log10(Double($0.1)) }
        let meanX = xs.reduce(0, +) / Double(xs.count)
        let meanY = ys.reduce(0, +) / Double(ys.count)
        var numerator = 0.0, denominator = 0.0
        for index in xs.indices {
            numerator += (xs[index] - meanX) * (ys[index] - meanY)
            denominator += (xs[index] - meanX) * (xs[index] - meanX)
        }
        guard denominator > 1e-18 else { return nil }
        return Float(numerator / denominator)
    }
}
