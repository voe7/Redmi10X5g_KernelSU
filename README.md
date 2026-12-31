# Redmi 10X 5G (`atom`) SukiSU-Nova + SUSFS 5G 热点专机云编译仓

面向 **Redmi 10X 5G (`atom` / `mt6873` / MIUI 13 `V13.0.8.0.SJHCNXM`)** 的轻量级 GitHub Actions 云编译工程（Plan A）。

## 特性清单
- **上游内核**：`mt6873-dev/android_kernel_xiaomi_mt6875`（`SukiSU-Ultra` 分支，Linux 4.14.357-openela，已内置 MTK Wi-Fi/BT/GPS/FPSGO 驱动，匹配原厂 Clang 11.0.1 r383902）
- **Root 方案**：**SukiSU-Nova**（原 SukiSU-Ultra，`builtin` 分支）+ 管理器层内置 Zygisk（NyaZygisk）
- **内核级隐藏**：**SUSFS**（通过 `JackA1ltman/NonGKI_Kernel_Build_2nd` 的 4.14 补丁 + 内联 Hook 自动合入）
- **KPM 说明**：SukiSU-Nova 源码明确限定仅 Linux 5.10+ 支持 KPM，4.14 显式禁用 `CONFIG_KPM`
- **5G 热点网络特调**（[configs/hotspot_network.fragment](configs/hotspot_network.fragment)）：
  - `BBR` 拥塞控制（默认）
  - `FQ_CODEL`（默认，抗热点满载延迟 Bufferbloat）+ `FQ`
  - `TPROXY` + `SOCKET` 透明代理内置
  - `IP_NF_TARGET_TTL` + `IP6_NF_TARGET_HL`（改 TTL/HL 防热点识别限速）

---

## 一、云端编译步骤

1. 在 GitHub 上新建一个仓库（**私有或公开均可**，本地 `backup/` 已被 `.gitignore` 严格排除）。
2. 将本目录推送到 GitHub：
   ```bash
   git remote add origin <你的GitHub仓库URL>
   git branch -M main
   git push -u origin main
   ```
3. 打开 GitHub 仓库 → **Actions** → 选择 **Build Redmi 10X 5G (atom) SukiSU-Nova Kernel** → 点击 **Run workflow**：
   - `enable_susfs`: `true`
   - `strict_susfs_patch`: `true`（若 4.14.357 存在个别补丁行号偏移，会自动打包上传 `susfs-rej-files-*.tar.gz` 方便精准修复）
   - `enable_hotspot_tuning`: `true`
4. 编译约 12~18 分钟，成功后在 Artifacts 下载 `atom-sukisu-kernel-*.zip` 并解压得到 `Image.gz`。

---

## 二、本地无损打包 `boot.img`（macOS / Linux）

基于已备份的**纯净原厂** `backup/partitions/stock_boot.img` 替换内核（保留原厂 ramdisk、dtb 与 header v2 结构）：

```bash
python3 scripts/repack_boot.py \
  --stock backup/partitions/stock_boot.img \
  --kernel /path/to/Image.gz \
  --output out/atom_sukisu_boot.img
```

---

## 三、从 Magisk 31.1 安全迁移并 Fastboot 刷入

### 刷入前准备（在手机上操作）
1. **先禁用 `rezygisk` 模块**（避免切换 SukiSU-Nova 开启内置 Zygisk 时双 Zygisk 冲突）。
2. 在 Magisk App 中点击「卸载 Magisk → 还原原厂镜像」（或直接用下面的纯净重打包 `boot.img` 覆盖；其余 `/data/adb/modules` 下的 `box4`、`acc`、`djs`、`zygisk_lsposed`、`hma_oss_zygisk`、`tricky_store`、`playintegrityfix` 会保留）。
3. 提前在手机上下载安装最新 **SukiSU-Nova Manager APK**（`SukiSU-Nova/SukiSU-Nova` Releases）。

### Fastboot 刷入
```bash
adb reboot bootloader
# 注：platform-tools 37+ 若提示 fetch super unknown command，可加 --disable-super-optimization 或改用 r34.0.5
fastboot --disable-super-optimization flash boot out/atom_sukisu_boot.img
fastboot reboot
```

### 刷入后验证、热点优化与 Systemless 无损精简
```bash
# 验证内核、BBR、FQ_CODEL、TPROXY
adb shell 'uname -a; cat /proc/sys/net/ipv4/tcp_congestion_control; cat /proc/sys/net/core/default_qdisc; zcat /proc/config.gz | grep -E "CONFIG_(KSU|KSU_SUSFS|TCP_CONG_BBR|NET_SCH_FQ|TPROXY|TTL)="'

# 部署开机 5G 热点网络运行时优化脚本
adb push scripts/hotspot_sysctl.sh /data/local/tmp/hotspot_net_opt.sh
adb shell 'su -c "cp /data/local/tmp/hotspot_net_opt.sh /data/adb/service.d/hotspot_net_opt.sh && chmod 755 /data/adb/service.d/hotspot_net_opt.sh && rm /data/local/tmp/hotspot_net_opt.sh"'

# 打包并安装 5G 热点专机 Systemless 无损精简模块（需先在 SukiSU-Nova 安装 meta-overlayfs 元模块）
(cd modules/atom-hotspot-debloat && zip -r9 ../../out/atom-hotspot-debloat-v1.0.0.zip .)
adb push out/atom-hotspot-debloat-v1.0.0.zip /sdcard/Download/
adb shell 'su -c "/data/adb/ksud module install /sdcard/Download/atom-hotspot-debloat-v1.0.0.zip"'
```

### 紧急回滚（10 秒救砖）
若开机异常，长按 **电源 + 音量下** 进 Fastboot 执行任一条：
```bash
# 恢复迁移前的 Magisk 31.1 环境
fastboot flash boot backup/partitions/boot.img && fastboot reboot

# 或恢复纯净原厂内核
fastboot flash boot backup/partitions/stock_boot.img && fastboot reboot
```
