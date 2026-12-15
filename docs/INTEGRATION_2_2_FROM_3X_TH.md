# EQApp 2.2 — Integration from EQAppT 3.x

This branch integrates the feature patch stack from `Tae-PS/EQAppT` branch
`feature/eqapp-next-3-2` (source commit `b7a8cb9299a4127a1a294da6e1c3ba443e093150`)
into the existing EQApp complete source archive.

## Release policy
- Product version: **2.2**
- Build number: **22**
- Bundle identifier remains `com.eqapp.player.taeiiz`.
- The selected 2.x and 3.x feature patches are applied to the complete source archive during CI.
- The resulting application keeps the requested 2.2 release identity while carrying the integrated feature set from the selected 3.x patch stack.

## Integrated patch sequence
`patch_v22` through `patch_v26`, Share Extension and Xcode compatibility,
then `patch_v28` through `patch_v35`, idempotency checks, and `patch_v36`.
The final metadata step resets app and Share Extension version values to 2.2 (22).

## Build and verification
The GitHub Actions workflow generates the Xcode project, runs unit tests on an available
iPhone simulator, archives for generic iOS device without signing, and packages both
an unsigned IPA and an exported .app ZIP. This branch does not change `main`.

## Important
YouTube WebView playback remains a separate audio path unless the implementation
explicitly routes its audio through the app's supported audio pipeline. iOS does not
allow an app to apply its DSP to arbitrary audio playing in other apps.
