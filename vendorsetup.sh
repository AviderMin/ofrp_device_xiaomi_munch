#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-or-later

if [[ ${FOX_BUILD_DEVICE:-} == munch ]]; then
    export FOX_VIRTUAL_AB_DEVICE=1
    export FOX_SETTINGS_ROOT_DIRECTORY=/persist
    export FOX_MISCELLANEOUS_ROOT_DIRECTORY=/sdcard
    export FOX_ALLOW_EARLY_SETTINGS_LOAD=1
    export FOX_USE_UPDATED_MAGISKBOOT=1
    export FOX_USE_BUSYBOX_BINARY=1
    export FOX_ENABLE_APP_MANAGER=1
    export FOX_USE_BASH_SHELL=1
    export FOX_USE_TAR_BINARY=1
    export FOX_USE_XZ_UTILS=1
    export FOX_USE_LZ4_BINARY=1
    export FOX_USE_ZSTD_BINARY=1
    export FOX_USE_DATE_BINARY=1
    export FOX_DELETE_AROMAFM=1
fi
