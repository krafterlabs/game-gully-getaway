# What every APK must meet; scripts/check-apk.sh reads this.
# Google Play's floor for new apps and updates
min_target=36
# our own budget (Play allows 200 MB): raise it only for something players get in return
max_bytes=$((50 * 1024 * 1024))
