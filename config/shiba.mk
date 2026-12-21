# SPDX-FileCopyrightText: murikbmx
# SPDX-License-Identifier: Apache-2.0
#
# Personal additions to the GrapheneOS shiba (Pixel 8) product.
# Inherited from vendor/adevtool/config/mk/google_devices/device/shiba/device.mk.

MURIKBMX_DIR := vendor/murikbmx

# Slow charging (usb_5v_only): property driven, applied by init
PRODUCT_PACKAGES += \
    init.murikbmx.charging.rc
