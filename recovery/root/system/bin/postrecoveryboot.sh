#!/system/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later

# The FocalTech worker disables touch interrupts while handling firmware.
# Wait only when this boot logged an active worker; allow the UI on timeout.
checks=0
while /system/bin/dmesg | /system/bin/awk '
    /fts_fwupg_work:.*fw upgrade work function/ { busy = 1 }
    /fts_fwupg_auto_upgrade:.*FTS exit upgrade/ { busy = 0 }
    END { exit !busy }
'; do
    if [ "$checks" -ge 40 ]; then
        echo 'munch: timed out waiting for the FocalTech firmware worker'
        break
    fi
    checks=$((checks + 1))
    /system/bin/sleep 0.5
done
