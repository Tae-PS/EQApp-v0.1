# EQApp 2.3 — Development Inventory and Source Audit

อัปเดต: 2026-12-15  
Target repository: `Tae-PS/EQApp-v0.1`  
Development branch: `fix/eqapp-2.3-build-pipeline`  
Pull request: #3 (Draft; ยังไม่ merge)  
Reference repository: `Tae-PS/EQAppT`  
Reference branch ที่ต้องตรวจต่อ: `feature/eqapp-next-3-2`  
Release metadata target: **2.3 (build 23)**

> **Correction:** `EQApp-iOS-complete.zip` เป็น source archive รุ่นแรก/legacy baseline ไม่ใช่ source ล่าสุดของ EQApp และห้ามใช้เป็นฐานหลักของ 2.3 โดยอัตโนมัติ เอกสารฉบับนี้แก้สถานะดังกล่าวแล้ว

## 1. Source hierarchy — แหล่งข้อมูลที่ถูกต้อง

| ลำดับ | Repository / Path | หน้าที่ / สถานะ |
|---|---|---|
| 1 | `Tae-PS/EQAppT` — `feature/eqapp-next-3-2` | แหล่งอ้างอิง Source Code และฟังก์ชันรุ่นต่อยอดที่ต้อง audit ก่อนนำมารวม |
| 2 | `Tae-PS/EQAppT` — `main` และ branches `feature/eqapp-next-3-0`, `feature/eqapp-next-3-1`, `feature/eqapp-audio-suite-200`, `feature/eqapp-ui-dsp-redesign`, `feature/stereo-graphic-eq-v2.6` | แหล่งเปรียบเทียบเพื่อแยกฟังก์ชัน/การเปลี่ยนแปลงที่มีอยู่ในแต่ละรุ่น |
| 3 | `Tae-PS/EQApp-v0.1` — `fix/eqapp-2.3-build-pipeline` | Repository เป้าหมายสำหรับประกอบและพัฒนา release 2.3 |
| Legacy only | `EQApp-iOS-complete.zip` ในทั้งสอง repositories | ไฟล์รุ่นแรก ใช้ตรวจ regression/เทียบประวัติเท่านั้น ไม่ใช่ source of truth ล่าสุด |
| Supporting docs | `FEATURES_TH.md`, `DSP_CONSOLE_FEATURES_TH.md`, `DUAL_PLAYER_ARCHITECTURE_TH.md`, `docs/AUDIO_SUITE_220_ROADMAP_TH.md` | ใช้ประกอบการทำ feature inventory ไม่แทน source code |

### 1.1 สิ่งที่ตรวจพบจาก GitHub ณ 2026-12-15
- `EQAppT/feature/eqapp-next-3-2` HEAD: `b7a8cb9299a4127a1a294da6e1c3ba443e093150`, commit message `ci: trigger EQApp 3.2 unsigned IPA build`, วันที่ 2026-12-15 00:34:25 UTC
- Branch 3.2 อยู่ข้างหน้า `EQAppT/main` 174 commits; branch 3.1 อยู่ข้างหน้า 152 commits; branch 3.0 อยู่ข้างหน้า 138 commits (ผล compare ณ เวลาตรวจ)
- Branch 3.2 tree มี Swift 110 ไฟล์ แต่ Source Code ที่เห็นจำนวนมากอยู่ใต้ `.source-review/` จึงต้องตรวจว่าเป็น source snapshot/review copy หรือถูกใช้เป็น input ใน build workflow จริง ก่อนนำมาเป็น source สำหรับ release
- `EQApp-v0.1/fix/eqapp-2.3-build-pipeline` มี ZIP รุ่นแรก, docs, patch scripts และโมดูล DSP ที่เพิ่มใหม่ แต่ tree ที่ตรวจยังไม่แสดง source app เต็มชุดในตำแหน่ง root แบบเดียวกับ source snapshot ใน EQAppT
- ดังนั้น **ยังไม่ถือว่าการรวม Source Code ล่าสุดจาก EQAppT เข้า EQApp-v0.1 เสร็จแล้ว** ต้องทำ source audit และนำเข้าจาก revision ที่ตรวจสอบแล้ว

## 2. Source architecture ที่ต้อง audit จาก EQAppT
รายการ path ต่อไปนี้ยืนยันว่ามีอยู่ใน source snapshot ของ EQAppT 3.2 แต่ยังต้องตรวจการใช้งานจริง/target membership ก่อน port:

### App / Models / Services
- `.source-review/App/*`
- `.source-review/Models/*`
- `.source-review/Services/*`
- `.source-review/Sources/*`

### Audio Engine / DSP
- `.source-review/Audio/AudioEngineManager.swift`
- `.source-review/Audio/Analyzer/*`
- `.source-review/Audio/DSP/BiquadMath.swift`
- `.source-review/Audio/DSP/DynamicsCore.swift`
- `.source-review/Audio/DSP/DynamicsMath.swift`
- `.source-review/Audio/DSP/EffectsCore.swift`
- `.source-review/Audio/DSP/EffectModules.swift`
- `.source-review/Audio/DSP/LookaheadLimiterCore.swift`
- `.source-review/Audio/DSP/MultibandSplitter.swift`
- `.source-review/Audio/DSP/ParameterSmoother.swift`
- `.source-review/Audio/Nodes/DynamicsKernel.swift`
- `.source-review/Audio/Nodes/DynamicsNode.swift`
- `.source-review/Audio/Nodes/EffectsNode.swift`
- `.source-review/Audio/Nodes/GraphicEQNode.swift`
- `.source-review/Audio/Nodes/ParametricEQNode.swift`
- `.source-review/Audio/FIRConvolver.swift`
- `.source-review/Audio/LinearPhaseEQ.swift`
- `.source-review/Audio/LoudnessCompensation*.swift`

### UI / Tests
- `.source-review/UI/Analyzer/*`
- `.source-review/UI/Dynamics/*`
- `.source-review/UI/EQ/*`
- `.source-review/UI/Effects/*`
- `.source-review/UI/Library/*`
- `.source-review/UI/Player/*`
- `.source-review/UI/Presets/*`
- `.source-review/UI/Web/*`
- `.source-review/Tests/*`

**ข้อควรระวัง:** การมีไฟล์ใน `.source-review` ไม่ได้พิสูจน์ว่าไฟล์เหล่านั้นเป็น source input ของ workflow ที่สร้าง IPA ต้องตรวจ `project.yml`, workflow, scripts และ archive extraction path ก่อน

## 3. ฟังก์ชันที่ต้องเก็บรักษาและตรวจเทียบ
ใช้ source code ของ EQAppT branch ที่ผ่าน audit เป็นหลักในการสร้างรายการจริง; ห้ามอาศัยชื่อในเอกสารเพียงอย่างเดียว

- Music library, local files, online sources, queue, playback controls และ Now Playing
- Graphic EQ, Parametric EQ, stereo L/R, channel modes และ response graph
- FIR / Linear-phase EQ และ latency reporting
- AutoEQ parser/catalog, preset store และ per-track settings
- Dynamics / Compressor, Multiband, Lookahead Limiter และ Dynamics UI
- Effects modules / DSP Console / DSP graph
- Analyzer / FFT / Level meters / Loudness
- Measurement / test signal generation
- Sleep timer, Share Extension และ iOS integration
- YouTube WebView และ source handling โดยต้องระบุข้อจำกัด routing ของเสียงอย่างถูกต้อง

ห้ามสร้าง AVAudioEngine, audio tap หรือ DSP path ซ้ำ หากมี implementation ที่ใช้งานได้อยู่แล้วใน source ที่เลือก

## 4. Advanced DSP modules ที่เพิ่มใน EQApp-v0.1
| Module | Path | สถานะ |
|---|---|---|
| DSP Toolkit | `modules/v3/AdvancedDSPToolkit.swift` | เพิ่มใน target branch; ต้องตรวจ overlap กับ DSP utilities ใน EQAppT |
| Spectral Analysis | `modules/v3/AdvancedDSPAnalysis.swift` | เพิ่มใน target branch; ต้องเทียบกับ Analyzer/FFT เดิม |
| Analyzer Insights UI | `modules/v3/AdvancedDSPInsightsView.swift` | เพิ่มใน target branch; ยังต้องตรวจ compile และ data contract |
| Compressor Core | `modules/v3/AdvancedDSPDynamics.swift` | เพิ่มใน target branch; ยังไม่ route เข้า live AudioEngine |

### 4.1 DSP Toolkit / Analysis
Toolkit มี finite sanitation, clamp, dB/linear conversion, peak/RMS/DC/crest/correlation, DC removal, normalization, fade, soft clip, mono/stereo width และ mid/side transforms

Analysis มี dominant frequency, centroid, bandwidth, 85% rolloff, flatness, spectral crest, band level, spectral flux และ spectral slope

ก่อนรวม ต้องตรวจว่าฟังก์ชันเหล่านี้ซ้ำกับ `BiquadMath`, `DynamicsMath`, `FFTAnalyzer`, `LevelMeter` หรือ utilities ใน EQAppT หรือไม่ และเลือก implementation เดียวที่เหมาะสม

### 4.2 Analyzer Insights UI
- แสดง centroid, rolloff, flatness, spectral tilt, bandwidth, spectral crest, Sub energy และ Presence energy
- ออกแบบให้ใช้ snapshot/FFT ที่มีอยู่แล้ว
- ต้องตรวจชื่อ type และ data contract กับ Analyzer ของ source revision ที่เลือก
- ห้ามติดตั้ง tap/engine เพิ่ม

### 4.3 Compressor DSP Core
- threshold, ratio, soft knee, attack, release, makeup gain
- stereo-linked และ independent L/R detector
- เก็บ detector state ต่อเนื่องข้าม blocks
- sanitize configuration ต่อ block
- ยังไม่เชื่อม live AudioEngine และยังไม่มี live controls / gain-reduction meter
- array-based API ต้องประเมิน allocation และ real-time safety ก่อนเชื่อม render callback

## 5. Target repository integration pipeline
Repository เป้าหมาย: `Tae-PS/EQApp-v0.1`, branch `fix/eqapp-2.3-build-pipeline`

มี patch scripts v22–v38, release metadata script และ workflow สำหรับสร้าง Unsigned IPA อย่างไรก็ตาม workflow ที่แตก ZIP รุ่นแรกแล้ว apply patches เป็น pipeline เดิมที่ต้องปรับหลังเลือก source revision ใหม่ ไม่ควรถือว่าการรัน patch บน ZIP รุ่นแรกจะได้ source ล่าสุดโดยอัตโนมัติ

ก่อน build:
1. Pin source revision ที่เลือกจาก EQAppT ด้วย commit SHA
2. ตรวจว่า `.source-review` เป็น source snapshot จริงหรือไม่ และหา build input ที่ authoritative
3. เปรียบเทียบ file manifest และ source diff ของทุก branch ที่เกี่ยวข้อง
4. สร้าง source bundle ที่ตรวจสอบย้อนกลับได้ แล้วนำเข้า target branch
5. รวม patch ใหม่เฉพาะที่ไม่ซ้ำกับ source และรักษา regression tests
6. ปรับ workflow ให้ build จาก source bundle/revision ที่ pin แล้ว ไม่ใช้ legacy ZIP เป็นฐานหลัก
7. ตรวจ XcodeGen target membership, Share Extension, deployment target และ bundle identifiers
8. รัน iOS Simulator tests, unsigned archive, IPA package verification และ upload artifacts

## 6. ผลตรวจสอบที่มีหลักฐาน
- EQApp-v0.1 branch มี DSP modules และ patch scripts ตาม tree ที่ตรวจ
- EQAppT branch 3.2 มี source-review snapshot 110 Swift files; source build authority ยังต้องยืนยัน
- Advanced DSP Toolkit/Analysis เคยผ่าน Swift 6.2 Linux type-check และ 19 module tests ใน local Swift Package harness
- Compressor เคยผ่าน 11/11 tests ใน local Swift 6.2 Linux harness โดยใช้ compatible utility stub; ไม่ใช่ iOS integration test
- ยังไม่มีหลักฐานยืนยัน Xcode build, iOS Simulator tests, device archive หรือ IPA สำเร็จสำหรับ target 2.3
- SwiftUI Analyzer view ยังต้องผ่าน Xcode/iOS SDK compile และ device verification

## 7. งานถัดไปก่อนเรียกว่า EQApp 2.3 พร้อม Release
1. Audit EQAppT 3.2 source tree และ workflow เพื่อยืนยัน build source ที่แท้จริง
2. ตรวจ commit/file differences ระหว่าง 3.0, 3.1, 3.2, audio-suite และ UI redesign branches
3. สร้าง canonical manifest ของ source, assets, project config, tests และ extensions
4. เปรียบเทียบ source ล่าสุดกับ legacy ZIP เพื่อแยกไฟล์ใหม่/เปลี่ยน/ถูกลบ
5. นำ source ที่ผ่าน audit เข้าสู่ EQApp-v0.1 โดยไม่สูญเสียฟังก์ชัน 2.2 และไม่สร้าง DSP ซ้ำ
6. ตรวจ AudioEngine/DynamicsNode และรวม Compressor เฉพาะเมื่อมีเหตุผลทาง DSP และ real-time safety
7. ตรวจ target membership และ run iOS Simulator tests / unsigned device archive / IPA validation
8. ทดสอบ playback, EQ L/R, presets, channel matrix, analyzer, CPU, memory, latency, glitches, clipping และ numerical stability
9. ตรวจข้อจำกัด YouTube WebView, DRM และ system-wide EQ ให้สื่อสารตรงกับความสามารถจริง

## 8. Release guardrails
- ทำงานบน `fix/eqapp-2.3-build-pipeline` และ PR #3 เท่านั้น
- ห้าม merge เข้า `main` จนกว่าจะได้รับคำสั่งชัดเจน
- อย่าอ้างว่า Compressor/Multiband/Limiter ใช้งานจริงได้จาก UI จนกว่าจะตรวจ signal routing
- อย่าอ้างว่า build/IPA ผ่านหากไม่มี successful GitHub Actions run และ artifact ที่ตรวจสอบได้
- เป้าหมาย package คือ unsigned IPA; การติดตั้งบน iPhone ยังต้องมี signing/install path ที่รองรับ

---
เอกสารนี้เป็น source audit inventory และ integration checklist ไม่ใช่การรับรองว่า EQApp 2.3 ผ่าน release validation แล้ว
