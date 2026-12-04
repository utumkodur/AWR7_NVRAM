# =============================================================================
#  AWR7_NVRAM - 05_dpc_latency_tuning.nsh
#  Alienware Aurora R7 (DELL SHADOWCAT, Intel Z370)
#  PCIe/DMI power management, C-state policy and SATA LPM
#  Release: v2.0
# -----------------------------------------------------------------------------
#  WHAT THIS DOES
#    Removes PCIe/DMI link power-state transitions and C-state demotion paths
#    that add wake latency (DPC latency) on the Aurora R7. Native PCIe control
#    is handed to the OS, legacy IO stays at low latency and SATA aggressive
#    link power management is disabled.
#
#  TARGET VARSTORE
#    Setup(1) - GUID EC87D643-EBA4-4BB5-A1E5-3F3E36B20DA9, VarStoreId 0x1,
#    Size 0x10D3. All values below are 8-bit.
#
#  RUN ORDER
#    01_read_backup.nsh -> 02 -> 03 -> 04 -> 05 -> 06 -> cold reboot.
#
#  WARNING
#    Disabling C-states and ASPM raises idle power draw and CPU temperature.
#    Revert this script if the system is used primarily for low-load work.
# =============================================================================

# Native PCIE Enable -> Enabled. The OS owns PCIe native hot-plug, PME, AER,
# capability-structure and LTR control.
# IFR: QuestionId 0x86, Size 8, default Disabled (0x0). Verified value 0x1.
setup_var.efi Setup(1):0x4=0x1

# PCI Delay Optimization -> Enabled. Enables the firmware ACPI latency
# optimizations.
# IFR: QuestionId 0x9D, Size 8, default Disabled (0x0). Verified value 0x1.
setup_var.efi Setup(1):0xC=0x1

# PEG 0:1:0 ASPM -> Disabled. Prevents the discrete GPU link from entering
# L0s/L1 low-power states.
# IFR: QuestionId 0x482, Size 8, default Auto (0x4). Verified value 0x0.
setup_var.efi Setup(1):0x76E=0x0

# DMI Link ASPM Control (SA side) -> Disabled.
# IFR: QuestionId 0x46A, Size 8, default L1 (0x2). Verified value 0x0.
setup_var.efi Setup(1):0x81F=0x0

# PCI Express Clock Gating -> Disabled. Note the inverted IFR encoding:
# 0x0 = Enabled (default), 0x1 = Disabled.
# IFR: QuestionId 0x5AC, Size 8, default Enabled (0x0). Verified value 0x1.
setup_var.efi Setup(1):0x9AD=0x1

# DMI Link ASPM Control (PCH side) -> Disabled.
# IFR: QuestionId 0x5AE, Size 8, default Enabled (0x1). Verified value 0x0.
setup_var.efi Setup(1):0xD3D=0x0

# Legacy IO Low Latency -> Enabled. Keeps legacy IO at low latency regardless
# of power state.
# IFR: QuestionId 0x5AD, Size 8, default Disabled (0x0). Verified value 0x1.
setup_var.efi Setup(1):0xF58=0x1

# Race To Halt (RTH) -> Disabled. Stops the firmware from raising frequency to
# enter package C-states faster.
# IFR: QuestionId 0x34 / 0xE4, Size 8, default Enabled (0x1). Verified 0x0.
setup_var.efi Setup(1):0x4F5=0x0

# CState Pre-Wake -> Disabled. Sets POWER_CTL MSR 0x1FC bit 30.
# IFR: QuestionId 0xF9, Size 8, default Enabled (0x1). Verified value 0x0.
setup_var.efi Setup(1):0x521=0x0

# C-State Auto Demotion -> Disabled (0x0).
# IFR: QuestionId 0xF5, Size 8, default C1 and C3 (0x3). Verified value 0x0.
setup_var.efi Setup(1):0x522=0x0

# C-State Un-demotion -> Disabled (0x0).
# IFR: QuestionId 0xF6, Size 8, default C1 and C3 (0x3). Verified value 0x0.
setup_var.efi Setup(1):0x523=0x0

# Package C State Limit -> C0/C1 (0x0). Limits the package to the shallowest
# state, removing package C-state exit latency.
# IFR: QuestionId 0xFB, Size 8, default Auto (0xFF). Verified value 0x0.
setup_var.efi Setup(1):0x52F=0x0

# Aggressive LPM Support (SATA) -> Disabled. Prevents the PCH from aggressively
# entering SATA link power states.
# IFR: QuestionId 0x5FD, Size 8, default Enabled (0x1). Verified value 0x0.
setup_var.efi Setup(1):0x982=0x0
