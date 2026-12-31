#!/system/bin/sh
# 卸载模块时自动恢复被 pm disable-user 禁用的包，保证 100% 无损可逆

RESTORE_PKGS="
com.miui.analytics
com.miui.vpnsdkmanager
com.google.android.marvin.talkback
"

for pkg in $RESTORE_PKGS; do
    pm enable "$pkg" >/dev/null 2>&1 || true
done
