import SwiftUI

/// Professional, read-only spectral diagnostics driven by the existing AnalyzerSnapshot.
/// This view never creates an audio engine, tap, timer, or render-thread workload.
struct AdvancedDSPInsightsView: View {
    let snapshot: AnalyzerSnapshot

    private var frequencies: [Float] {
        snapshot.spectrum.indices.map {
            Float(SpectrumMapper.frequency(ofPoint: $0, points: snapshot.spectrum.count,
                                           sampleRate: snapshot.sampleRate))
        }
    }

    private var magnitudes: [Float] {
        snapshot.spectrum.map { AdvancedDSPToolkit.decibelsToLinear($0) }
    }

    private var centroid: Float? {
        AdvancedDSPAnalysis.spectralCentroid(frequencies: frequencies, magnitudes: magnitudes)
    }

    private var rolloff: Float? {
        AdvancedDSPAnalysis.spectralRolloff(frequencies: frequencies, magnitudes: magnitudes, fraction: 0.85)
    }

    private var flatness: Float? {
        AdvancedDSPAnalysis.spectralFlatness(magnitudes: magnitudes)
    }

    private var slope: Float? {
        AdvancedDSPAnalysis.spectralSlopeDBPerOctave(frequencies: frequencies, magnitudes: magnitudes)
    }

    private var bandwidth: Float? {
        AdvancedDSPAnalysis.spectralBandwidth(frequencies: frequencies, magnitudes: magnitudes)
    }

    private var crest: Float? {
        AdvancedDSPAnalysis.spectralCrestDB(magnitudes: magnitudes)
    }

    private var subLevel: Float? {
        AdvancedDSPAnalysis.bandLevelDB(frequencies: frequencies, magnitudes: magnitudes,
                                        lowerHz: 25, upperHz: 80)
    }

    private var presenceLevel: Float? {
        AdvancedDSPAnalysis.bandLevelDB(frequencies: frequencies, magnitudes: magnitudes,
                                        lowerHz: 2_000, upperHz: 8_000)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header

            StudioSpectrumGraph(spectrum: snapshot.spectrum)
                .frame(height: 116)

            HStack {
                axisLabel("20 Hz")
                Spacer()
                axisLabel("1 kHz")
                Spacer()
                axisLabel("20 kHz")
            }

            Rectangle()
                .fill(Color.white.opacity(0.10))
                .frame(height: 1)

            HStack {
                sectionTitle("SPECTRAL METRICS")
                Spacer()
                Text("8 PARAMETERS")
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .tracking(0.8)
                    .foregroundStyle(.white.opacity(0.42))
            }

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8),
                                GridItem(.flexible(), spacing: 8)], spacing: 8) {
                metric("CENTROID", value: frequency(centroid), detail: "Spectral brightness")
                metric("ROLLOFF 85%", value: frequency(rolloff), detail: "Energy boundary")
                metric("FLATNESS", value: flatness.map { String(format: "%.3f", $0) } ?? "—",
                       detail: "Tonal ↔ noise")
                metric("SPECTRAL TILT", value: slope.map { String(format: "%+.1f dB/oct", $0) } ?? "—",
                       detail: "Low-to-high slope")
                metric("BANDWIDTH", value: frequency(bandwidth), detail: "Spectral spread")
                metric("SPECTRAL CREST", value: crest.map { String(format: "%.1f dB", $0) } ?? "—",
                       detail: "Peak-to-RMS")
                metric("SUB 25–80 Hz", value: decibels(subLevel), detail: "Sub-bass energy")
                metric("PRESENCE 2–8 kHz", value: decibels(presenceLevel), detail: "Presence energy")
            }
        }
        .padding(14)
        .background(Color(red: 0.055, green: 0.075, blue: 0.095),
                    in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.cyan.opacity(0.18), lineWidth: 1)
        }
        .accessibilityElement(children: .contain)
    }

    private var header: some View {
        HStack(spacing: 9) {
            Image(systemName: "waveform.path.ecg")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color.cyan)
                .frame(width: 30, height: 30)
                .background(Color.cyan.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
            VStack(alignment: .leading, spacing: 2) {
                Text("SPECTRAL ANALYZER")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .tracking(1.1)
                    .foregroundStyle(.white)
                Text("Live frequency-domain analysis")
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.48))
            }
            Spacer()
            HStack(spacing: 5) {
                Circle().fill(Color.green).frame(width: 6, height: 6)
                Text("LIVE FFT")
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .tracking(0.7)
                    .foregroundStyle(Color.green.opacity(0.9))
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(Color.green.opacity(0.09), in: Capsule())
        }
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 10, weight: .bold, design: .rounded))
            .tracking(1.0)
            .foregroundStyle(.white.opacity(0.72))
    }

    private func axisLabel(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 9, weight: .medium, design: .monospaced))
            .foregroundStyle(.white.opacity(0.42))
    }

    private func frequency(_ value: Float?) -> String {
        guard let value, value.isFinite, value > 0 else { return "—" }
        return value >= 1_000 ? String(format: "%.2f kHz", value / 1_000) : String(format: "%.0f Hz", value)
    }

    private func decibels(_ value: Float?) -> String {
        guard let value, value.isFinite else { return "—" }
        return String(format: "%.1f dBFS", value)
    }

    private func metric(_ title: String, value: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .tracking(0.55)
                .foregroundStyle(.white.opacity(0.48))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(value)
                .font(.system(.subheadline, design: .monospaced).weight(.semibold))
                .foregroundStyle(Color.cyan.opacity(0.96))
                .lineLimit(1)
                .minimumScaleFactor(0.72)
                .contentTransition(.numericText())
            Text(detail)
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.38))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, minHeight: 58, alignment: .leading)
        .padding(9)
        .background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 9))
        .overlay {
            RoundedRectangle(cornerRadius: 9)
                .stroke(Color.white.opacity(0.055), lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Lightweight display-only spectrum plot. It consumes the already-computed FFT snapshot.
private struct StudioSpectrumGraph: View {
    let spectrum: [Float]

    private let floorDB: Float = -90
    private let ceilingDB: Float = 0

    var body: some View {
        Canvas { context, size in
            guard size.width > 0, size.height > 0 else { return }

            let grid = Color.white.opacity(0.11)
            for division in 1...3 {
                let y = size.height * CGFloat(division) / 4
                var line = Path()
                line.move(to: CGPoint(x: 0, y: y))
                line.addLine(to: CGPoint(x: size.width, y: y))
                context.stroke(line, with: .color(grid), lineWidth: 0.6)
            }
            for division in 1...7 {
                let x = size.width * CGFloat(division) / 8
                var line = Path()
                line.move(to: CGPoint(x: x, y: 0))
                line.addLine(to: CGPoint(x: x, y: size.height))
                context.stroke(line, with: .color(Color.white.opacity(0.055)), lineWidth: 0.5)
            }

            let values = spectrum.filter(\.isFinite)
            guard values.count > 1 else { return }

            var curve = Path()
            for index in values.indices {
                let db = min(max(values[index], floorDB), ceilingDB)
                let normalized = CGFloat((db - floorDB) / (ceilingDB - floorDB))
                let point = CGPoint(x: CGFloat(index) / CGFloat(values.count - 1) * size.width,
                                    y: size.height * (1 - normalized))
                if index == values.startIndex {
                    curve.move(to: point)
                } else {
                    curve.addLine(to: point)
                }
            }

            var fill = curve
            fill.addLine(to: CGPoint(x: size.width, y: size.height))
            fill.addLine(to: CGPoint(x: 0, y: size.height))
            fill.closeSubpath()

            context.fill(fill, with: .linearGradient(
                Gradient(colors: [Color.cyan.opacity(0.30), Color.cyan.opacity(0.015)]),
                startPoint: .zero,
                endPoint: CGPoint(x: 0, y: size.height)
            ))
            context.stroke(curve, with: .color(Color.cyan), style: StrokeStyle(lineWidth: 1.7, lineCap: .round, lineJoin: .round))
        }
        .background(Color.black.opacity(0.32), in: RoundedRectangle(cornerRadius: 9))
        .clipShape(RoundedRectangle(cornerRadius: 9))
        .overlay {
            RoundedRectangle(cornerRadius: 9)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        }
        .accessibilityLabel("Live spectrum graph, decibel scale from minus 90 to zero dBFS")
    }
}
