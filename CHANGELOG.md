# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this
project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [2.0] - 2026-12-04

### Added

- Verified NVRAM suite for the Alienware Aurora R7 (`DELL SHADOWCAT`, Intel Z370),
  built around datasone `setup_var.efi` v0.3.0+ syntax.
- `scripts/01_read_backup.nsh`: strictly read-only baseline covering every modified
  offset with the correct 8/16/32-bit width.
- `scripts/02_unlock_cpu_oc.nsh`: CFG Lock, Overclocking Lock and WDT disable, Dell OC
  overlay enable, 43x core ratio, adaptive voltage and 0 mV offset.
- `scripts/03_power_vrm_tuning.nsh`: 150 W PL1/PL2, both override switches, AC/DC
  loadlines (0.50/1.40 mOhm) and IccMax 255.75 A.
- `scripts/04_thermal_throttling_bypass.nsh`: external PROCHOT# throttle path and DTS
  SMM reporting policy.
- `scripts/05_dpc_latency_tuning.nsh`: native PCIe control, PEG/DMI ASPM off, C-state
  demotion off, package limit C0/C1 and SATA aggressive LPM off.
- `scripts/06_misc_and_memory.nsh`: HD Audio, SPD write unlock, capsule updates off,
  memory scrambler off, retrain-on-fast-fail on, plus commented optional iGPU toggles.
- `ifr/Setup_IFR_Reference.txt`: sanitized text IFR reference with the documented
  VarStore GUID, VarStoreId, size, form-set GUID and header SHA256.
- `README.md` Section A: one table row per verified command with offset, VarStore, size,
  IFR factory default, verified value and technical description.
- `README.md` Section B: explicitly unverified IFR settings, isolated from every script
  and marked **DO NOT RUN**.
- CMOS-clear recovery procedure, AWCC/WMI conflict warning, and companion project links.

### Changed

- Consolidated the previous single ad-hoc `.nsh` draft into six modular scripts with a
  documented execution order (`01` through `06`).
- Corrected `0xF0A` naming and documentation: `0x0` = `FALSE` = SPD writes unlocked;
  `0x1` = `TRUE` = SPD writes locked (factory default).
- Documented the inverted `0x9AD` encoding (`0` = Enabled, `1` = Disabled) and the
  redundant (idempotent) writes where the verified value equals the IFR default.
- Reworked all offset metadata to match the IFR reference, including 16-bit and 32-bit
  widths and little-endian values.

### Removed

- Speculative and untested offsets from the executable scripts; they now live only in
  README Section B.
- Uncommented iGPU-disable commands from the default write path; both toggles are now
  optional and commented out.

### Security

- `.gitignore` blocks `project_base/`, raw SPI/BIOS dumps (`*.bin`, `*.rom`, `*.fd`,
  `*.rw`, `*.cap`, `*.hdr`, `*.bio`), ACPI dumps (`*.aml`, `*.dsl`), read-back logs, and
  OS/editor junk.
- No service tags, serial numbers, hardware UUIDs, or Windows OEM product keys are
  committed.
