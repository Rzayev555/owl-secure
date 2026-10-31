#!/bin/sh
# owl-secure installer: tools to /usr/local/bin, page template to /usr/local/share/owl-secure,
# example config to /etc/owl-secure.conf (only if it does not exist). Needs python3 (stdlib only).
set -e
cd "$(dirname "$0")"
[ "$(id -u)" = 0 ] || { echo "run as root"; exit 1; }
command -v python3 >/dev/null || { echo "python3 is required"; exit 1; }
install -m 755 bin/owl-secure /usr/local/bin/owl-secure
install -m 755 bin/owl-patch /usr/local/bin/owl-patch
install -d /usr/local/share/owl-secure
install -m 644 share/owl-block.html /usr/local/share/owl-secure/owl-block.html
if [ ! -e /etc/owl-secure.conf ]; then
    install -m 640 owl-secure.conf.example /etc/owl-secure.conf
    echo "created /etc/owl-secure.conf -- edit hosts / frontend / numeric_params"
else
    echo "/etc/owl-secure.conf exists, not touched"
fi
echo "installed: owl-secure $(owl-secure -V), owl-patch"
echo "next: owl-secure scan   |   owl-secure learn /some/path   |   owl-patch check"
