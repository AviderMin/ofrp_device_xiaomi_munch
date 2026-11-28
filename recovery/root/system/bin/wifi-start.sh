#!/system/bin/sh
# Start the stock QCA6390 driver before handing the init service to supplicant.
exec >>/tmp/wifi-start.log 2>&1
set -e

if [ ! -r /firmware/image/qca6390/amss20.bin ]; then
    echo "QCA6390 firmware unavailable under /firmware/image"
    exit 1
fi

if [ ! -d /sys/class/net/wlan0 ]; then
    # Axion's built-in WLAN driver requests the config without the chip subdirectory.
    config_dir=/system/etc/firmware/wlan/qca_cld
    ln -sfn qca6390/WCNSS_qcom_cfg.ini "$config_dir/WCNSS_qcom_cfg.ini"
    # WLAN probe needs the IPA SMMU configuration from the IPA driver.
    printf 1 > /dev/ipa
    setprop ctl.start munch-wifi-qrtr
    setprop ctl.start munch-wifi-cnss
    if [ ! -d /sys/module/wlan ]; then
        insmod /system/lib/modules/qca_cld3_qca6390.ko
    fi
fi

if [ ! -d /sys/class/net/wlan0 ]; then
    printf ON > /dev/wlan
fi

# wpa_cli runs as wifi and creates its reply socket directly under /tmp.
chmod 1777 /tmp
mkdir -p /tmp/recovery
chgrp wifi /tmp/recovery
chmod 0750 /tmp/recovery
exec /system/bin/wpa_supplicant -Dnl80211 -i wlan0 -c /system/etc/wifi/wpa_supplicant.conf
