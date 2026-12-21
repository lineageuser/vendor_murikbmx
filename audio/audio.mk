# SPDX-FileCopyrightText: murikbmx
# SPDX-License-Identifier: Apache-2.0
#
# Extra ringtones, alarms and notification sounds

MURIKBMX_AUDIO := vendor/murikbmx/audio

# Alarms
PRODUCT_COPY_FILES += \
    $(MURIKBMX_AUDIO)/alarms/Breeze.ogg:$(TARGET_COPY_OUT_PRODUCT)/media/audio/alarms/Breeze.ogg \
    $(MURIKBMX_AUDIO)/alarms/Daydream.ogg:$(TARGET_COPY_OUT_PRODUCT)/media/audio/alarms/Daydream.ogg \
    $(MURIKBMX_AUDIO)/alarms/Sunrise.ogg:$(TARGET_COPY_OUT_PRODUCT)/media/audio/alarms/Sunrise.ogg

# Notifications
PRODUCT_COPY_FILES += \
    $(MURIKBMX_AUDIO)/notifications/Drop.ogg:$(TARGET_COPY_OUT_PRODUCT)/media/audio/notifications/Drop.ogg \
    $(MURIKBMX_AUDIO)/notifications/DropDouble.ogg:$(TARGET_COPY_OUT_PRODUCT)/media/audio/notifications/DropDouble.ogg \
    $(MURIKBMX_AUDIO)/notifications/Note.ogg:$(TARGET_COPY_OUT_PRODUCT)/media/audio/notifications/Note.ogg \
    $(MURIKBMX_AUDIO)/notifications/Viber.ogg:$(TARGET_COPY_OUT_PRODUCT)/media/audio/notifications/Viber.ogg \
    $(MURIKBMX_AUDIO)/notifications/WindChime.ogg:$(TARGET_COPY_OUT_PRODUCT)/media/audio/notifications/WindChime.ogg

# Ringtones
PRODUCT_COPY_FILES += \
    $(MURIKBMX_AUDIO)/ringtones/AcousticGuitar.ogg:$(TARGET_COPY_OUT_PRODUCT)/media/audio/ringtones/AcousticGuitar.ogg \
    $(MURIKBMX_AUDIO)/ringtones/BigAdventure.ogg:$(TARGET_COPY_OUT_PRODUCT)/media/audio/ringtones/BigAdventure.ogg \
    $(MURIKBMX_AUDIO)/ringtones/Fairyland.ogg:$(TARGET_COPY_OUT_PRODUCT)/media/audio/ringtones/Fairyland.ogg \
    $(MURIKBMX_AUDIO)/ringtones/SpaceAge.ogg:$(TARGET_COPY_OUT_PRODUCT)/media/audio/ringtones/SpaceAge.ogg
