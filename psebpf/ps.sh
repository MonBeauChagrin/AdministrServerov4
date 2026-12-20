DURATION=${1:-5}         
INTERVAL=0.05
END=$(( $(date +%s%N) + DURATION * 1000000000 ))
TOTAL=0

while [[ $(date +%s%N) -lt $END ]]; do
    count=$(ps -eo ppid,comm --no-headers 2>/dev/null | \
            awk '$1 != 2 || $2 !~ /^\[.*\]$/ {c++} END{print c+0}')
    TOTAL=$((TOTAL + count))
    sleep "$INTERVAL"
done

echo "ps за ${DURATION}s суммарно зафиксировал процессов: $TOTAL"