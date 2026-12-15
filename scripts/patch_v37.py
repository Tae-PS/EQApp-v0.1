from pathlib import Path

panel = Path("UI/Analyzer/AnalyzerPanel.swift")
if not panel.is_file():
    raise SystemExit("AnalyzerPanel.swift not found")
source = panel.read_text(encoding="utf-8")

anchor = '                    LoudnessView(level: snap.level) { analyzer.resetLoudness() }'
addition = anchor + '\n                    AdvancedDSPInsightsView(snapshot: snap)'
if "AdvancedDSPInsightsView(snapshot: snap)" not in source:
    if source.count(anchor) != 1:
        raise SystemExit("AnalyzerPanel: expected exactly one LoudnessView insertion anchor")
    source = source.replace(anchor, addition, 1)
    panel.write_text(source, encoding="utf-8")

required = [
    Path("Audio/AdvancedDSPToolkit.swift"),
    Path("Audio/AdvancedDSPAnalysis.swift"),
    Path("UI/Analyzer/AdvancedDSPInsightsView.swift"),
    Path("Tests/AdvancedDSPToolkitTests.swift"),
    Path("Tests/AdvancedDSPAnalysisTests.swift"),
]
missing = [str(path) for path in required if not path.is_file()]
if missing:
    raise SystemExit("Advanced DSP integration files missing: " + ", ".join(missing))

print("EQApp analyzer now displays live spectral centroid, 85% rolloff, flatness, and spectral tilt")
