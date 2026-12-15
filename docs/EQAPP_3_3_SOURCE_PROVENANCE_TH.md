# EQApp 3.3 Complete — Source Provenance

Updated: 2026-12-15

## Release assembly inputs

- Target repository: `Tae-PS/EQApp-v0.1`
- Integration branch: `release/eqapp-3.3-complete`
- Upstream reference: `Tae-PS/EQAppT`
- Upstream reference branch: `feature/eqapp-next-3-2`
- Audited upstream branch HEAD: `b7a8cb9299a4127a1a294da6e1c3ba443e093150`
- Upstream successful unsigned IPA workflow run: [49430296172](https://github.com/Tae-PS/EQAppT/actions/runs/49430296172)
- Upstream artifact: `EQApp-v3.2-Unsigned-IPA`, 4,123,467 bytes, SHA-256 `ad5fa6912a2d360a44b8d2bbaa89c8ecb1c292fe8f55ed21e0970c34e8a9b75c`
- Legacy base archive: `EQApp-iOS-complete.zip`
- Verified Git blob SHA-1 of the legacy archive in both repositories: `0051d4d7a0c6caef4a2d6ca5af50982ee60195b0`

## Why the legacy archive is present

The ZIP is the original/legacy baseline, not the latest source tree. The upstream EQAppT 3.2 build workflow also starts from this exact archive and reconstructs its newer build source by applying the ordered patch chain. A successful upstream build at the pinned 3.2 branch revision confirms that this reconstruction recipe can produce an unsigned IPA. The ZIP must never be described as the latest source by itself.

## Ordered integration chain

The target build replays the upstream patch sequence:
`patch_v22.py`, `patch_v23.py`, `patch_v24.py`, `patch_v25.py`, `patch_v26.py`, `patch_share_extension.py`, `patch_xcode_compat.py`, `patch_v28.py`, `patch_v29.py`, `patch_v30.py`, `patch_v31.py`, `patch_v32.py`, `patch_v33.py`, `patch_v34.py`, `patch_v35.py`, and `patch_v36.py`.

It then applies the target-repository additions:
- `patch_v37.py`: inserts the advanced spectral insights panel into the existing analyzer UI.
- `patch_v38.py`: adds the advanced compressor DSP core and its tests.

Finally, `set_release_version.py` sets app and Share Extension metadata to version 3.3 / build 33.

## Validation gates

The EQApp 3.3 workflow must:
1. Verify the exact legacy archive blob SHA before extraction.
2. Apply the complete ordered patch chain and verify required source/test files.
3. Generate the Xcode project and list the scheme.
4. Run the iOS Simulator unit-test suite.
5. Build the generic iOS device Release archive without signing.
6. Package an unsigned IPA and validate ZIP integrity, executable, bundle identifier, version/build, and embedded Share Extension metadata.
7. Upload IPA, app bundle, test log, and Xcode build log as workflow artifacts.

## Important feature boundary

The v3.8 compressor module is included as DSP source and regression tests. It is not yet connected to the live AudioEngine signal path, so this release must not claim that the new compressor controls audio playback until integration and real-time safety are separately verified. The existing compressor/dynamics functionality already present in the upstream app remains part of the application.

## Status

A successful upstream EQApp 3.2 unsigned IPA run exists. The integrated EQApp 3.3 build in this repository is pending its own Xcode/Simulator validation. No 3.3 IPA is considered complete until the target workflow produces and verifies its artifact.
