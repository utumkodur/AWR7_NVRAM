# #############################################################################
#  AWR7_NVRAM - 01_read_backup.nsh
#  Alienware Aurora R7 (DELL SHADOWCAT, Intel Z370) - NVRAM baseline capture
#  Release: v2.0
# #############################################################################
#  PURPOSE
#    Read-only dump of every NVRAM offset modified by scripts 02 through 06.
#    This script performs NO writes. Every setup_var.efi line is a pure read
#    and the file contains no write operand anywhere.
#
#  USAGE (UEFI Shell)
#    fs0:\> 01_read_backup.nsh > fs0:\awr7_nvram_backup.txt
#
#    The redirection captures the complete baseline on the same FAT32 volume.
#    Run this script before applying any write script and again afterwards to
#    confirm that the expected values were applied.
#
#  SYNTAX (datasone setup_var.efi v0.3.0+)
#    1-byte value:  Setup(1):0xOFFSET
#    2-byte value:  Setup(1):0xOFFSET(2)
#    4-byte value:  Setup(1):0xOFFSET(4)
#
#    The suffix matches the IFR "Size: 8/16/32" field in
#    ifr/Setup_IFR_Reference.txt and little-endian byte order.
#
#  WARNING
#    This file must stay read-only. Never add a write operand to it.
# #############################################################################

echo ---- 02_unlock_cpu_oc.nsh ----

setup_var.efi Setup(1):0x527
setup_var.efi Setup(1):0x5D6
setup_var.efi Setup(1):0x919
setup_var.efi Setup(1):0x1010
setup_var.efi Setup(1):0x1011
setup_var.efi Setup(1):0x5D1
setup_var.efi Setup(1):0x698
setup_var.efi Setup(1):0x699
setup_var.efi Setup(1):0x69C(2)
setup_var.efi Setup(1):0x6BA
setup_var.efi Setup(1):0x68E
setup_var.efi Setup(1):0x6C8

echo ---- 03_power_vrm_tuning.nsh ----

setup_var.efi Setup(1):0x4FB(4)
setup_var.efi Setup(1):0x4FF
setup_var.efi Setup(1):0x501
setup_var.efi Setup(1):0x502(4)
setup_var.efi Setup(1):0x604(2)
setup_var.efi Setup(1):0x60C(2)
setup_var.efi Setup(1):0x644(2)

echo ---- 04_thermal_throttling_bypass.nsh ----

setup_var.efi Setup(1):0x561
setup_var.efi Setup(1):0x695

echo ---- 05_dpc_latency_tuning.nsh ----

setup_var.efi Setup(1):0x4
setup_var.efi Setup(1):0xC
setup_var.efi Setup(1):0x76E
setup_var.efi Setup(1):0x81F
setup_var.efi Setup(1):0x9AD
setup_var.efi Setup(1):0xD3D
setup_var.efi Setup(1):0xF58
setup_var.efi Setup(1):0x4F5
setup_var.efi Setup(1):0x521
setup_var.efi Setup(1):0x522
setup_var.efi Setup(1):0x523
setup_var.efi Setup(1):0x52F
setup_var.efi Setup(1):0x982

echo ---- 06_misc_and_memory.nsh ----

setup_var.efi Setup(1):0xD9E
setup_var.efi Setup(1):0xF0A
setup_var.efi Setup(1):0x1005
setup_var.efi Setup(1):0x8B9
setup_var.efi Setup(1):0x843

echo ---- 06_misc_and_memory.nsh (optional iGPU toggles) ----

setup_var.efi Setup(1):0x823
setup_var.efi Setup(1):0x829
