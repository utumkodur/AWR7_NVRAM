# =============================================================================
#  AWR7_NVRAM - 03_power_vrm_tuning.nsh
#  Alienware Aurora R7 (DELL SHADOWCAT, Intel Z370)
#  Package power limits and VRM loadline / current limits
#  Release: v2.0
# -----------------------------------------------------------------------------
#  WHAT THIS DOES
#    Raises the long/short duration package power limits to 150 W, enables both
#    override switches, sets the AC/DC loadlines and opens the VR current limit
#    to the IFR maximum (255.75 A). This keeps the VRM from clamping a 43x
#    all-core overclock.
#
#  TARGET VARSTORE
#    Setup(1) - GUID EC87D643-EBA4-4BB5-A1E5-3F3E36B20DA9, VarStoreId 0x1,
#    Size 0x10D3. 8-bit values carry no suffix, 16-bit values use (2) and
#    32-bit values use (4). Little-endian encoding.
#
#  RUN ORDER
#    01_read_backup.nsh -> 02 -> 03 -> 04 -> 05 -> 06 -> cold reboot.
#
#  WARNING
#    Raising power and current limits increases heat and VRM stress. Verify
#    cooling before running this script.
# =============================================================================

# Power Limit 1 (Long Duration PWR Limit) -> 150000 mW = 150 W (0x000249F0).
# 32-bit value, little-endian.
# IFR: QuestionId 0x2E / 0x142, Size 32, default 511750 mW (0x7CF06).
# Verified value 0x000249F0.
setup_var.efi Setup(1):0x4FB(4)=0x000249F0

# Power Limit 1 Override -> Enabled. Without this switch the firmware ignores
# the PL1 value above and reprograms the default package limit.
# IFR: QuestionId 0x141, Size 8, default Disabled (0x0). Verified value 0x1.
setup_var.efi Setup(1):0x4FF=0x1

# Power Limit 2 Override -> Enabled.
# IFR: QuestionId 0x144, Size 8, default Enabled (0x1).
# Verified value 0x1 (idempotent write, pins the default).
setup_var.efi Setup(1):0x501=0x1

# Power Limit 2 (Short Duration PWR Limit) -> 150000 mW = 150 W (0x000249F0).
# 32-bit value, little-endian.
# IFR: QuestionId 0x2F / 0x145, Size 32, default 511750 mW (0x7CF06).
# Verified value 0x000249F0.
setup_var.efi Setup(1):0x502(4)=0x000249F0

# AC Loadline -> 0.50 mOhm. Encoded in 1/100 mOhm, so 50 = 0x0032.
# 16-bit value, little-endian.
# IFR: QuestionId 0x169, Size 16, default OEM-specific ("Other").
# Verified value 0x0032.
setup_var.efi Setup(1):0x604(2)=0x0032

# DC Loadline -> 1.40 mOhm. Encoded in 1/100 mOhm, so 140 = 0x008C.
# 16-bit value, little-endian.
# IFR: QuestionId 0x16A, Size 16, default OEM-specific ("Other").
# Verified value 0x008C.
setup_var.efi Setup(1):0x60C(2)=0x008C

# VR Current Limit (IccMax) -> 255.75 A. Encoded in 1/4 A increments, so
# 1023 (0x03FF) = 255.75 A. 16-bit value, little-endian.
# IFR: QuestionId 0x173, Size 16, default 1020 (0x3FC = 255.00 A).
# Verified value 0x03FF.
setup_var.efi Setup(1):0x644(2)=0x03FF
