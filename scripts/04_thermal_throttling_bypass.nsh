# =============================================================================
#  AWR7_NVRAM - 04_thermal_throttling_bypass.nsh
#  Alienware Aurora R7 (DELL SHADOWCAT, Intel Z370)
#  Thermal reporting and external PROCHOT# policy
#  Release: v2.0
# -----------------------------------------------------------------------------
#  WHAT THIS DOES
#    Stops external agents from driving PROCHOT# and forces ACPI thermal
#    management to use EC-reported temperatures instead of DTS SMM. On the
#    Aurora R7 this prevents the board from latching an 800 MHz throttle state
#    after a transient thermal event.
#
#  TARGET VARSTORE
#    Setup(1) - GUID EC87D643-EBA4-4BB5-A1E5-3F3E36B20DA9, VarStoreId 0x1,
#    Size 0x10D3. Both values are 8-bit.
#
#  RUN ORDER
#    01_read_backup.nsh -> 02 -> 03 -> 04 -> 05 -> 06 -> cold reboot.
#
#  WARNING
#    This does not disable the CPU's own thermal protection. Tjmax shutdown
#    and the thermal control circuit remain active. It only removes the
#    external PROCHOT# throttle path and the DTS SMM reporting path.
# =============================================================================

# Bi-directional PROCHOT# -> Disabled. External agents can no longer drive
# PROCHOT# to force the 800 MHz throttle state.
# IFR: QuestionId 0x1D4, Size 8, default Enabled (0x1). Verified value 0x0.
setup_var.efi Setup(1):0x561=0x0

# DTS SMM -> Disabled. ACPI thermal management uses EC-reported temperature
# values; the DTS SMM reporting path is not used.
# IFR: QuestionId 0x1CF, Size 8, default Disabled (0x0).
# Verified value 0x0 (idempotent write, pins the default).
setup_var.efi Setup(1):0x695=0x0
