set -euo pipefail

OUT="/var/lib/node_exporter/textfile_collector/ebpf_clone.prom"
WINDOW="${1:-10}"   # окно наблюдения bpftrace в секундах

mkdir -p "$(dirname "$OUT")"

COUNT=$(bpftrace -e "
tracepoint:syscalls:sys_enter_clone { @clone_count = count(); }
interval:s:${WINDOW} { exit(); }
" 2>/dev/null | awk '/@clone_count:/ {print $2}' | tail -1)

if [[ -z "$COUNT" ]]; then
    echo "ebpf_clone_metric: bpftrace returned empty" >&2
    exit 1
fi

TMP="${OUT}.tmp"
cat > "$TMP" <<EOF
ebpf_clone_total ${COUNT}
EOF

chmod 644 "$TMP"
mv "$TMP" "$OUT"