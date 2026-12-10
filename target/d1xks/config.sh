#
# Copyright (C) 2024 BlackMesa123
# Copyright (C) 2026 OneROM contributors
#
# This program is free software: you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation, either version 3 of the License, or
# (at your option) any later version.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with this program.  If not, see <http://www.gnu.org/licenses/>.
#

# Device configuration file for Galaxy Note10 5G (Exynos, Korea) (d1xks)
# Values verified against stock SM-N971N/KOO N971NKSU2HXJ2 (One UI 4.1, Android 12)
# unless marked otherwise. Platform-level choices follow EternityROM/ImpulseROM exynos9825.
TARGET_NAME="Galaxy Note10 5G (Exynos)"
TARGET_CODENAME="d1xks"
TARGET_ASSERT_MODEL=("SM-N971N")
TARGET_PLATFORM="exynos9825"
# Firmware is imported locally from a Samfw package (out/odin/SM-N971N_KOO/.downloaded),
# so the third field is the stock PDA version, not an IMEI. Never commit an IMEI here.
TARGET_FIRMWARE="SM-N971N/KOO/N971NKSU2HXJ2"
# 한국 CSC(OKR: KOO, SKC, KTC, LUC)용 Galaxy S24 FE 한국판. Samfw에서 가져옴 (out/odin/SM-S721N_KOO/.downloaded)
# unica/mods/csc가 이 펌웨어의 prism(app, priv-app, preload 제외)과 optics를 사용
TARGET_EXTRA_FIRMWARES=("SM-S721N/KOO/S721NKSUFEZJB")
TARGET_CSC_FIRMWARE="SM-S721N/KOO"
TARGET_API_LEVEL=31
TARGET_PRODUCT_FIRST_API_LEVEL=28
TARGET_VNDK_VERSION=31
TARGET_SINGLE_SYSTEM_IMAGE="r12s_native"
TARGET_OS_FILE_SYSTEM="ext4"
TARGET_SUPER_PARTITION_SIZE=0
TARGET_SUPER_GROUP_NAME="none"
TARGET_SUPER_GROUP_SIZE=0
TARGET_HAS_SYSTEM_EXT=false
TARGET_BOOT_DEVICE_PATH="/dev/block/by-name"

# SEC Product Feature
TARGET_AUTO_BRIGHTNESS_TYPE="4"
TARGET_DVFS_CONFIG_NAME="dvfs_policy_makalu_xx"
TARGET_NFC_CHIP_VENDOR="SLSI"
TARGET_FP_SENSOR_CONFIG="google_touch_display_ultrasonic"
TARGET_HAS_MASS_CAMERA_APP=false
TARGET_HAS_QHD_DISPLAY=false
TARGET_LCD_DENSITY="420"
TARGET_HFR_MODE="0"
TARGET_HFR_SUPPORTED_REFRESH_RATE="60"
TARGET_HFR_DEFAULT_REFRESH_RATE="60"
TARGET_DISPLAY_CUTOUT_TYPE="center"
TARGET_HFR_SEAMLESS_BRT="none"
TARGET_HFR_SEAMLESS_LUX="none"
TARGET_IS_ESIM_SUPPORTED=false
# 순정은 HW mDNIe(65303, 3)이나 HW mDNIe 패치가 One UI 9 services.jar에 적용 안 됨. OneROM S10과 같은 donor 값 사용
TARGET_HAS_HW_MDNIE=false
TARGET_MDNIE_SUPPORTED_MODES="37905"
TARGET_MDNIE_WEAKNESS_SOLUTION_FUNCTION="0"
TARGET_SUPPORT_WIFI_7=false
TARGET_SUPPORT_HOTSPOT_DUALAP=false
TARGET_SUPPORT_HOTSPOT_WPA3=true
TARGET_SUPPORT_HOTSPOT_6GHZ=false
TARGET_SUPPORT_HOTSPOT_WIFI_6=true
TARGET_SUPPORT_HOTSPOT_ENHANCED_OPEN=true
TARGET_AUDIO_SUPPORT_ACH_RINGTONE=false
TARGET_AUDIO_SUPPORT_VIRTUAL_VIBRATION=true
