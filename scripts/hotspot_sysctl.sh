#!/system/bin/sh
# =============================================================================
# Redmi 10X 5G (atom / MT6875, 6GB RAM, Linux 4.14.357 SukiSU-Nova + BBR + FQ_CODEL)
# 专用于 5G 热点 + box4 (Mihomo TPROXY) 的统一网络内核参数优化
# 部署位置: /data/adb/service.d/hotspot_net_opt.sh (chmod 755)
# =============================================================================

LOG="/data/adb/box/run/net_opt.log"

until [ "$(getprop sys.boot_completed)" = "1" ]; do
  sleep 2
done
sleep 3

w() {
  if [ -e "/proc/sys/$1" ]; then
    echo "$2" > "/proc/sys/$1" 2>/dev/null
  fi
}

{
  echo "=== $(date '+%Y-%m-%d %H:%M:%S') Redmi 10X Hotspot Net Opt ==="

  # 1) TCP/UDP 缓冲区：默认 256KB、上限 16MB（兼容 5G 高吞吐 + QUIC/UDP 代理不丢包，控制 6GB 内存占用）
  w net/core/rmem_default 262144
  w net/core/wmem_default 262144
  w net/core/rmem_max 16777216
  w net/core/wmem_max 16777216
  w net/ipv4/tcp_rmem "4096 262144 16777216"
  w net/ipv4/tcp_wmem "4096 262144 16777216"
  w net/ipv4/tcp_moderate_rcvbuf 1
  w net/ipv4/udp_rmem_min 16384
  w net/ipv4/udp_wmem_min 16384
  w net/ipv4/tcp_notsent_lowat 131072

  # 2) 队列调度与拥塞控制：优先使用新内核内置的 fq_codel + bbr（自动兼容回退 cubic）
  if grep -qw bbr /proc/sys/net/ipv4/tcp_available_congestion_control 2>/dev/null; then
    w net/core/default_qdisc fq_codel
    w net/ipv4/tcp_congestion_control bbr
  else
    w net/ipv4/tcp_congestion_control cubic
  fi
  w net/ipv4/tcp_window_scaling 1
  w net/ipv4/tcp_sack 1
  w net/ipv4/tcp_timestamps 1
  w net/ipv4/tcp_slow_start_after_idle 0
  w net/ipv4/tcp_mtu_probing 1
  w net/ipv4/tcp_fastopen 3
  w net/ipv4/tcp_tw_reuse 1
  w net/ipv4/tcp_fin_timeout 15
  w net/ipv4/ip_local_port_range "10000 65535"
  w net/ipv4/tcp_keepalive_time 60
  w net/ipv4/tcp_keepalive_intvl 15
  w net/ipv4/tcp_keepalive_probes 3

  # 3) 队列与 NAPI 预算（匹配天玑 820 8 核能力）
  w net/core/somaxconn 4096
  w net/core/netdev_max_backlog 8192
  w net/core/netdev_budget 600

  # 4) Conntrack 连接跟踪（收紧超时防内存泄漏）
  w net/netfilter/nf_conntrack_max 65536
  w net/netfilter/nf_conntrack_tcp_timeout_established 1800
  w net/netfilter/nf_conntrack_udp_timeout 30
  w net/netfilter/nf_conntrack_udp_timeout_stream 120

  # 5) 启用轻量级 RFS（Receive Flow Steering），提升多设备流到 Mihomo 核心的缓存命中
  w net/core/rps_sock_flow_entries 4096
  for q in /sys/class/net/ap*/queues/rx-*/rps_flow_cnt /sys/class/net/ccmni*/queues/rx-*/rps_flow_cnt; do
    [ -e "$q" ] && echo 1024 > "$q" 2>/dev/null
  done

  # 6) 禁用 Doze 深度休眠，防止熄屏后热点/代理断流
  dumpsys deviceidle disable 2>/dev/null || true

  echo "Applied: cc=$(cat /proc/sys/net/ipv4/tcp_congestion_control) qdisc=$(cat /proc/sys/net/core/default_qdisc) rmem=$(cat /proc/sys/net/ipv4/tcp_rmem) conntrack=$(cat /proc/sys/net/netfilter/nf_conntrack_max) rfs=$(cat /proc/sys/net/core/rps_sock_flow_entries)"
} > "$LOG" 2>&1
