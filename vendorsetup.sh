#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-or-later

if [[ ${FOX_BUILD_DEVICE:-} == munch ]]; then
    export FOX_VIRTUAL_AB_DEVICE=1
    export FOX_USE_UPDATED_MAGISKBOOT=1
    # The upstream ZIP would replace the Android ramdisk in both boot slots.
    export FOX_DISABLE_UPDATEZIP=1
fi
