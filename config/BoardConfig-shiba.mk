# SPDX-FileCopyrightText: murikbmx
# SPDX-License-Identifier: Apache-2.0
#
# Board-level additions for shiba (Pixel 8): SELinux policy.
# Included from vendor/adevtool/config/mk/google_devices/device/shiba/BoardConfig-base.mk.

SYSTEM_EXT_PUBLIC_SEPOLICY_DIRS += vendor/murikbmx/sepolicy/system_ext/public
SYSTEM_EXT_PRIVATE_SEPOLICY_DIRS += vendor/murikbmx/sepolicy/system_ext/private
BOARD_VENDOR_SEPOLICY_DIRS += vendor/murikbmx/sepolicy/vendor
