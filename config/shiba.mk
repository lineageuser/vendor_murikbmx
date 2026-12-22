# SPDX-FileCopyrightText: murikbmx
# SPDX-License-Identifier: Apache-2.0
#
# Personal additions to the GrapheneOS shiba (Pixel 8) product.
# Inherited from vendor/adevtool/config/mk/google_devices/device/shiba/device.mk.

MURIKBMX_DIR := vendor/murikbmx

# Slow charging (usb_5v_only): property driven, applied by init
PRODUCT_PACKAGES += \
    init.murikbmx.charging.rc

# Regional restrictions (VoLTE, VoWiFi, video calling, RCS, 5G)
# Based on https://github.com/klab7/Pixel-Regional-Restrictions-Disabler
# The US SIM country for user apps is in TelephonyManager.getSimCountryIsoForPhone()
PRODUCT_SYSTEM_EXT_PROPERTIES += \
    persist.dbg.ims_volte_enable=1 \
    persist.dbg.volte_avail_ovr=1 \
    persist.dbg.vt_avail_ovr=1 \
    persist.dbg.wfc_avail_ovr=1 \
    persist.radio.volte.dan_support=true \
    persist.radio.rat_on=combine \
    persist.radio.data_ltd_sys_ind=1 \
    persist.radio.data_con_rprt=1 \
    persist.radio.calls.on.ims=1 \
    persist.radio.VT_ENABLE=1 \
    persist.radio.VT_HYBRID_ENABLE=1 \
    persist.radio.force_on_dc=true \
    persist.radio.NO_STAPA=1 \
    persist.sys.cust.lte_config=true \
    persist.rcs.supported=1 \
    persist.data.iwlan=1 \
    persist.data.iwlan.enable=true \
    persist.data.iwlan.ipsec.ap=1

PRODUCT_VENDOR_PROPERTIES += \
    persist.vendor.radio.5g=1 \
    persist.vendor.radio.5g_mode_pref=1 \
    persist.vendor.radio.5g_mode_pref_0=1 \
    persist.vendor.radio.5g_mode_pref_1=1 \
    persist.vendor.radio.calls.on.ims=1 \
    persist.vendor.radio.data_con_rprt=1 \
    persist.vendor.radio.data_ltd_sys_ind=1 \
    persist.vendor.radio.enable_temp_dds=true \
    persist.vendor.radio.force_ltd_sys_ind=1 \
    persist.vendor.radio.force_on_dc=true \
    persist.vendor.radio.manual_nw_rej_ct=1 \
    persist.vendor.radio.redir_party_num=1 \
    ro.vendor.radio.5g=3

# BCR (Basic Call Recorder) as a privileged system app
$(call inherit-product-if-exists, vendor/bcr/bcr.mk)

# Quick Tap (double tap on the back, Columbus CHRE nanoapp)
ifneq ($(wildcard packages/apps/ColumbusService/Android.bp),)
PRODUCT_PACKAGES += \
    ColumbusService
endif

# Battery ring around the front camera cutout (OLED screen)
PRODUCT_SYSTEM_EXT_PROPERTIES += \
    ro.lineage.battery_ring.supported=true

# Weather
ifneq ($(wildcard packages/apps/Weather/Android.bp),)
PRODUCT_PACKAGES += \
    Weather
endif

# Extra ringtones, alarms and notification sounds
$(call inherit-product, vendor/murikbmx/audio/audio.mk)

# Google Sans Flex font (fonts.xml / font_fallback.xml are configured in frameworks/base)
$(call inherit-product-if-exists, external/google-fonts/google-sans-flex/fonts.mk)

# Apps removed by init.murikbmx.charging.rc "overrides"; LiveWallpapersPicker is what pulls in the
# live wallpaper feature flag, which has to stay.
PRODUCT_PACKAGES += \
    android.software.live_wallpaper.xml

# SystemUI status bar padding
PRODUCT_PACKAGES += \
    MurikbmxSystemUIOverlayShiba

# Pure black dark theme (Settings.Secure berry_black_theme)
PRODUCT_PACKAGES += \
    LineageBlackTheme
