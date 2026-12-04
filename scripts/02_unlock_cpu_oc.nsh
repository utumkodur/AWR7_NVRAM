# =============================================================================
#  AWR7_NVRAM - 02_unlock_cpu_oc.nsh
#  Alienware Aurora R7 (DELL SHADOWCAT, Intel Z370)
#  CPU unlocks, Dell OC overlay, ratio and voltage baseline
#  Release: v2.0
# -----------------------------------------------------------------------------
#  WHAT THIS DOES
#    Removes the firmware CPU write locks, enables the Dell overclocking
#    overlay, selects customization mode and pins the reference CPU ratio and
#    voltage configuration (43x, adaptive, 0 mV offset).
#
#  TARGET VARSTORE
#    Setup(1) - GUID EC87D643-EBA4-4BB5-A1E5-3F3E36B20DA9, VarStoreId 0x1,
#    Size 0x10D3. All values below are 8-bit unless a (2) or (4) suffix is
#    shown, and are written in little-endian byte order.
#
#  RUN ORDER
#    01_read_backup.nsh -> 02 -> 03 -> 04 -> 05 -> 06 -> cold reboot.
#
#  WARNING
#    Run 01_read_backup.nsh first. A wrong NVRAM write can prevent POST.
# =============================================================================

# CFG Lock -> Disabled. Clears MSR 0xE2[15], enabling write access to MSR 0xE2.
# IFR: QuestionId 0x1AF, Size 8, default Enabled (0x1). Verified value 0x0.
setup_var.efi Setup(1):0x527=0x0

# Overclocking Lock -> Disabled. Clears FLEX_RATIO MSR 0x194 bit 20.
# IFR: QuestionId 0x1B0, Size 8, default Enabled (0x1). Verified value 0x0.
setup_var.efi Setup(1):0x5D6=0x0

# WDT Enable (watchdog timer) -> Disabled. The watchdog cannot reset the
# platform or discard the applied overclocking state.
# IFR: QuestionId 0x317, Size 8, default Enabled (0x1). Verified value 0x0.
setup_var.efi Setup(1):0x919=0x0

# Overclocking Feature (Dell overlay master switch) -> Enabled.
# IFR: QuestionId 0x280B, Size 8, default Disabled (0x0). Verified value 0x1.
setup_var.efi Setup(1):0x1010=0x1

# Core Over Clocking Level (Dell overlay) -> Customization.
# Exposes core ratio, voltage, and long/short duration power limits.
# IFR: QuestionId 0x280C, Size 8, default Disabled (0x0). Verified value 0x3.
setup_var.efi Setup(1):0x1011=0x3

# Core Ratio Limit Override -> 43 (0x2B = 43x). The firmware derives the
# 2/3-core limit as N-1 and the 4-core limit as N-2.
# IFR: QuestionId 0x280D / 0x2723, Size 8, default 0 (Auto). Verified value 0x2B.
setup_var.efi Setup(1):0x5D1=0x2B

# Max OC Ratio -> 43 (0x2B = 43x). Locks the maximum core and ring ratio.
# IFR: QuestionId 0x27A4, Size 8, default 0 (Auto). Verified value 0x2B.
setup_var.efi Setup(1):0x698=0x2B

# Core Voltage Mode -> Adaptive (0x0). Voltage is interpolated in turbo mode.
# IFR: QuestionId 0x2C / 0x31F, Size 8, default Adaptive (0x0).
# Verified value 0x0 (idempotent write, pins the default).
setup_var.efi Setup(1):0x699=0x0

# Core Voltage Offset -> 0 mV. 16-bit value, little-endian.
# IFR: QuestionId 0x2D / 0x322, Size 16, default 0 mV (DefaultId 0x0).
# Verified value 0x0000.
setup_var.efi Setup(1):0x69C(2)=0x0000

# BCLK Aware Adaptive Voltage -> Disabled (fixed BCLK of 100 MHz).
# IFR: QuestionId 0x3A / 0x318, Size 8, default Enabled (0x1). Verified 0x0.
setup_var.efi Setup(1):0x6BA=0x0

# Energy Efficient Turbo -> Disabled. Prevents opportunistic turbo ratio
# reduction while overclocked.
# IFR: QuestionId 0x33 / 0x146, Size 8, default Enabled (0x1). Verified 0x0.
setup_var.efi Setup(1):0x68E=0x0

# Ring Down Bin -> Disabled. Keeps the requested ring/cache ratio under load.
# Caution: disabling down-bin can raise ring voltage and heat.
# IFR: QuestionId 0x324, Size 8, default Enabled (0x1). Verified value 0x0.
setup_var.efi Setup(1):0x6C8=0x0
