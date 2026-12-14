# Native Touch Bar minimum investigation

Run `bash probe.sh` from this folder on an M1 or M2 Touch Bar Mac with Xcode Command Line Tools. No sudo, installation, or brightness writes. The probe checks display type before asking for floor properties. Exit 2 means no confirmed CoreBrightness Touch Bar. Record current mode and compare the output under dim and bright light. A native-auto test requires DisplayBrightnessAuto to be true. The probe does not switch modes. Review diagnostic dictionaries for identifiers before sharing.

## Findings and limits

Artifact inspected locally on macOS 15.8.3 (24H241), Intel x86_64h dyld cache, CoreBrightness extracted with ipsw dyld extract --objc. Extracted SHA-256 0787e98464d0b57b9a0678036926fee42994a2092c0fb095fdd45f8a5ecc3d47. Addresses below are unslid for that extraction. REA/Ghidra decompilation of DFR methods was cross-checked against disassembly and resolved CFString references. No ARM64 CoreBrightness image or live M1/M2 service was inspected.

* CBDisplayModuleDFR copyIdentifiers lists BrightnessMinPhysicalWithFade at 0x7ff8124c3090. Its setter forwards ordinary keys to DisplaySetProperty at 0x7ff8124c2cfc. A separate cache path can report success before applying anything.
* The shared property handler at 0x7ff81244787f accepts a number only on a path guarded by byte +0x124 equaling 1. Its meaning and value on DFR are unknown. At 0x7ff812447966 it jumps to the physical minimum helper call at 0x7ff812445c70. A distinct MinNits dictionary path at 0x7ff812445b40 reaches the same helper. MinNits was absent from the DFR identifier list.
* The helper at 0x7ff81244b03e takes the greater of the requested and panel minima, stores the target at +0x16c, and converts to slider units. The current restriction at +0x170 participates in a max operation at 0x7ff812440a4c in DisplaySetLogicalBrightnessInternal. This looks like a luminance floor. Do not equate its units with a slider fraction.
* DisplayBrightnessMin at 0x7ff812445418 updates +0x134, used to clamp a slider value at 0x7ff812449e48. This key is also absent from the DFR identifier list. VirtualBrightnessLimits appears in initialization and DFR identifiers, with no direct setter found. DisplayBrightnessAuto has separate handling at 0x7ff812444ea1.
* The code supports a hypothesis about independent minimum enforcement. It does not establish client permissions, ARM64 routing, unit calibration, safe restoration, or interaction with native auto adjustments. A missing read does not prove a key is unwritable. A panel capability minimum is not necessarily the prior active restriction.

## Validation criteria

Before a write test, establish an independently readable original restriction and a reliable reset for this OS and display. A future bounded test should verify native auto remains enabled, brightness stops at a raised floor in darkness, rises in brighter light, falls back to the floor, then returns to the original dark baseline after restoration. Verify idle and wake separately. No writes are included in this probe.
