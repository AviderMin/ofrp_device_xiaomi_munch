#!/system/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later

# Wait for the control socket only when WLAN bring-up or wpa_supplicant is active.
if [ "$#" -ge 5 ] && [ "$1" = -i ] && [ "$3" = -p ] && [ ! -S "$4/$2" ]; then
    tries=0
    while [ ! -S "$4/$2" ] && [ "$tries" -lt 64 ]; do
        case "$(/system/bin/getprop sys.fox.wlan.up):$(/system/bin/getprop init.svc.wifi-prepare):$(/system/bin/getprop init.svc.wpa_supplicant)" in
            1:*|*:running:*|*:running|*:restarting) ;;
            *) break ;;
        esac
        tries=$((tries + 1))
        sleep 0.25
    done
fi
exec /system/bin/wpa_cli.real "$@"
