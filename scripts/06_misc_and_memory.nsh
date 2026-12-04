# =============================================================================
#  AWR7_NVRAM - 06_misc_and_memory.nsh
#  Alienware Aurora R7 (DELL SHADOWCAT, Intel Z370)
#  HD Audio, SPD write policy, capsule updates and memory training
#  Release: v2.0
# -----------------------------------------------------------------------------
#  WHAT THIS DOES
#    Pins HD Audio on, unlocks SPD writes for DRAM reflashing tools, disables
#    the automatic UEFI capsule update path, disables the memory scrambler and
#    pins the MRC retrain-on-fast-fail safety net.
#
#    Optional commented toggles at the end disable the Intel iGPU. They are not
#    applied by default and must only be enabled on a system with a working
#    discrete PCIe GPU.
#
#  TARGET VARSTORE
#    Setup(1) - GUID EC87D643-EBA4-4BB5-A1E5-3F3E36B20DA9, VarStoreId 0x1,
#    Size 0x10D3. All values below are 8-bit.
#
#  RUN ORDER
#    01_read_backup.nsh -> 02 -> 03 -> 04 -> 05 -> 06 -> cold reboot.
#
#  WARNING
#    SPD WRITE DISABLE = FALSE leaves DRAM SPD unlocked. Only re-lock it
#    (0xF0A=0x1) after the memory work is complete, and never run an SPD tool
#    while the system is unstable.
# =============================================================================

# HD Audio -> Enabled. Forces the onboard HD Audio controller on instead of
# Auto.
# IFR: QuestionId 0xA08, Size 8, default Auto (0x2). Verified value 0x1.
setup_var.efi Setup(1):0xD9E=0x1

# SPD Write Disable -> FALSE (0x0). This UNLOCKS SPD/DRAM EEPROM writes.
# IFR encoding is fixed:
#   0x0 = FALSE = SPD writes UNLOCKED
#   0x1 = TRUE  = SPD writes LOCKED (factory default)
# IFR: QuestionId 0x5A9, Size 8, default TRUE (0x1). Verified value 0x0.
setup_var.efi Setup(1):0xF0A=0x0

# UEFI Firmware Capsule Updates -> Disabled. Blocks automatic BIOS capsule
# updates through Windows Update until re-enabled.
# IFR: QuestionId 0x44, Size 8, default Enabled (0x1). Verified value 0x0.
setup_var.efi Setup(1):0x1005=0x0

# Memory Scrambler -> Disabled. Removes the memory-bus encryption overhead.
# IFR: QuestionId 0x430, Size 8, default Enabled (0x1). Verified value 0x0.
setup_var.efi Setup(1):0x8B9=0x0

# Retrain on Fast Fail -> Enabled. Restarts MRC in cold mode if the fast memory
# training flow fails. Safety net for the settings above.
# IFR: QuestionId 0x41D, Size 8, default Enabled (0x1).
# Verified value 0x1 (idempotent write, pins the default).
setup_var.efi Setup(1):0x843=0x1

# -----------------------------------------------------------------------------
#  OPTIONAL: DISABLE THE INTEL iGPU
#  Uncomment both lines only on a system with a discrete PCIe GPU. After this,
#  the motherboard video outputs are dead until CMOS is cleared.
# -----------------------------------------------------------------------------

# Primary Display -> PEG (0x1). IFR default Auto (0x3).
# setup_var.efi Setup(1):0x823=0x1

# Internal Graphics -> Disabled (0x0). IFR default Enabled (0x1).
# setup_var.efi Setup(1):0x829=0x0
