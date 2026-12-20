set -euo pipefail

if [[ $# -ne 2 ]]; then
    echo "Usage: $0 <directory> <network>" >&2
    exit 1
fi

DIR="$1"
NETWORK="$2"

if [[ "$DIR" != /* ]]; then
    echo "Error: directory must be an absolute path" >&2
    exit 1
fi
if [[ ! -d "$DIR" ]]; then
    echo "Error: '$DIR' is not a directory" >&2
    exit 1
fi

# basename нужен, чтобы имя архива не содержало полный путь
DIR_NAME=$(basename "$DIR")
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
ARCHIVE_NAME="${DIR_NAME}_${TIMESTAMP}.tar.gz"
ARCHIVE_PATH="/tmp/${ARCHIVE_NAME}"

(
    cd "$DIR"
    tar -czf "$ARCHIVE_PATH" ./*
)

if [[ "$NETWORK" =~ ^([0-9]+\.[0-9]+\.[0-9]+\.[0-9]+)/([0-9]+)$ ]]; then
    IP="${BASH_REMATCH[1]}"
    MASK_BITS="${BASH_REMATCH[2]}"
elif [[ "$NETWORK" =~ ^([0-9]+\.[0-9]+\.[0-9]+\.[0-9]+)/([0-9]+\.[0-9]+\.[0-9]+\.[0-9]+)$ ]]; then
    IP="${BASH_REMATCH[1]}"
    MASK_DOTTED="${BASH_REMATCH[2]}"
    MASK_BITS=$(ipcalc -p "$IP" "$MASK_DOTTED" 2>/dev/null | cut -d= -f2) || {
        echo "Error: cannot convert netmask '$MASK_DOTTED' to bits" >&2
        exit 1
    }
else
    echo "Error: network must be IP/bits or IP/netmask" >&2
    exit 1
fi

NETWORK_ADDR=$(ipcalc -n "$IP/$MASK_BITS" | cut -d= -f2)
BROADCAST_ADDR=$(ipcalc -b "$IP/$MASK_BITS" | cut -d= -f2)

ip_to_int() {
    local IFS=.
    read -r a b c d <<< "$1"
    echo $(( (a<<24) | (b<<16) | (c<<8) | d ))
}

int_to_ip() {
    local n=$1
    echo "$(( (n>>24)&255 )).$(( (n>>16)&255 )).$(( (n>>8)&255 )).$(( n&255 ))"
}

START=$(ip_to_int "$NETWORK_ADDR")
END=$(ip_to_int "$BROADCAST_ADDR")

FTP_USER="${FTP_USER:-anonymous}" 
FTP_PASS="${FTP_PASS:-anonymous}"

echo "Scanning FTP servers in $NETWORK ..."

for (( ip_int = START + 1; ip_int < END; ip_int++ )); do
    ip=$(int_to_ip "$ip_int")

    if curl -s --connect-timeout 2 -u "${FTP_USER}:${FTP_PASS}" "ftp://${ip}/" >/dev/null 2>&1; then
        echo "FTP server found: $ip"

        if curl -s -T "$ARCHIVE_PATH" -u "${FTP_USER}:${FTP_PASS}" "ftp://${ip}/" >/dev/null; then
            echo "Backup uploaded to ftp://${ip}/${ARCHIVE_NAME}"
            rm -f "$ARCHIVE_PATH"
            exit 0
        else
            echo "Upload failed on $ip, continuing..." >&2
        fi
    fi
done

echo "No available FTP server found in $NETWORK" >&2
rm -f "$ARCHIVE_PATH"
exit 1