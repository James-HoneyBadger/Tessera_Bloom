# Initial qualification
- Engine: still life, oscillator, glider, edge wrapping, isolated cell death,
  all seeds, reset, age saturation, starter garden.
- iPhone and iPad: install and launch in an isolated simulator, then real hardware.
- Tap and drag all seeds; pause/resume; fresh/empty garden; rotate; background/foreground.
- Check VoiceOver, Dynamic Type, Reduce Motion, contrast, and touch targets.
- Ask an everyday user to try the app without explanation.
- Do not submit until device and usability tests pass.

## 2026-12-18 initial results
- Engine regression harness: passed all listed checks.
- Xcode 27.3: arm64 iOS Simulator Debug build passed.
- Xcode 27.3: unsigned arm64 iOS device Debug build passed.
- No simulator interaction, physical-device, or App Store checks yet.

## 2026-12-18 — 1.0 build 1 release candidate
- Engine harness: pass, including save round-trip, rejected corrupted and
  wrong-dimension data, still life, oscillator, glider, wrapping, seed and
  age checks.
- iOS and watchOS release build: pass, Xcode 27.3.
- iPhone simulator UI test: pass (one test, zero failures): pause, clear,
  choose Wander, plant, relaunch/restore, resume.
- iPhone and Watch initial launch/relaunch: pass.
- Final simulator screenshots: iPhone 1320x2868, iPad 2064x2752,
  Watch 416x496; visually reviewed.
- Final release archive: signed and verified, includes Watch companion,
  correct identifiers, version and privacy manifest.
- App Store export: pass after isolating the system rsync PATH; SHA-256
  e1b52e1fed0768a04cee319fefd844df96b639b5bb7057a888046ae2f7f404e0.
  IPA integrity and both Apple Distribution signatures verified.
- Physical iPhone: development app installed. Launch was blocked by lock
  screen; hands-on verification remains.
- Physical Watch: first install blocked by provisioning profile. Targeted
  Watch-device development provisioning build passed; install and launch
  confirmed on physical Apple Watch Series 12. Hands-on touch test pending.
- Pending: hands-on physical device, VoiceOver/Dynamic Type/rotation and
  real-world usability check; store record, pricing and age questionnaire,
  Apple processing/validation. No upload or submission performed.

The store screenshot originals are in Docs/Screenshots. The archive, IPA,
test results and build logs are retained on the Studio external SSD under
Build-Cache/PatternGarden. Distribution artifacts are not in public Git.

## Public branding update
The screenshots in Docs/Screenshots now show the renamed Tessera Bloom
refinement candidate (captured in simulator QA). They supersede the older
brand screenshots and are not evidence of a new test of this source branch.
Historical test results above are preserved.
