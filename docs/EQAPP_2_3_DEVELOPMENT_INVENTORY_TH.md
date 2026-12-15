# EQApp 2.3 — Development Inventory and Integration Readiness

อัปเดต: 2026-12-15  
Repository: `Tae-PS/EQApp-v0.1`  
Development branch: `fix/eqapp-2.3-build-pipeline`  
Pull request: #3 (Draft; ยังไม่ merge)  
Release metadata target: **2.3 (build 23)**

เอกสารนี้เป็นบัญชีรายการไฟล์ต้นทาง โมดูล DSP ชุดทดสอบ และสคริปต์รวมฟีเจอร์ที่เตรียมไว้สำหรับพัฒนา EQApp 2.3 โดยแยกสถานะ “มีไฟล์แล้ว”, “ถูกนำเข้าใน workflow”, “ผ่านการทดสอบเฉพาะส่วน” และ “ยังไม่เชื่อมกับระบบเสียงจริง” ออกจากกันอย่างชัดเจน

## 1. Source of truth และฐานแอป

| รายการ | Path | หน้าที่ / สถานะ |
|---|---|---|
| Complete iOS source archive | `EQApp-iOS-complete.zip` | ฐานโปรเจกต์ iOS ที่ workflow แตกไฟล์เพื่อประกอบแอป |
| Main feature inventory | `FEATURES_TH.md` | สรุปฟังก์ชันเดิมและข้อจำกัด |
| DSP console notes | `DSP_CONSOLE_FEATURES_TH.md` | เอกสารฟีเจอร์ DSP console |
| Dual player architecture | `DUAL_PLAYER_ARCHITECTURE_TH.md` | เอกสารสถาปัตยกรรม player |
| Integration roadmap | `docs/INTEGRATION_2_2_FROM_3X_TH.md` | บันทึกแนวทางรวมฐาน 2.x กับฟีเจอร์ 3.x |
| Full audio suite roadmap | `docs/AUDIO_SUITE_220_ROADMAP_TH.md` | Roadmap ฟังก์ชันชุดเสียง |

ฐานสถาปัตยกรรมที่ต้องรักษา: SwiftUI + MVVM, AVAudioEngine ที่มีอยู่เดิม, XcodeGen และ deployment target iOS 16 ตามข้อมูลโปรเจกต์ ห้ามสร้าง AVAudioEngine หรือ install audio tap เพิ่มเพื่อรองรับ Analyzer/Compressor โดยไม่จำเป็น

## 2. ฟังก์ชันเดิมที่ต้องรักษาจากฐานแอป

รายการต่อไปนี้เป็นขอบเขตฟังก์ชันที่ระบุไว้ใน feature inventory/roadmap และต้องทำ regression check ระหว่างรวมเวอร์ชัน:

- Music library, Files import, bookmark, queue, shuffle/repeat, previous/next และ Lock Screen controls
- Graphic EQ หลายจำนวนแบนด์, preamp, bypass และการปรับ L/R
- Parametric EQ, response graph และ channel targeting
- Linear-phase FIR EQ และ latency reporting
- AutoEq lookup/import/export และ preset management
- Stereo preset, per-track EQ state, undo/redo
- Dynamics / Multiband / Limiter / clipping protection ที่มีอยู่ในฐาน source
- Loudness analysis/normalization/compensation
- Spectrum Analyzer, RMS/Peak meters และ sleep timer
- Share Extension และการทำงานร่วมกับ iOS

ข้อจำกัดแพลตฟอร์ม: EQApp ประมวลผลเสียงที่ route ผ่าน AudioEngine ของตัวเองเท่านั้น เสียง YouTube WKWebView ไม่อยู่ใน DSP path และ Apple Music ที่มี DRM อาจ route เข้า AudioEngine ไม่ได้

## 3. Advanced DSP modules ที่จัดเก็บใน repository

| Module | Source | Tests | สถานะ |
|---|---|---|---|
| DSP Toolkit | `modules/v3/AdvancedDSPToolkit.swift` | `modules/v3/AdvancedDSPToolkitTests.swift` | มี utilities, metrics และ safe transforms |
| Spectral Analysis | `modules/v3/AdvancedDSPAnalysis.swift` | `modules/v3/AdvancedDSPAnalysisTests.swift` | มี frequency-domain metrics |
| Analyzer Insights UI | `modules/v3/AdvancedDSPInsightsView.swift` | ตรวจผ่าน iOS/Xcode build ภายหลัง | เพิ่ม UI อ่านค่าจาก AnalyzerSnapshot เดิม |
| Compressor Core | `modules/v3/AdvancedDSPDynamics.swift` | `modules/v3/AdvancedDSPDynamicsTests.swift` | DSP foundation; ยังไม่ route เข้า live AudioEngine |

### 3.1 DSP Toolkit
- finite-value sanitation และ clamp
- dB ↔ linear conversion
- Peak, RMS, DC offset, crest factor, zero-crossing rate, stereo correlation
- DC removal, peak normalization, fade in/out
- soft clipping, mono mix, stereo width และ mid/side utilities

### 3.2 Spectral Analysis
- dominant frequency
- spectral centroid และ bandwidth
- 85% spectral rolloff
- spectral flatness และ crest
- band level
- spectral flux
- spectral slope (dB/octave)

### 3.3 Analyzer Insights UI
- แสดง 8 metrics: centroid, rolloff, flatness, spectral tilt, bandwidth, spectral crest, Sub 25–80 Hz และ Presence 2–8 kHz
- ใช้ `AnalyzerSnapshot` และ FFT spectrum ที่มีอยู่แล้ว
- เป็น read-only diagnostics; graph เป็น display-only
- ห้ามเพิ่ม engine, tap หรือ render-thread analysis path ใหม่

### 3.4 Compressor DSP Core
- threshold, ratio, soft knee, attack, release และ makeup gain
- stereo-linked และ independent L/R detector
- เก็บ detector state ต่อเนื่องข้าม audio blocks
- sanitize configuration หนึ่งครั้งต่อ block
- มี finite sample sanitation
- **ยังไม่เชื่อม live AudioEngine, ยังไม่มี active controls หรือ live gain-reduction meter**
- ใช้ array-based block API ในขณะนี้ ต้องประเมินการต่อกับ render callback จริง, allocation และ real-time safety ก่อนใช้งานจริง

## 4. Integration scripts และลำดับ workflow

ไฟล์สคริปต์อยู่ใน `scripts/`:

- `patch_v22.py`, `patch_v23.py`, `patch_v24.py`, `patch_v25.py`, `patch_v26.py`
- `patch_share_extension.py`
- `patch_xcode_compat.py`
- `patch_v28.py` ถึง `patch_v38.py`
- `set_release_version.py`

Workflow: `.github/workflows/eqapp-2.2-integrated.yml` (ชื่อ workflow ภายในถูกปรับเป็น EQApp 2.3 Integrated Unsigned IPA)

ลำดับปัจจุบัน:
1. checkout source branch และติดตั้ง XcodeGen บน macOS runner
2. ตรวจและแตก `EQApp-iOS-complete.zip`
3. เรียก patch scripts ตามลำดับที่ประกาศไว้ โดยแต่ละ patch ต้องถูกเรียกครั้งเดียว
4. ตั้ง app และ Share Extension metadata เป็น 2.3 / build 23
5. ตรวจว่ามี DSP sources และ tests ที่จำเป็น
6. สร้าง Xcode project ด้วย XcodeGen
7. รัน iOS Simulator unit tests
8. สร้าง unsigned iOS device archive
9. package และตรวจ unsigned IPA, bundle ID, version/build และ embedded Share Extension
10. upload IPA, app bundle และ build logs เป็น Actions artifacts

## 5. ผลตรวจสอบที่มีหลักฐาน

- Advanced DSP Toolkit/Analysis: เคยผ่าน Swift 6.2 Linux type-check และชุดทดสอบเฉพาะโมดูล 19 tests ผ่านใน local Swift Package harness
- Compressor: 11/11 tests ผ่านใน local Swift 6.2 Linux Swift Package harness
- ข้อจำกัดของ compressor test harness: production compressor source ถูกตรวจเทียบกับ utility interface แบบ compatible stub ใน harness; ไม่ใช่การทดสอบ iOS app integration
- Workflow และ release metadata: ตรวจสอบ source-level patch order และค่า 2.3 (23)
- **ยังไม่มีหลักฐานยืนยัน Xcode project build, iOS Simulator tests, device archive หรือ IPA สำเร็จ**
- SwiftUI Analyzer view ยังต้องผ่าน Xcode/iOS SDK compile และ device verification

## 6. งานที่ยังต้องทำก่อนเรียกว่า EQApp 2.3 พร้อม Release

1. ตรวจ source archive ที่แตกออกมาและทำ source-level audit ของ AudioEngine/DynamicsNode/processing graph จริง
2. เปรียบเทียบฟังก์ชันฐาน 2.2 กับ patch ทุกตัว เพื่อป้องกันไฟล์หรือฟังก์ชันตกหล่น/ซ้ำ
3. เชื่อม Compressor เข้ากับ existing AudioEngine path โดยไม่สร้าง engine/tap ใหม่ และไม่ allocate ใน render callback
4. เพิ่ม live controls และ gain-reduction meter หลังยืนยัน routing และ real-time safety เท่านั้น
5. ตรวจ target membership ของ XcodeGen รวม Share Extension
6. รัน iOS Simulator tests, unsigned device archive และ IPA verification บน macOS runner
7. ทดสอบ playback, EQ L/R, presets, channel matrix, analyzer, CPU, memory, latency, glitches, clipping และ numerical stability บนอุปกรณ์จริง
8. ตรวจว่า YouTube/DRM/system-wide EQ ไม่ถูกสื่อสารเกินความสามารถจริงของแอป

## 7. Release guardrails

- ทำงานบน `fix/eqapp-2.3-build-pipeline` และ PR #3 เท่านั้นในระยะนี้
- ห้าม merge เข้า `main` จนกว่าจะได้รับคำสั่งชัดเจน
- อย่าระบุว่า Compressor, Multiband หรือ Limiter ใช้งานจริงได้จาก UI จนกว่าจะตรวจ signal routing
- อย่าระบุว่า build/IPA ผ่านหากไม่มี successful GitHub Actions run และ artifact ที่ตรวจสอบได้
- เป้าหมาย package คือ unsigned IPA; ต้องมี signing/install step ที่เข้ากันได้ก่อนติดตั้งลง iPhone

---
เอกสารนี้เป็น inventory และ integration checklist ไม่ใช่การรับรองว่าเวอร์ชัน 2.3 ผ่าน release validation แล้ว
