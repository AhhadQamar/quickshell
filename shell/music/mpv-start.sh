#!/bin/sh
# Starts the music player's mpv (services/Music runs this, detached, when nothing answers on its socket).
#
#   mpv-start.sh <ytdl-cache.sh to copy> <where to copy it> <socket> <log folder> mpv <options...>
#
# - If an mpv holds the socket and does not answer, it is either still starting (the first start
#   after boot can be slow) or stuck. One that started less than $MPV_START_GRACE seconds ago
#   (60) is left alone and nothing new is started: the shell keeps trying the socket. An older
#   one is ended and waited for, because its exit removes the socket file, and that must not
#   take the new one's.
# - ytdl-cache.sh is copied out of the shell's folder (which changes with every rebuild) so that
#   this mpv, which keeps running after the shell reloads, always finds it.
# - Whatever goes wrong is written to <log folder>/mpv-launch.log (mpv not found, say), and
#   mpv's own warnings to mpv.log.
src=$1
dst=$2
sock=$3
logs=$4
shift 4

mkdir -p "$logs" "${dst%/*}"
exec 2>>"$logs/mpv-launch.log"

# "^mpv ": the line of an mpv, not of this script (its line starts with "sh" and also holds the socket)
mine="^mpv .*--input-ipc-server=$sock"
grace=${MPV_START_GRACE:-60}
pids=$(pgrep -f -- "$mine" 2>/dev/null)
if [ -n "$pids" ]; then
    for pid in $pids; do
        age=$(ps -o etimes= -p "$pid" 2>/dev/null | tr -d ' ')
        if [ -n "$age" ] && [ "$age" -lt "$grace" ]; then
            echo "$(date '+%F %T') an mpv (pid $pid) was started $age s ago and does not answer yet: leaving it to finish starting" >&2
            exit 0
        fi
    done
    echo "$(date '+%F %T') an mpv holds $sock but does not answer: ending it" >&2
    pkill -f -- "$mine"
    i=0
    while pgrep -f -- "$mine" >/dev/null 2>&1 && [ "$i" -lt 30 ]; do
        sleep 0.1
        i=$((i + 1))
    done
    pkill -9 -f -- "$mine" 2>/dev/null
fi
rm -f "$sock"

# Keep the log of the start before this one: a start that went wrong is looked at after the next
[ -f "$logs/mpv.log" ] && mv -f "$logs/mpv.log" "$logs/mpv.log.prev"

if cp -f "$src" "$dst.tmp" && chmod +x "$dst.tmp" && mv -f "$dst.tmp" "$dst"; then
    set -- "$@" "--script-opts=ytdl_hook-ytdl_path=$dst" "--log-file=$logs/mpv.log" "--msg-level=all=warn"
else
    echo "$(date '+%F %T') could not copy $src to $dst: online songs start slowly" >&2
fi

echo "$(date '+%F %T') starting: $*" >&2
exec "$@"
