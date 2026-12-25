# What every APK must meet; scripts/check-apk.sh reads this.
# Google Play's floor for new apps and updates
min_target=36
# our own budget (Play allows 200 MB). One APK carries the engine for arm64 and armv7, about 68 MiB built,
# so this sits just above that: raise it only for something players get in return
max_bytes=$((70 * 1024 * 1024))
