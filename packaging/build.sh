#!/bin/bash
set -e
cd "$(dirname "$0")/.."
TARGET=$1
case $TARGET in
  fedora) PACKAGER=rpm; NAME=ap-routr_fedora.rpm ;;
  suse) PACKAGER=rpm; NAME=ap-routr_suse.rpm ;;
  debian) PACKAGER=deb; NAME=ap-routr_debian.deb ;;
  arch) PACKAGER=archlinux; NAME=ap-routr_arch.pkg.tar.zst ;;
  *) echo "Usage: build.sh fedora|suse|debian|arch"; exit 1 ;;
esac
mkdir -p build dist
[ -x build/hostapd ] || packaging/hostapd.sh build/hostapd
VERSION=$(cat VERSION) nfpm package -f "packaging/$TARGET.yaml" -p "$PACKAGER" -t "dist/$NAME"
