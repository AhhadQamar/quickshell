#!/bin/sh
# How long your mpv takes from being started to having its control socket, with the options the
# music player gives it (services/Music mpvCommand), with and without --scripts-clr:
#   sh tools/mpv-startup-time.sh [runs]
#
# The first start after boot can be much slower than the rest, because mpv and what it loads
# are not in memory yet. To measure that, empty the file cache before a run (needs root):
#   sudo sh -c 'echo 3 > /proc/sys/vm/drop_caches'
runs=${1:-3}
tmp=$(mktemp -d)
trap 'pkill -f "^mpv .*$tmp" 2>/dev/null; rm -rf "$tmp"' EXIT

ms() { echo $(($(date +%s%N) / 1000000)); }

try() { # try "label" extra-options...
    label=$1
    shift
    sock=$tmp/$$.sock
    rm -f "$sock"
    t=$(ms)
    mpv --no-config "$@" --idle=yes --no-video --force-window=no --no-terminal --audio-display=no \
        --load-scripts=no --input-ipc-server="$sock" >/dev/null 2>&1 &
    pid=$!
    while [ ! -e "$sock" ] && [ $(($(ms) - t)) -lt 60000 ]; do
        sleep 0.05
    done
    if [ -e "$sock" ]; then
        echo "  $label: socket after $(($(ms) - t)) ms"
    else
        echo "  $label: no socket after 60 s"
    fi
    kill "$pid" 2>/dev/null
    wait "$pid" 2>/dev/null
}

command -v mpv >/dev/null 2>&1 || {
    echo "mpv is not on PATH"
    exit 1
}
echo "mpv: $(command -v mpv)"
i=1
while [ "$i" -le "$runs" ]; do
    echo "run $i"
    try "as before          "
    try "with --scripts-clr  " --scripts-clr
    i=$((i + 1))
done
