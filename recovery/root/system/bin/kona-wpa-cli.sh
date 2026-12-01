#!/system/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later

# OrangeFox falls back to wpa_cli if its first SCAN precedes socket creation.
if [ "$#" -eq 5 ] && [ "$1" = -i ] && [ "$2" = wlan0 ] &&
   [ "$3" = -p ] && [ "$4" = /tmp/recovery/sockets ] && [ "$5" = SCAN ]; then
    tries=0
    until [ -S "$4/$2" ] || [ "$tries" -ge 20 ]; do
        tries=$((tries + 1))
        sleep 0.25
    done
fi
exec /system/bin/wpa_cli.real "$@"
