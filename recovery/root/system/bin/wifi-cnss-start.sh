#!/system/bin/sh
set -e

# Keep CNSS calibration and sockets in memory even when Android /data is mounted.
# Init gives this service its own mount namespace.
mount -o rprivate none /
mount -t tmpfs -o mode=0755,nosuid,nodev,noexec tmpfs /data
mkdir -p /data/vendor/wifi/sockets
exec /system/bin/cnss-daemon -n -l
