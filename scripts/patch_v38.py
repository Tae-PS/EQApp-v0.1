from pathlib import Path
import shutil

root = Path(__file__).resolve().parent.parent
project = Path.cwd()
files = {
    root / "modules/v3/AdvancedDSPDynamics.swift": project / "Audio/AdvancedDSPDynamics.swift",
    root / "modules/v3/AdvancedDSPDynamicsTests.swift": project / "Tests/AdvancedDSPDynamicsTests.swift",
}
for source, destination in files.items():
    if not source.is_file():
        raise SystemExit(f"Missing v3.8 source: {source}")
    destination.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(source, destination)
print("EQApp v3.8 compressor DSP core and tests installed")
