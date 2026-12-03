# Project checkpoint — PAUSED

Date: 2026-12-03. Owner requested pause because compatible Windows test hardware is unavailable. Resume only when explicitly requested.

## Saved implementation
- Original macOS main unchanged.
- Windows branch `windows-compatibility`, implementation checkpoint `aa013df`.
- `windows/nospeaker-windows.ps1`: hardware capability discovery and experimental interactive pulse. Detection and unsupported hardware guard tested; physical pulse on supported hardware has not been verified.

## Hardware findings
Samsung Galaxy Book3 Pro 360 960QFG, Intel i7-1360P x64, IMG4100 I2C HID touchpad. Windows haptic API available, but no supported device detected. Pulse command rejected. Precision touchpad reports haptic and force support false. Raw HID vendor-specific reports exist, but no standard haptic usage. Hardware reviews describe a mechanical clickpad. No undocumented writes, driver changes or firmware changes performed.

## Resume sequence
1. Windows: obtain compatible haptic test hardware; verify a short physical pulse, then documented HID/OEM adapters, frequency control and speech reproduction. Do not claim support without physical verification.
2. Later, when requested: Android phone actuator discovery, short pulse tests, waveform capabilities and tactile communication experiments. No mobile implementation started.
3. Longer-term: hardware-independent encoding core with platform/device adapters, supporting tactile communication separately from audible speech.

Termylo improvements and TCE are separate paused projects. No further implementation authorized by this checkpoint.
