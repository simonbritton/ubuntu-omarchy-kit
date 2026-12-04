#!/usr/bin/env bash
# Optional: lock this WSL distro away from Windows (keeps work creds off the Windows side).
#   sudo ./wsl/isolate.sh <distro-hostname> <windows-username>
# Then from Windows:  wsl --terminate <DistroName>   and reopen.
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "Run with sudo"; exit 1; }
[ $# -eq 2 ] || { sed -n '3p' "$0"; exit 1; }
HOST="$1"; WINUSER="$2"; LINUXUSER="${SUDO_USER:-$(logname)}"
grep -qi microsoft /proc/version || { echo "Not WSL, nothing to do"; exit 0; }
DIR="$(cd "$(dirname "$0")" && pwd)"

[ -f /etc/wsl.conf ] && cp /etc/wsl.conf "/etc/wsl.conf.bak-$(date +%Y%m%d%H%M%S)"
sed -e "s/__HOSTNAME__/$HOST/" -e "s/__USER__/$LINUXUSER/" "$DIR/wsl.conf.isolated" > /etc/wsl.conf

for d in ".vscode/extensions" "vscode-remote-wsl"; do
  line="C:/Users/$WINUSER/$d /mnt/c/Users/$WINUSER/$d drvfs ro,metadata,nofail 0 0"
  grep -qF "$line" /etc/fstab || echo "$line" >> /etc/fstab
  mkdir -p "/mnt/c/Users/$WINUSER/$d"
done
echo "Done. Restart the distro from Windows: wsl --terminate <DistroName>"
