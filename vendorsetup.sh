#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-or-later

if [[ ${FOX_BUILD_DEVICE:-} == munch ]]; then
    export FOX_VIRTUAL_AB_DEVICE=1
    export OF_FORCE_PREBUILT_KERNEL=1
    export OF_DEFAULT_KEYMASTER_VERSION=4.0
    export FOX_USE_UPDATED_MAGISKBOOT=1
    # The v3 recovery-as-boot image contains recovery's init in place of Android's.
    export OF_NO_REFLASH_CURRENT_ORANGEFOX=1
    export FOX_DISABLE_UPDATEZIP=1
fi
