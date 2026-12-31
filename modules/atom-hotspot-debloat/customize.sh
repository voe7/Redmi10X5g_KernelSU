#!/system/bin/sh
# SukiSU-Nova / KernelSU Pure-PM Systemless Debloat Module v2.0.0
# 零 OverlayFS、零 meta-overlayfs 依赖，避免 Linux 4.14 RCU 死锁与共享库 NoClassDefFoundError

SKIPUNZIP=0

ui_print "=================================================="
ui_print " Redmi 10X 5G (atom) 5G 热点无损精简模块 v2.0.0 "
ui_print "=================================================="
ui_print "- 模式: 纯 pm disable-user --user 0（零 OverlayFS）"

COUNT=0
while IFS= read -r pkg; do
    case "$pkg" in
        ""|\#*) continue ;;
    esac
    COUNT=$((COUNT + 1))
done < "$MODPATH/packages.list"

ui_print "- 清单包含 ${COUNT} 个安全可冻结上层冗余包"
ui_print "- 完整保留: RtMiCloudSDK / 黄页 / 云框架 / 5G 热点 / 工程模式 / 安全中心 / GMS"
ui_print "- 开机后由 service.sh 自动确保冻结，卸载模块自动 100% 复原"
