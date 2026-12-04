# AGENTS.md — Aurora R7 NVRAM / `setup_var.efi` Modification Guide

Safety and maintenance instructions for AI agents and contributors working in this documentation repository. Follow these rules before editing any file.

## 1. Strict Privacy & Firmware Security Rules (CRITICAL)

- **Never** commit raw BIOS/SPI dumps (`*.bin`, `*.rom`, `*.fd`, `*.rw`), complete NVRAM exports, ACPI `.rw`/`.aml`/`.dsl` dumps, service tags, motherboard serial numbers, Windows OEM product keys (`MSDM`), or hardware-specific UUIDs.
- Only **sanitized text IFR dumps** (like `ifr/Setup_IFR_Reference.txt`) and hand-written documentation may be added. Verify that any new reference text contains no unique identifiers before committing.
- The `.gitignore` must continue to block `*.bin`, `*.rom`, `*.fd`, `*.rw`, temporary logs and OS junk files.
- Never add instructions recommending WMI `Clear_OCFailSafeFlag` (`Arg1 = 0x0F`) or `Set_OCUIBIOSControl` (`Arg1 = 0x0E`), and never recommend saving AWCC overclocking profiles after NVRAM mods — they reset custom `setup_var` OC settings. See [Aurora-R7-WMI-ACPI-Guide](https://github.com/utumkodur/Aurora-R7-WMI-ACPI-Guide).

## 2. Verified vs. Untested Offset Separation

- `scripts/` **must contain only hardware-verified commands** (executed successfully on a Dell/Alienware Aurora R7, `DELL SHADOWCAT`). No speculative IFR offsets, no "try this" commands, no parameters copied from other motherboard guides.
- Every command in `scripts/` must have a matching row in **Section A** of `README.md` with: exact `Setup(1):0xOFFSET`, byte size, IFR factory default, verified value, and functional description.
- All other IFR-extracted settings belong **only** in **Section B (UNVERIFIED / REFERENCE ONLY)**. Never present them as tested, never add them to a `.nsh` script, and keep the "DO NOT RUN" warning intact.
- `01_read_backup.nsh` stays **read-only**. Never add a `=` write operand to it. It must cover every offset used by the write scripts.

## 3. Protocol & Formatting Accuracy

- Use **datasone v0.3.0+ syntax** exclusively: `setup_var.efi Setup(1):0xOFFSET=0xVALUE`; reads use `setup_var.efi Setup(1):0xOFFSET(SIZE)`. 1-byte values have no suffix, 2-byte values use `(2)`, 4-byte values use `(4)`. Respect IFR `Size: 8/16/32` bits and little-endian encoding.
- Keep all offset metadata synchronized with `ifr/Setup_IFR_Reference.txt`: `VarStore Guid EC87D643-EBA4-4BB5-A1E5-3F3E36B20DA9`, `VarStoreId 0x1`, `Size 0x10D3`, form-set GUID `7B59104A-C00D-4158-87FF-F04D6396A915`, and the IFR header SHA256 `3d21b40108e9bb8553c53dac28263462c60ad8b0e130305d35e0867fb1853fa6`.
- Do not change a documented value, range, default, or byte width without re-reading the corresponding IFR lines and updating both the script comment and the README table in the same change.
- `0xF0A` semantics are fixed: `0x0` = `FALSE` = SPD writes **unlocked**; `0x1` = `TRUE` = SPD writes **locked** (factory default, QuestionId `0x5A9`). Never reintroduce the old mislabelling.
- Preserve the CMOS-clear/no-POST recovery procedure and the WMI conflict warning in `README.md`. Do not remove or weaken safety language.

## 4. Scope & Dependencies

- This repository documents NVRAM-only modification. It does **not** provide SPI flasher scripts, BIOS capsule modification tools, Windows drivers, or premium/subscription software.
- Credit upstream tools in both `README.md` and the Acknowledgments: [datasone/setup_var.efi](https://github.com/datasone/setup_var.efi) and [pbatard/UEFI-Shell](https://github.com/pbatard/UEFI-Shell).
- Companion projects: [Aurora-R7-WMI-ACPI-Guide](https://github.com/utumkodur/Aurora-R7-WMI-ACPI-Guide) and [AWR7+](https://github.com/utumkodur/AWR7Plus). Cross-reference them instead of duplicating their WMI/ACPI protocol documentation.
- Keep the tone of `README.md` consistent with the companion guide: precise hardware facts, explicit verified/untested labels, bold critical warnings, Markdown tables, and an independent-project disclaimer.

## 5. Suggested Validation Before Committing

1. Confirm every `setup_var.efi` line in `scripts/` appears in a Section A table with matching offset/size/value.
2. Confirm zero `setup_var.efi` lines referencing Section B offsets appear anywhere under `scripts/`.
3. Confirm `01_read_backup.nsh` contains no `=` characters in `setup_var.efi` commands.
4. Confirm `README.md` contains no TODOs, placeholders, or empty sections.
5. Confirm `git status` shows no ignored firmware/log artifacts staged for commit.
