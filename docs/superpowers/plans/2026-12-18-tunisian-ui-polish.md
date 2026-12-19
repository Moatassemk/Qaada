# Tunisian UI & Quick Party Polish Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Refine the Tunisian visual identity across Gameplay and Night Mode (Loup Garou), polish Quick Party screen contrast and logo alignment, verify audio playback robustness for Samsung devices, and finalize settings links.

**Architecture:** 
1. Create a reusable `QaadaArch` widget that mimics the Sidi Bou Said arch with bead details and gold-saffron geometry.
2. Update `GameScreen` and `LoupGarouScreen` to use the arch frame and circular avatar layout in night mode.
3. Fix Quick Party typography contrast and padding.
4. Enhance `AudioPlayer` initialisation robustness.

**Tech Stack:** Flutter CustomPainters, AnimationControllers, audioplayers.

## Global Constraints
- Pure Dart/Flutter, fully compatible with existing offline/online game states.
- Follow Tunisian brand colors: Sidi Bou Said blue, Harissa red, Saffron gold, Jasmine surface.

## Review Focus
- Ensure arch painters scale correctly across small and large screen dimensions without clipping text.
- Verify circular avatar layout in Loup Garou doesn't overlap on 320px wide screens.
- Confirm audio handles release/stop properly on Android API 35+.

---

### Task 1: Tunisian Arch Painter (`lib/widgets/qaada_arch.dart`)

**Files:**
- Create: `lib/widgets/qaada_arch.dart`
- Test: `test/qaada_arch_test.dart`

- [ ] **Step 1: Write a test verifying QaadaArch renders without throwing**
- [ ] **Step 2: Implement QaadaArch custom painter/widget**
- [ ] **Step 3: Run test and verify it passes**
- [ ] **Step 4: Commit**

### Task 2: Gameplay & Night Mode UI Integration

**Files:**
- Modify: `lib/screens/game_screen.dart`
- Modify: `lib/loup/loup_screen.dart`

- [ ] **Step 1: Integrate QaadaArch into GameScreen header**
- [ ] **Step 2: Update LoupGarouScreen to use circular player avatar layout and night background**
- [ ] **Step 3: Run widget tests to verify no overflow**
- [ ] **Step 4: Commit**

### Task 3: Quick Party Screen Contrast & Alignment

**Files:**
- Modify: `lib/quick_party/quick_party_screen.dart`

- [ ] **Step 1: Adjust chip text colors for absolute legibility on dark/light backgrounds**
- [ ] **Step 2: Center header logo and fix spacing**
- [ ] **Step 3: Commit**

### Task 4: Audio Robustness Check

**Files:**
- Modify: `lib/audio/game_audio.dart`
- Modify: `lib/loup/loup_narrator.dart`

- [ ] **Step 1: Ensure asset loading fallback and release handling on Android**
- [ ] **Step 2: Commit**
