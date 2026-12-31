#!/system/bin/sh
# 开机后确保 /data/app 中残留的预装更新版冗余组件保持禁用状态

until [ "$(getprop sys.boot_completed)" = "1" ]; do
    sleep 2
done
sleep 5

DISABLE_PKGS="
com.miui.analytics
com.miui.vpnsdkmanager
com.google.android.marvin.talkback
"

for pkg in $DISABLE_PKGS; do
    if pm path "$pkg" >/dev/null 2>&1; then
        pm disable-user --user 0 "$pkg" >/dev/null 2>&1 || true
    fi
done
