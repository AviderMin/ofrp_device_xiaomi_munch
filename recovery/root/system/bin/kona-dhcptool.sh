#!/system/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Wrap AOSP dhcpdbg (installed as dhcptool) so OrangeFox receives net.<iface>.*
# properties and /etc/resolv.conf synchronously when a lease is acquired.

/system/bin/dhcpdbg "$@"
rc=$?
[ "${rc}" -eq 0 ] || exit "${rc}"

iface="${1:-wlan0}"
ip_address="$(/system/bin/ifconfig "${iface}" 2>/dev/null | /system/bin/awk '
    /inet / {
        for (i = 1; i <= NF; ++i) {
            value = $i
            sub(/^addr:/, "", value)
            if (value ~ /^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$/) {
                print value
                exit
            }
        }
    }')"
[ -n "${ip_address}" ] && /system/bin/setprop "net.${iface}.ipaddress" "${ip_address}"

gateway_hex="$(/system/bin/awk -v iface="${iface}" '
    NR > 1 && $1 == iface && $2 == "00000000" { print $3; exit }
' /proc/net/route 2>/dev/null)"
gateway=""
case "${gateway_hex}" in
    [0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F])
        byte1="$(printf '%d' "0x${gateway_hex#??????}")"
        upper="${gateway_hex%??}"
        byte2="$(printf '%d' "0x${upper#????}")"
        upper="${gateway_hex%????}"
        byte3="$(printf '%d' "0x${upper#??}")"
        byte4="$(printf '%d' "0x${gateway_hex%??????}")"
        gateway="${byte1}.${byte2}.${byte3}.${byte4}"
        ;;
esac
[ -n "${gateway}" ] && /system/bin/setprop "net.${iface}.gateway" "${gateway}"

dns1="$(/system/bin/getprop "net.${iface}.dns1")"
[ -n "${dns1}" ] || dns1="${gateway}"
dns2="$(/system/bin/getprop "net.${iface}.dns2")"
[ -n "${dns1}" ] && /system/bin/setprop "net.${iface}.dns1" "${dns1}"

tmp_resolv=/etc/resolv.conf.tmp
: > "${tmp_resolv}"
[ -n "${dns1}" ] && echo "nameserver ${dns1}" >> "${tmp_resolv}"
[ -n "${dns2}" ] && [ "${dns2}" != "${dns1}" ] &&
    echo "nameserver ${dns2}" >> "${tmp_resolv}"
/system/bin/chmod 0644 "${tmp_resolv}"
/system/bin/mv -f "${tmp_resolv}" /etc/resolv.conf

exit 0
