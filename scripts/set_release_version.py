from pathlib import Path
import plistlib
import re

project = Path("project.yml")
if not project.is_file():
    raise SystemExit("project.yml not found")
text = project.read_text(encoding="utf-8")

values = {
    "CFBundleShortVersionString": '"2.2"',
    "CFBundleVersion": '"22"',
    "MARKETING_VERSION": '"2.2"',
    "CURRENT_PROJECT_VERSION": '"22"',
}
for key, value in values.items():
    pattern = re.compile(rf"(?m)^(\\s*{re.escape(key)}:\\s*)[^\\n#]+")
    text, count = pattern.subn(lambda m: m.group(1) + value, text)
    if count < 1:
        raise SystemExit(f"Could not set {key} in project.yml")
project.write_text(text, encoding="utf-8")

extension = Path("ShareExtension/Info.plist")
if not extension.is_file():
    raise SystemExit("ShareExtension/Info.plist not found")
data = plistlib.loads(extension.read_bytes())
data["CFBundleShortVersionString"] = "2.2"
data["CFBundleVersion"] = "22"
extension.write_bytes(plistlib.dumps(data, fmt=plistlib.FMT_XML, sort_keys=False))

for key, expected in [("CFBundleShortVersionString", '"2.2"'), ("CFBundleVersion", '"22"')]:
    found = re.findall(rf"(?m)^\\s*{re.escape(key)}:\\s*([^\\n#]+)", text)
    if not found or any(v.strip() != expected for v in found):
        raise SystemExit(f"Version mismatch for {key}: {found}")
check = plistlib.loads(extension.read_bytes())
if check.get("CFBundleShortVersionString") != "2.2" or check.get("CFBundleVersion") != "22":
    raise SystemExit("Share Extension version metadata mismatch")
print("EQApp release metadata set and verified: 2.2 (22), including Share Extension")
