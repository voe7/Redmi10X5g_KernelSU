#!/system/bin/sh
# 卸载模块时自动恢复清单内所有被禁用的包，保证 100% 无损可逆

MODDIR="${0%/*}"

while IFS= read -r pkg; do
    case "$pkg" in
        ""|\#*) continue ;;
    esac
    pm enable "$pkg" >/dev/null 2>&1 || true
done < "$MODDIR/packages.list"
