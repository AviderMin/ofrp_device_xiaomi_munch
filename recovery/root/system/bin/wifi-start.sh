#!/system/bin/sh
# Bring up QCA6390 before init reports the real supplicant service running.
exec >>/tmp/wifi-start.log 2>&1
set -e

if [ ! -r /firmware/image/qca6390/amss20.bin ]; then
    slot="$(getprop ro.boot.slot_suffix)"
    mkdir -p /firmware
    mount -t vfat -o ro,shortname=lower "/dev/block/bootdevice/by-name/modem${slot}" /firmware 2>/dev/null || true
fi

if [ ! -r /firmware/image/qca6390/amss20.bin ]; then
    echo "QCA6390 firmware unavailable under /firmware/image"
    exit 1
fi

if [ ! -d /sys/class/net/wlan0 ]; then
    # Axion's built-in WLAN driver requests the config without the chip subdirectory.
    config_dir=/system/etc/firmware/wlan/qca_cld
    ln -sfn qca6390/WCNSS_qcom_cfg.ini "$config_dir/WCNSS_qcom_cfg.ini"
    # WLAN probe needs the IPA SMMU configuration from the IPA driver.
    printf 1 > /dev/ipa || true
    setprop ctl.start wifi-qrtr
    setprop ctl.start wifi-cnss
    svc_tries=0
    until [ "$(getprop init.svc.wifi-qrtr)" = running ] &&
          [ "$(getprop init.svc.wifi-cnss)" = running ]; do
        if [ "$svc_tries" -ge 20 ]; then
            echo "Warning: timed out waiting for wifi-qrtr/wifi-cnss; continuing"
            break
        fi
        svc_tries=$((svc_tries + 1))
        sleep 0.1
    done
    if [ ! -d /sys/module/wlan ]; then
        insmod /system/lib/modules/qca_cld3_qca6390.ko
    fi
fi

if [ ! -d /sys/class/net/wlan0 ] && [ -w /dev/wlan ]; then
    printf ON > /dev/wlan || true
fi

# The driver may register wlan0 asynchronously (up to ~12s without wlan_mac.bin).
tries=0
until [ -d /sys/class/net/wlan0 ]; do
    if [ "$tries" -ge 60 ]; then
        echo "Timed out waiting for wlan0"
        exit 1
    fi
    tries=$((tries + 1))
    sleep 0.25
done

# The OrangeFox WLAN client uses this Unix control socket.
mkdir -p /tmp/recovery/sockets
chgrp wifi /tmp/recovery /tmp/recovery/sockets
chmod 0770 /tmp/recovery /tmp/recovery/sockets
setprop ctl.start wpa_supplicant
