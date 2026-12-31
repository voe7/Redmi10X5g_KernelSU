#!/system/bin/sh
# Redmi 10X 5G (atom) 专职 5G 热点网络运行时优化脚本
# 刷入新内核并安装 SukiSU-Nova 后，放到 /data/adb/service.d/99_hotspot_net.sh 并 chmod 755

# 等待网络子系统就绪
sleep 15

# 1. 启用 BBR + FQ_CODEL（抗热点满载延迟；若想切换 fq 可改为 fq）
if grep -qw bbr /proc/sys/net/ipv4/tcp_available_congestion_control 2>/dev/null; then
    sysctl -w net.core.default_qdisc=fq_codel 2>/dev/null || sysctl -w net.core.default_qdisc=fq 2>/dev/null
    sysctl -w net.ipv4.tcp_congestion_control=bbr 2>/dev/null
fi

# 2. 5G 高带宽 + QUIC/UDP 代理（mihomo / Hysteria2 / TUIC）大缓冲区调优
sysctl -w net.core.rmem_max=16777216 2>/dev/null
sysctl -w net.core.wmem_max=16777216 2>/dev/null
sysctl -w net.core.rmem_default=1048576 2>/dev/null
sysctl -w net.core.wmem_default=1048576 2>/dev/null
sysctl -w net.ipv4.tcp_rmem="4096 262144 16777216" 2>/dev/null
sysctl -w net.ipv4.tcp_wmem="4096 262144 16777216" 2>/dev/null
sysctl -w net.ipv4.udp_rmem_min=16384 2>/dev/null
sysctl -w net.ipv4.udp_wmem_min=16384 2>/dev/null

# 3. 热点转发并发与连接跟踪表调优
sysctl -w net.core.netdev_max_backlog=16384 2>/dev/null
sysctl -w net.core.somaxconn=8192 2>/dev/null
sysctl -w net.netfilter.nf_conntrack_max=131072 2>/dev/null
sysctl -w net.ipv4.tcp_max_syn_backlog=8192 2>/dev/null
sysctl -w net.ipv4.tcp_tw_reuse=1 2>/dev/null
sysctl -w net.ipv4.tcp_fin_timeout=15 2>/dev/null
sysctl -w net.ipv4.tcp_mtu_probing=1 2>/dev/null
sysctl -w net.ipv4.tcp_fastopen=3 2>/dev/null
sysctl -w net.ipv4.tcp_slow_start_after_idle=0 2>/dev/null

# 4. 关闭 Doze 深度休眠，防止熄屏后热点/代理断流
dumpsys deviceidle disable 2>/dev/null || true
