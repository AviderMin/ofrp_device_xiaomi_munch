#
# Copyright (C) 2022 The Android Open Source Project
# Copyright (C) 2022 SebaUbuntu's TWRP device tree generator
#
# SPDX-License-Identifier: Apache-2.0
#

LOCAL_PATH := $(call my-dir)

ifeq ($(TARGET_DEVICE),munch)
include $(call all-subdir-makefiles,$(LOCAL_PATH))

# Runs after bootable/recovery/orangefox.mk so we override its dhcptool -> dhcpdbg
# symlink, install wpa_cli idempotently for incremental builds, and prune stale
# incremental artifacts. Uses $(DEVICE_PATH) because += expands lazily.
BOARD_RECOVERY_IMAGE_PREPARE += \
    rm -f "$(TARGET_RECOVERY_ROOT_OUT)/system/etc/vintf/manifest/boot-service.qti.xml";
BOARD_RECOVERY_IMAGE_PREPARE += \
    rm -f "$(TARGET_RECOVERY_ROOT_OUT)/system/bin/dhcptool" && \
    cp -fp "$(DEVICE_PATH)/recovery/root/system/bin/kona-dhcptool.sh" "$(TARGET_RECOVERY_ROOT_OUT)/system/bin/dhcptool" && \
    rm -f "$(TARGET_RECOVERY_ROOT_OUT)/system/bin/kona-dhcptool.sh" && \
    chmod 0755 "$(TARGET_RECOVERY_ROOT_OUT)/system/bin/dhcptool";
BOARD_RECOVERY_IMAGE_PREPARE += \
    cp -fp "$(TARGET_OUT_VENDOR_EXECUTABLES)/wpa_cli" "$(TARGET_RECOVERY_ROOT_OUT)/system/bin/wpa_cli.real" && \
    cp -fp "$(DEVICE_PATH)/recovery/root/system/bin/kona-wpa-cli.sh" "$(TARGET_RECOVERY_ROOT_OUT)/system/bin/wpa_cli" && \
    rm -f "$(TARGET_RECOVERY_ROOT_OUT)/system/bin/kona-wpa-cli.sh" && \
    chmod 0755 "$(TARGET_RECOVERY_ROOT_OUT)/system/bin/wpa_cli" "$(TARGET_RECOVERY_ROOT_OUT)/system/bin/wpa_cli.real";
BOARD_RECOVERY_IMAGE_PREPARE += \
    rm -f \
        "$(TARGET_RECOVERY_ROOT_OUT)/vendor/lib64/libtinyalsa.so" \
        "$(TARGET_RECOVERY_ROOT_OUT)/vendor/lib64/vendor.awa.wavelib.so" \
        "$(TARGET_RECOVERY_ROOT_OUT)/vendor/lib64/libkeymasterprovision.so" \
        "$(TARGET_RECOVERY_ROOT_OUT)/vendor/lib64/libsoc_helper.so" \
        "$(TARGET_RECOVERY_ROOT_OUT)/vendor/lib64/vendor.qti.hardware.qseecom@1.0.so";
endif
