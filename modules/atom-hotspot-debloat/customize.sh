#!/system/bin/sh
# SukiSU-Nova / KernelSU Systemless Debloat Module for Redmi 10X 5G (atom / MIUI 13)
# 仅移除安全审计通过的冗余组件，严格避开 MIUI 防卡米与 5G 热点/基带/工程模式红线

SKIPUNZIP=0

ui_print "============================================="
ui_print " Redmi 10X 5G (atom) 5G 热点专机无损精简模块 "
ui_print "============================================="

# KernelSU / SukiSU-Nova 原生 REMOVE 列表（自动在 OverlayFS 创建白名单 whiteout，不动分区）
CANDIDATE_REMOVE="
/system/app/MSA
/system/app/MiuiDaemon
/system/app/MiBugReport
/system/app/CatchLog
/system/app/CatcherPatch
/system/app/DebugLoggerUI
/system/app/GnssDebugReport
/system/app/MDMConfig
/system/app/MDMLSample
/system/app/mab
/system/priv-app/Traceur
/system/app/Joyose
/system/app/VoiceAssist
/system/priv-app/VoiceTrigger
/system/priv-app/VoiceCommand
/system/priv-app/VoiceUnlock
/system/product/app/mi_aiasst_service
/system/app/AiAsstVision
/system/app/HybridPlatform
/system/app/HybridAccessory
/system/priv-app/MIUIPersonalAssistant
/system/priv-app/MIUIQuickSearchBox
/system/app/MIUISuperMarket
/system/priv-app/MiGameCenterSDKService
/system/priv-app/MIUIVideo
/system/priv-app/MIUIMusic
/system/app/MIpay
/system/app/PaymentService
/system/priv-app/MIUIYellowPage
/system/priv-app/MIUIVipService
/system/priv-app/MIService
/system/priv-app/MIShare
/system/app/MiConnectService
/system/app/MiLink
/system/priv-app/MIUIMirror
/system/priv-app/barrage
/system/app/MiuiContentCatcher
/system/priv-app/MIUIContentExtension
/system/app/TranslationService
/system/app/KSICibaEngine
/system/app/XMCloudEngine
/system/app/MIUIFrequentPhrase
/system/app/MIUITouchAssistant
/system/app/com.xiaomi.macro
/system/priv-app/MIUIAod
/system/app/LiveWallpapersPicker
/system/app/BasicDreams
/system/product/app/PhotoTable
/system/app/Protips
/system/system_ext/app/FM
/system/app/MiuiPrintSpoolerBeta
/system/priv-app/BuiltInPrintService
/system/app/GooglePrintRecommendationService
/system/app/BluetoothMidiService
/system/priv-app/MiRcs
/system/app/VsimCore
/system/app/Updater
/system/app/CloudService
/system/app/MiCloudSync
/system/priv-app/CloudBackup
/system/priv-app/RtMiCloudSDK
/system/app/XiaomiServiceFrameworkCN
/system/app/XMSFKeeperAll
"

REMOVE=""
COUNT=0
for p in $CANDIDATE_REMOVE; do
    # 兼容 /system/product -> /product 与 /system/system_ext -> /system_ext
    real_p="$p"
    case "$p" in
        /system/product/*) [ -e "$p" ] || real_p="${p#/system}" ;;
        /system/system_ext/*) [ -e "$p" ] || real_p="${p#/system}" ;;
    esac
    if [ -e "$real_p" ]; then
        REMOVE="$REMOVE
$p"
        COUNT=$((COUNT + 1))
    fi
done

ui_print "- 已匹配本机系统冗余目录: ${COUNT} 个（Systemless 无损隐藏）"
ui_print "- 完整保留: 5G 热点/基带、MTK 工程模式、安全中心、查找设备、文件管理、浏览器、GMS"
ui_print "- 卸载本模块并重启即可 100% 恢复原样"
