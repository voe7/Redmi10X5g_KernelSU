#!/system/bin/sh
# 幂等冻结清单中的所有上层冗余包（零 OverlayFS，已禁用的包自动跳过）

MODDIR="${0%/*}"

until [ "$(getprop sys.boot_completed)" = "1" ]; do
    sleep 2
done
sleep 5

NL="
"
DISABLED_NOW="${NL}$(pm list packages -d --user 0 2>/dev/null | tr -d '\r')${NL}"
INSTALLED_NOW="${NL}$(pm list packages --user 0 2>/dev/null | tr -d '\r')${NL}"

while IFS= read -r pkg; do
    case "$pkg" in
        ""|\#*) continue ;;
    esac
    case "$DISABLED_NOW" in
        *"${NL}package:${pkg}${NL}"*) continue ;;
    esac
    case "$INSTALLED_NOW" in
        *"${NL}package:${pkg}${NL}"*)
            pm disable-user --user 0 "$pkg" >/dev/null 2>&1 || true
            ;;
    esac
done < "$MODDIR/packages.list"
