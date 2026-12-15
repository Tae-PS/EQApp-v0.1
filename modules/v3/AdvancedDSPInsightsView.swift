import SwiftUI

/// Read-only spectral diagnostics derived from the same FFT snapshot shown above.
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
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("SPECTRAL INSIGHTS", systemImage: "waveform.path.ecg")
                    .font(.caption.bold())
                Spacer()
                Text("LIVE FFT").font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundStyle(.secondary)
            }
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                metric("CENTROID", value: frequency(centroid), detail: "ความสว่างโดยรวม")
                metric("ROLLOFF 85%", value: frequency(rolloff), detail: "ขอบเขตพลังงานหลัก")
                metric("FLATNESS", value: flatness.map { String(format: "%.3f", $0) } ?? "—",
                       detail: "0 = โทน / 1 = noise")
                metric("SPECTRAL TILT", value: slope.map { String(format: "%+.1f dB/oct", $0) } ?? "—",
                       detail: "แนวโน้มเสียงต่ำ–สูง")
                metric("BANDWIDTH", value: frequency(bandwidth), detail: "การกระจายของความถี่")
                metric("SPECTRAL CREST", value: crest.map { String(format: "%.1f dB", $0) } ?? "—",
                       detail: "ยอดเทียบค่าเฉลี่ย")
                metric("SUB 25–80 Hz", value: decibels(subLevel), detail: "พลังงานย่านซับเบส")
                metric("PRESENCE 2–8 kHz", value: decibels(presenceLevel), detail: "พลังงานย่าน Presence")
            }
        }
        .padding(12)
        .background(Color.secondary.opacity(0.10), in: RoundedRectangle(cornerRadius: 10))
        .accessibilityElement(children: .contain)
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
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.system(size: 9, weight: .bold, design: .rounded))
                .foregroundStyle(.secondary)
            Text(value).font(.system(.subheadline, design: .monospaced).bold())
                .lineLimit(1).minimumScaleFactor(0.75)
            Text(detail).font(.caption2).foregroundStyle(.secondary)
                .lineLimit(1).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(9)
        .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 8))
    }
}
