#!/bin/bash
set -e
[ "$EUID" -eq 0 ] || exec sudo bash "$0" "$@"
REPO=cictehro/ap_routr
export LC_ALL=C.UTF-8

if [ "$1" = auto ] && grep -Eq '"update": *false' /etc/ap-routr/keeper.json 2>/dev/null; then
  exit 0
fi
[ "$(uname -m)" = x86_64 ] || { echo "Only x86_64 is built for now"; exit 1; }
. /etc/os-release
case " $ID $ID_LIKE " in
  *" fedora "*) FILE=ap-routr_fedora.rpm ;;
  *suse*) FILE=ap-routr_suse.rpm ;;
  *" debian "*|*" ubuntu "*) FILE=ap-routr_debian.deb ;;
  *" arch "*) FILE=ap-routr_arch.pkg.tar.zst ;;
  *) echo "Unsupported distribution: $ID"; exit 1 ;;
esac

LATEST=$(curl -fsSL "https://api.github.com/repos/$REPO/releases/latest" | grep -m1 -o '"tag_name": *"[^"]*"' | cut -d'"' -f4)
[ -n "$LATEST" ] || { echo "No release found"; exit 1; }
if [ "v$(cat /usr/lib/ap-routr/VERSION 2>/dev/null)" = "$LATEST" ]; then
  echo "Already on $LATEST"
  exit 0
fi

DIR=$(mktemp -d)
trap 'rm -rf "$DIR"' EXIT
chmod 755 "$DIR"
for f in "$FILE" SHA256SUMS; do
  curl -fsSL -o "$DIR/$f" "https://github.com/$REPO/releases/download/$LATEST/$f"
done
(cd "$DIR" && grep " $FILE\$" SHA256SUMS | sha256sum -c -)

case $FILE in
  *fedora.rpm) dnf install -y "$DIR/$FILE" ;;
  *suse.rpm) zypper --non-interactive install --allow-unsigned-rpm "$DIR/$FILE" ;;
  *.deb) apt-get update && apt-get install -y "$DIR/$FILE" ;;
  *) pacman -U --noconfirm "$DIR/$FILE" ;;
esac
