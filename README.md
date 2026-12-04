# AWR7_NVRAM

**Hardware-verified NVRAM configuration suite for the Alienware Aurora R7 (Intel Z370).**
**Release: v2.0**

This repository documents a small, auditable set of UEFI NVRAM changes applied with
[datasone/setup_var.efi](https://github.com/datasone/setup_var.efi) on a Dell Alienware
Aurora R7 (`DELL SHADOWCAT`, Intel Z370). The changes remove firmware CPU write locks,
raise power/current limits, reduce PCIe and C-state wake latency, and expose the Dell
overclocking overlay. Nothing here flashes SPI, patches a BIOS capsule, or replaces a
firmware module.

> **Independent project.** This is not affiliated with, endorsed by, or supported by Dell,
> Alienware, or Intel. Applying any value from this repository can leave the machine
> unable to POST. You are responsible for your own hardware, warranty, and data.

---

## Table of contents

1. [Critical safety warnings](#1-critical-safety-warnings)
2. [Verified platform and IFR metadata](#2-verified-platform-and-ifr-metadata)
3. [Requirements and usage](#3-requirements-and-usage)
4. [Script execution order](#4-script-execution-order)
5. [Section A - Verified hardware offsets](#5-section-a---verified-hardware-offsets)
6. [Section B - UNVERIFIED / REFERENCE ONLY](#6-section-b---unverified--reference-only)
7. [CMOS-clear / no-POST recovery](#7-cmos-clear--no-post-recovery)
8. [AWCC and WMI conflict warning](#8-awcc-and-wmi-conflict-warning)
9. [Repository layout](#9-repository-layout)
10. [Release validation checklist](#10-release-validation-checklist)
11. [Acknowledgments](#11-acknowledgments)
12. [Disclaimer](#12-disclaimer)

---

## 1. Critical safety warnings

- **NVRAM writes are not a supported Dell feature.** A bad offset or byte width can brick
  the boot path. Read every command before running a script.
- **Run `scripts/01_read_backup.nsh` first.** It is strictly read-only and records the
  current value of every offset that the write scripts touch. Keep the log.
- **`0xF0A` (SPD Write Disable) uses negative logic.**
  `0x0` = `FALSE` = SPD writes **UNLOCKED**; `0x1` = `TRUE` = SPD writes **LOCKED**
  (factory default). Do not invert this meaning in a script, comment, or table.
- **Do not use WMI to reset the overclocking state.** See
  [section 8](#8-awcc-and-wmi-conflict-warning) before touching AWCC or any Dell WMI
  method.
- **Disabling capsule updates (`0x1005`) stops automatic BIOS updates.** Update the BIOS
  manually with the Dell F12/USB flash path, or re-enable `0x1005` before an update.
- **The optional iGPU block in script `06` is commented out for a reason.** On a system
  with no discrete GPU it removes all display output until CMOS is cleared.
- **Thermal protection is not disabled.** Script `04` removes the external PROCHOT#
  throttle path and DTS SMM reporting. Tjmax shutdown and the CPU thermal control
  circuit remain active. Monitor temperatures after applying an overclock.
- **A CMOS clear erases every value in this repository.** Recovery procedure:
  [section 7](#7-cmos-clear--no-post-recovery).

---

## 2. Verified platform and IFR metadata

| Item | Value |
| --- | --- |
| System | Dell Alienware Aurora R7 |
| Dell platform code | `DELL SHADOWCAT` |
| Chipset | Intel Z370 |
| Firmware interface | UEFI, Setup form set `7B59104A-C00D-4158-87FF-F04D6396A915` |
| Setup VarStore | GUID `EC87D643-EBA4-4BB5-A1E5-3F3E36B20DA9`, VarStoreId `0x1`, Size `0x10D3` |
| IFR reference | `ifr/Setup_IFR_Reference.txt` |
| IFR extractor header SHA256 | `3d21b40108e9bb8553c53dac28263462c60ad8b0e130305d35e0867fb1853fa6` |
| Write tool | datasone `setup_var.efi` v0.3.0 or newer |
| Shell | pbatard UEFI-Shell (or any EDK2 UEFI Shell with `.nsh` support) |

**Verification scope.** Every write in `scripts/02` through `scripts/06` was executed on
the reference Aurora R7. The resulting values were read back after a cold boot with the
same `setup_var.efi` read syntax. Offsets that are listed in
[Section B](#6-section-b---unverified--reference-only) were extracted from the IFR only
and were **not** executed; they are not present in any script.

All offsets below belong to `Setup(1)`. The IFR dump is stored verbatim so every size,
option, and factory default can be re-checked.

---

## 3. Requirements and usage

1. A FAT32 USB stick with pbatard UEFI-Shell and `setup_var.efi` (v0.3.0+) in the same
   directory. Copy the `scripts/` folder to the stick.
2. Boot the UEFI Shell from the stick (F12 boot menu on the Aurora R7).
3. Identify the stick volume, for example `fs0:`.
4. Capture a baseline before changing anything:

   ```text
   fs0:\> 01_read_backup.nsh > fs0:\awr7_nvram_backup_before.txt
   ```

5. Run the write scripts in ascending order (`02` through `06`). Watch the console:
   `setup_var.efi` prints the offset and value for every successful write and returns an
   error for any failed one.
6. Cold reboot (full power off, not a warm restart) so the firmware consumes the new
   NVRAM values.
7. Capture the result and compare it with the baseline:

   ```text
   fs0:\> 01_read_backup.nsh > fs0:\awr7_nvram_backup_after.txt
   ```

**Syntax used by every script:**

| Width | Write form | Read form |
| --- | --- | --- |
| 8-bit (1 byte) | `setup_var.efi Setup(1):0xOFFSET=0xVALUE` | `setup_var.efi Setup(1):0xOFFSET` |
| 16-bit (2 bytes) | `setup_var.efi Setup(1):0xOFFSET(2)=0xVALUE` | `setup_var.efi Setup(1):0xOFFSET(2)` |
| 32-bit (4 bytes) | `setup_var.efi Setup(1):0xOFFSET(4)=0xVALUE` | `setup_var.efi Setup(1):0xOFFSET(4)` |

Values are little-endian. The width comes from the IFR `Size: 8/16/32` field; it is never
guessed from the value.

> **Do not run the write scripts unattended.** If a command fails, stop, run
> `01_read_backup.nsh`, and compare the affected offsets against Section A before
> continuing.

---

## 4. Script execution order

| Order | Script | Purpose | Reboot after |
| --- | --- | --- | --- |
| `01` | `01_read_backup.nsh` | Read-only baseline of every modified offset; no writes | No |
| `02` | `02_unlock_cpu_oc.nsh` | CFG/OC locks off, Dell OC overlay on, 43x ratio, adaptive voltage | Yes |
| `03` | `03_power_vrm_tuning.nsh` | PL1/PL2 150 W, loadlines, IccMax 255.75 A | Yes |
| `04` | `04_thermal_throttling_bypass.nsh` | External PROCHOT# and DTS SMM policy | Yes |
| `05` | `05_dpc_latency_tuning.nsh` | PCIe/DMI ASPM, C-states, SATA LPM | Yes |
| `06` | `06_misc_and_memory.nsh` | HD Audio, SPD unlock, capsule updates, memory training | Yes |

A single cold reboot after `06` is sufficient because every script writes the same NVRAM
variable, and the firmware reads the whole variable at boot. Rebooting after each script
is the more conservative workflow and makes a bad value easier to isolate. Run `01`
again after the final reboot to confirm that the values match Section A.

If a script fails part-way through, do not re-run the whole sequence blindly. Read back
the affected offsets, compare them with Section A, and finish only the missing writes.

---

## 5. Section A - Verified hardware offsets

**Legend**

- **Offset** is the literal target passed to `setup_var.efi`; the VarStore is always
  `Setup(1)`.
- **Size** is the IFR `Size` field, expressed as bits and bytes.
- **IFR Factory Default** is taken from `ifr/Setup_IFR_Reference.txt`. `Other` means the
  IFR encodes an OEM-specific default through a `DefaultStore` value that is not a named
  option.
- **Verified Value** is the value that was written and read back on the reference system.

### A.0 Read-only coverage (`scripts/01_read_backup.nsh`)

The read script covers every offset in A.1 through A.6, with the same widths, plus the two
optional iGPU offsets. It contains no write operand.

| Read command | Size | Group |
| --- | --- | --- |
| `Setup(1):0x527` | 8-bit | A.1 |
| `Setup(1):0x5D6` | 8-bit | A.1 |
| `Setup(1):0x919` | 8-bit | A.1 |
| `Setup(1):0x1010` | 8-bit | A.1 |
| `Setup(1):0x1011` | 8-bit | A.1 |
| `Setup(1):0x5D1` | 8-bit | A.1 |
| `Setup(1):0x698` | 8-bit | A.1 |
| `Setup(1):0x699` | 8-bit | A.1 |
| `Setup(1):0x69C(2)` | 16-bit | A.1 |
| `Setup(1):0x6BA` | 8-bit | A.1 |
| `Setup(1):0x68E` | 8-bit | A.1 |
| `Setup(1):0x6C8` | 8-bit | A.1 |
| `Setup(1):0x4FB(4)` | 32-bit | A.2 |
| `Setup(1):0x4FF` | 8-bit | A.2 |
| `Setup(1):0x501` | 8-bit | A.2 |
| `Setup(1):0x502(4)` | 32-bit | A.2 |
| `Setup(1):0x604(2)` | 16-bit | A.2 |
| `Setup(1):0x60C(2)` | 16-bit | A.2 |
| `Setup(1):0x644(2)` | 16-bit | A.2 |
| `Setup(1):0x561` | 8-bit | A.3 |
| `Setup(1):0x695` | 8-bit | A.3 |
| `Setup(1):0x4` | 8-bit | A.4 |
| `Setup(1):0xC` | 8-bit | A.4 |
| `Setup(1):0x76E` | 8-bit | A.4 |
| `Setup(1):0x81F` | 8-bit | A.4 |
| `Setup(1):0x9AD` | 8-bit | A.4 |
| `Setup(1):0xD3D` | 8-bit | A.4 |
| `Setup(1):0xF58` | 8-bit | A.4 |
| `Setup(1):0x4F5` | 8-bit | A.4 |
| `Setup(1):0x521` | 8-bit | A.4 |
| `Setup(1):0x522` | 8-bit | A.4 |
| `Setup(1):0x523` | 8-bit | A.4 |
| `Setup(1):0x52F` | 8-bit | A.4 |
| `Setup(1):0x982` | 8-bit | A.4 |
| `Setup(1):0xD9E` | 8-bit | A.5 |
| `Setup(1):0xF0A` | 8-bit | A.5 |
| `Setup(1):0x1005` | 8-bit | A.5 |
| `Setup(1):0x8B9` | 8-bit | A.5 |
| `Setup(1):0x843` | 8-bit | A.5 |
| `Setup(1):0x823` | 8-bit | A.6 (optional) |
| `Setup(1):0x829` | 8-bit | A.6 (optional) |

### A.1 CPU unlocks and ratio baseline (`scripts/02_unlock_cpu_oc.nsh`)

| Offset | VarStore | Size | IFR Factory Default | Verified Value | Technical description |
| --- | --- | --- | --- | --- | --- |
| `Setup(1):0x527` | `Setup(1)` | 8-bit (1 B) | Enabled (`0x1`) | `0x0` | CFG Lock off. Clears MSR `0xE2[15]`, allowing writes to MSR `0xE2`. |
| `Setup(1):0x5D6` | `Setup(1)` | 8-bit (1 B) | Enabled (`0x1`) | `0x0` | Overclocking Lock off. Clears `FLEX_RATIO` MSR `0x194` bit 20. |
| `Setup(1):0x919` | `Setup(1)` | 8-bit (1 B) | Enabled (`0x1`) | `0x0` | WDT Enable off. The watchdog cannot reset the platform or drop the OC state. |
| `Setup(1):0x1010` | `Setup(1)` | 8-bit (1 B) | Disabled (`0x0`) | `0x1` | Dell overlay master switch "Overclocking Feature" on. |
| `Setup(1):0x1011` | `Setup(1)` | 8-bit (1 B) | Disabled (`0x0`) | `0x3` | Core Over Clocking Level = Customization; exposes ratio, voltage and power fields. |
| `Setup(1):0x5D1` | `Setup(1)` | 8-bit (1 B) | `0` (Auto) | `0x2B` (43) | Core Ratio Limit Override = 43x. Firmware derives N-1 for 2/3 cores and N-2 for 4 cores. |
| `Setup(1):0x698` | `Setup(1)` | 8-bit (1 B) | `0` (Auto) | `0x2B` (43) | Max OC Ratio = 43x for core and ring. |
| `Setup(1):0x699` | `Setup(1)` | 8-bit (1 B) | Adaptive (`0x0`) | `0x0` | Core Voltage Mode = Adaptive. Idempotent write that pins the default. |
| `Setup(1):0x69C(2)` | `Setup(1)` | 16-bit (2 B) | `0` mV (DefaultId `0x0`) | `0x0000` | Core Voltage Offset = 0 mV. Little-endian 16-bit value. |
| `Setup(1):0x6BA` | `Setup(1)` | 8-bit (1 B) | Enabled (`0x1`) | `0x0` | BCLK Aware Adaptive Voltage off, appropriate for a fixed 100 MHz BCLK. |
| `Setup(1):0x68E` | `Setup(1)` | 8-bit (1 B) | Enabled (`0x1`) | `0x0` | Energy Efficient Turbo off; no opportunistic turbo ratio reduction. |
| `Setup(1):0x6C8` | `Setup(1)` | 8-bit (1 B) | Enabled (`0x1`) | `0x0` | Ring Down Bin off; the requested ring ratio is kept under load. Monitor ring voltage and heat. |

### A.2 Power limits and VRM (`scripts/03_power_vrm_tuning.nsh`)

| Offset | VarStore | Size | IFR Factory Default | Verified Value | Technical description |
| --- | --- | --- | --- | --- | --- |
| `Setup(1):0x4FB(4)` | `Setup(1)` | 32-bit (4 B) | `511750` mW (`0x7CF06`) | `0x000249F0` (150000 mW = 150 W) | Power Limit 1, long duration package limit. Little-endian 32-bit value. |
| `Setup(1):0x4FF` | `Setup(1)` | 8-bit (1 B) | Disabled (`0x0`) | `0x1` | Power Limit 1 Override on; without it firmware ignores the PL1 value. |
| `Setup(1):0x501` | `Setup(1)` | 8-bit (1 B) | Enabled (`0x1`) | `0x1` | Power Limit 2 Override on. Idempotent write that pins the default. |
| `Setup(1):0x502(4)` | `Setup(1)` | 32-bit (4 B) | `511750` mW (`0x7CF06`) | `0x000249F0` (150000 mW = 150 W) | Power Limit 2, short duration package limit. |
| `Setup(1):0x604(2)` | `Setup(1)` | 16-bit (2 B) | OEM (`Other`) | `0x0032` (50 = 0.50 mOhm) | AC Loadline, encoded in 1/100 mOhm. |
| `Setup(1):0x60C(2)` | `Setup(1)` | 16-bit (2 B) | OEM (`Other`) | `0x008C` (140 = 1.40 mOhm) | DC Loadline, encoded in 1/100 mOhm. |
| `Setup(1):0x644(2)` | `Setup(1)` | 16-bit (2 B) | `1020` (`0x3FC` = 255.00 A) | `0x03FF` (1023 = 255.75 A) | VR Current Limit (IccMax), encoded in 1/4 A increments; maximum IFR value. |

### A.3 Thermal policy (`scripts/04_thermal_throttling_bypass.nsh`)

| Offset | VarStore | Size | IFR Factory Default | Verified Value | Technical description |
| --- | --- | --- | --- | --- | --- |
| `Setup(1):0x561` | `Setup(1)` | 8-bit (1 B) | Enabled (`0x1`) | `0x0` | Bi-directional PROCHOT# off. External agents cannot force the 800 MHz throttle state. |
| `Setup(1):0x695` | `Setup(1)` | 8-bit (1 B) | Disabled (`0x0`) | `0x0` | DTS SMM off; ACPI thermal management uses EC-reported temperatures. Idempotent write that pins the default. |

### A.4 PCIe, DMI and C-states (`scripts/05_dpc_latency_tuning.nsh`)

| Offset | VarStore | Size | IFR Factory Default | Verified Value | Technical description |
| --- | --- | --- | --- | --- | --- |
| `Setup(1):0x4` | `Setup(1)` | 8-bit (1 B) | Disabled (`0x0`) | `0x1` | Native PCIE Enable on; the OS owns native hot-plug, PME, AER and LTR control. |
| `Setup(1):0xC` | `Setup(1)` | 8-bit (1 B) | Disabled (`0x0`) | `0x1` | PCI Delay Optimization on; enables the firmware ACPI latency paths. |
| `Setup(1):0x76E` | `Setup(1)` | 8-bit (1 B) | Auto (`0x4`) | `0x0` | PEG 0:1:0 ASPM off; the discrete GPU link stays out of L0s/L1. |
| `Setup(1):0x81F` | `Setup(1)` | 8-bit (1 B) | L1 (`0x2`) | `0x0` | DMI Link ASPM Control, SA side, off. |
| `Setup(1):0x9AD` | `Setup(1)` | 8-bit (1 B) | Enabled (`0x0`) | `0x1` | PCI Express Clock Gating off. Inverted encoding: `0` = Enabled, `1` = Disabled. |
| `Setup(1):0xD3D` | `Setup(1)` | 8-bit (1 B) | Enabled (`0x1`) | `0x0` | DMI Link ASPM Control, PCH side, off. |
| `Setup(1):0xF58` | `Setup(1)` | 8-bit (1 B) | Disabled (`0x0`) | `0x1` | Legacy IO Low Latency on. |
| `Setup(1):0x4F5` | `Setup(1)` | 8-bit (1 B) | Enabled (`0x1`) | `0x0` | Race To Halt off; no frequency boost purely to enter a package C-state. |
| `Setup(1):0x521` | `Setup(1)` | 8-bit (1 B) | Enabled (`0x1`) | `0x0` | CState Pre-Wake off; sets POWER_CTL MSR `0x1FC` bit 30. |
| `Setup(1):0x522` | `Setup(1)` | 8-bit (1 B) | C1 and C3 (`0x3`) | `0x0` | C-State Auto Demotion off. |
| `Setup(1):0x523` | `Setup(1)` | 8-bit (1 B) | C1 and C3 (`0x3`) | `0x0` | C-State Un-demotion off. |
| `Setup(1):0x52F` | `Setup(1)` | 8-bit (1 B) | Auto (`0xFF`) | `0x0` | Package C State Limit = C0/C1; no package C-state exit latency. |
| `Setup(1):0x982` | `Setup(1)` | 8-bit (1 B) | Enabled (`0x1`) | `0x0` | Aggressive LPM Support off; the PCH does not aggressively enter SATA link power states. |

### A.5 Miscellaneous and memory (`scripts/06_misc_and_memory.nsh`)

| Offset | VarStore | Size | IFR Factory Default | Verified Value | Technical description |
| --- | --- | --- | --- | --- | --- |
| `Setup(1):0xD9E` | `Setup(1)` | 8-bit (1 B) | Auto (`0x2`) | `0x1` | HD Audio forced on. |
| `Setup(1):0xF0A` | `Setup(1)` | 8-bit (1 B) | TRUE (`0x1`, locked) | `0x0` | SPD Write Disable = FALSE. `0x0` = SPD writes **UNLOCKED**; `0x1` = **LOCKED** (factory default). |
| `Setup(1):0x1005` | `Setup(1)` | 8-bit (1 B) | Enabled (`0x1`) | `0x0` | UEFI Firmware Capsule Updates off; automatic BIOS capsule updates are blocked. |
| `Setup(1):0x8B9` | `Setup(1)` | 8-bit (1 B) | Enabled (`0x1`) | `0x0` | Memory Scrambler off; removes the memory-bus encryption overhead. |
| `Setup(1):0x843` | `Setup(1)` | 8-bit (1 B) | Enabled (`0x1`) | `0x1` | Retrain on Fast Fail on; MRC retries in cold mode if fast training fails. Idempotent default. |

### A.6 Optional iGPU disable (commented out in `scripts/06_misc_and_memory.nsh`)

These two commands are present but commented out. They belong to Section A because the
referenced offsets and values were verified on the reference system. **Uncomment only on
a machine with a working discrete PCIe GPU.**

| Offset | VarStore | Size | IFR Factory Default | Verified Value | Technical description |
| --- | --- | --- | --- | --- | --- |
| `Setup(1):0x823` | `Setup(1)` | 8-bit (1 B) | Auto (`0x3`) | `0x1` | Primary Display = PEG. The discrete PCIe GPU becomes the primary display device. |
| `Setup(1):0x829` | `Setup(1)` | 8-bit (1 B) | Enabled (`0x1`) | `0x0` | Internal Graphics off. Intel iGPU is disabled; motherboard video outputs stop working. |

---

## 6. Section B - UNVERIFIED / REFERENCE ONLY

> **DO NOT RUN.**
> **Every offset in this section is reference material extracted from the IFR dump. None of
> these values was executed on hardware, none is present in any script, and none is
> supported by this release. Writing them can cause instability, data loss, or a no-POST
> state. They are documented only so that a future verified release can build on them with
> proper testing.**

| Offset | VarStore | Size | IFR option / range | Factory default | Why it is unverified |
| --- | --- | --- | --- | --- | --- |
| `Setup(1):0x5` | `Setup(1)` | 8-bit | Native ASPM: `0` Disabled, `1` Enabled, `2` Auto | Disabled (`0x0`) | Interacts with the Section A ASPM settings; OS-controlled ASPM behavior was not validated. |
| `Setup(1):0x4F6` | `Setup(1)` | 8-bit | Intel Speed Shift Technology: `0` Disabled, `1` Enabled | Enabled (`0x1`) | Hardware P-state handoff changes latency and power behavior; no measured result. |
| `Setup(1):0x4F8` | `Setup(1)` | 8-bit | C states: `0` Disabled, `1` Enabled | Enabled (`0x1`) | Global C-state switch overlaps `0x52F`; disabling both was not tested. |
| `Setup(1):0x4FA` | `Setup(1)` | 8-bit | Turbo Mode: `0` Disabled, `1` Enabled | Enabled (`0x1`) | Disabling turbo defeats the purpose of the 43x configuration. |
| `Setup(1):0x500` | `Setup(1)` | 8-bit | Power Limit 1 Time Window: `0` to `128` seconds | `0` (desktop default 8 s) | Only meaningful with a sustained-load power policy; no thermal data. |
| `Setup(1):0x514` | `Setup(1)` | 8-bit | Package Power Limit MSR Lock: `0` Disabled, `1` Enabled | Disabled (`0x0`) | Locking the MSR would prevent later runtime changes; rollback behavior untested. |
| `Setup(1):0x51A` | `Setup(1)` | 8-bit | Platform PL1 Time Window: `0` to `128` seconds | `0` (default) | Platform-level timing, separate from the package limit; no measurement. |
| `Setup(1):0x562` | `Setup(1)` | 8-bit | Disable PROCHOT# Output: `0` Disabled, `1` Enabled | Enabled (`0x1`) | Visible only after `0x561=0x0`; suppressing PROCHOT# output removes a thermal safety signal. |
| `Setup(1):0x566` | `Setup(1)` | 8-bit | Tcc Activation Offset: `0` to `63` | OEM (`Other`) | Changes the thermal trip point; not characterized on Aurora R7 cooling. |
| `Setup(1):0x6A1` | `Setup(1)` | 8-bit | AVX2 Ratio Offset: `0` to `31` bins | `0` (no offset) | AVX stability depends on the individual CPU and cooler; not validated. |
| `Setup(1):0x6AF` | `Setup(1)` | 8-bit | Voltage Optimization: `0` Disabled, `1` Enabled, `2` Auto | Auto (`0x2`) | Silicon-specific voltage behavior; no per-CPU validation. |
| `Setup(1):0x830` | `Setup(1)` | 8-bit | XMP Memory: `0` Disabled, `2` XMP1, `3` XMP2 | Disabled (`0x0`) | Dell-overlay XMP encoding differs from `0x1013`; DIMM-specific and untested. |
| `Setup(1):0x1013` | `Setup(1)` | 8-bit | XMP Memory: `0` Disabled, `1` XMP1, `3` XMP2 | Disabled (`0x0`) | Second XMP question with a different value map; applying both encodings is unsafe. |

**Why the XMP pair is a trap.** The IFR contains two different "XMP Memory" questions:
`0x830` uses `2` for XMP1 while `0x1013` uses `1` for XMP1. They are exposed in different
forms and their interaction is not documented. Do not script either offset until the
correct Dell-overlay path has been verified.

---

## 7. CMOS-clear / no-POST recovery

Use this procedure if the machine stops POSTing, loops before the Dell logo, or ignores
the keyboard after a failed write.

1. Shut down and unplug the AC power cable. Hold the front power button for about 15
   seconds to drain the standby rail.
2. Open the case and locate the coin-cell battery (or the CLR_CMOS header) on the
   motherboard. On the Aurora R7 it is under the shroud/GPU area; use the Dell service
   manual for your exact board revision.
3. Remove the battery for 5 to 10 minutes, or bridge the clear-CMOS jumper as described by
   Dell. Do not short random pins.
4. Reinstall the battery, reconnect AC power, and start the machine. The first boot can
   take 1 to 2 minutes because the memory controller retrains.
5. Enter BIOS setup (F2), load the BIOS defaults, set date/time, and save.
6. Every value from this repository is now erased. Re-apply only the scripts you still
   need, starting with `01_read_backup.nsh`.

If a CMOS clear does not restore POST, stop power cycling and use the Dell recovery
documentation for the Aurora R7. This repository does not provide SPI flashing or BIOS
capsule recovery tools.

---

## 8. AWCC and WMI conflict warning

**Do not use the Dell WMI overclocking methods to repair or refresh this configuration.**

- Never call `Clear_OCFailSafeFlag` with `Arg1 = 0x0F`.
- Never call `Set_OCUIBIOSControl` with `Arg1 = 0x0E`.
- Never save or re-apply an Alienware Command Center (AWCC) overclocking profile after
  these NVRAM changes. AWCC rewrites the same CPU ratio, voltage, and power fields and
  silently discards the `setup_var` values.
- Do not run AWCC thermal or overclocking "auto-tune" while the NVRAM overclock is active.

If AWCC is installed, leave its overclocking page untouched (or uninstall AWCC) and manage
the configuration with the scripts in this repository or with BIOS setup. The WMI/ACPI
protocol details belong to the companion project
[Aurora-R7-WMI-ACPI-Guide](https://github.com/utumkodur/Aurora-R7-WMI-ACPI-Guide); this
repository does not duplicate them.

---

## 9. Repository layout

```text
AWR7_NVRAM/
|-- .gitignore
|-- AGENTS.md
|-- CHANGELOG.md
|-- README.md
|-- ifr/
|   `-- Setup_IFR_Reference.txt
`-- scripts/
    |-- 01_read_backup.nsh
    |-- 02_unlock_cpu_oc.nsh
    |-- 03_power_vrm_tuning.nsh
    |-- 04_thermal_throttling_bypass.nsh
    |-- 05_dpc_latency_tuning.nsh
    `-- 06_misc_and_memory.nsh
```

`project_base/` is a private working directory and is blocked by `.gitignore`. Raw SPI
dumps, BIOS capsules, ACPI tables, NVRAM exports, service tags, and OEM product keys are
never committed.

---

## 10. Release validation checklist

Run these checks before tagging a release:

1. Every active `setup_var.efi` write in `scripts/` has a Section A row with the same
   offset, size, and value.
2. `scripts/01_read_backup.nsh` contains no `=` character and reads every offset used by
   scripts `02` through `06`, plus the two optional iGPU offsets, with matching widths.
3. No Section B offset appears in any `setup_var.efi` command under `scripts/`.
4. `project_base/` is untracked and matched by `.gitignore`.
5. `README.md` has no unfinished sections, empty tables, or missing values.
6. `git status --ignored` shows no firmware dump, log, or private reference file staged.

---

## 11. Acknowledgments

- [datasone/setup_var.efi](https://github.com/datasone/setup_var.efi) - the NVRAM read/write
  utility used for every command in this repository.
- [pbatard/UEFI-Shell](https://github.com/pbatard/UEFI-Shell) - the UEFI Shell used to run
  `.nsh` scripts.
- [Aurora-R7-WMI-ACPI-Guide](https://github.com/utumkodur/Aurora-R7-WMI-ACPI-Guide) -
  companion documentation for the Dell WMI/ACPI overclocking interface.
- [AWR7Plus](https://github.com/utumkodur/AWR7Plus) - companion Aurora R7 tooling and
  research.

---

## 12. Disclaimer

This project is independent and provided as-is, without warranty of any kind. Dell,
Alienware, and Intel are trademarks of their respective owners. Firmware modification can
void warranties, corrupt data, or permanently damage hardware. Verify every offset against
the IFR reference and your own read-back before applying a write, and keep a CMOS-clear
recovery path available.
