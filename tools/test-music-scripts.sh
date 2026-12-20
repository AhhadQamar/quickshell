#!/bin/sh
# Tests for the two scripts that start and feed the music player's mpv, with a fake yt-dlp and a
# fake mpv, so nothing is downloaded and no sound is played:
#   sh tools/test-music-scripts.sh
# Needs bash (for the fake mpv), pgrep and pkill.
here=$(cd "$(dirname "$0")/.." && pwd)
music=$here/shell/music
tmp=$(mktemp -d)
fails=0
trap 'pkill -f "^mpv .*$tmp" 2>/dev/null; rm -rf "$tmp"' EXIT

ok() { echo "  ok    $1"; }
bad() {
    echo "  FAIL  $1"
    fails=$((fails + 1))
}
check() { # check "what" command...
    what=$1
    shift
    if "$@"; then ok "$what"; else bad "$what"; fi
}
ms() { echo $(($(date +%s%N) / 1000000)); }

mkdir -p "$tmp/bin"
# A yt-dlp that takes a second, counts its calls, and can be told to fail
cat >"$tmp/bin/yt-dlp" <<EOS
#!/bin/sh
[ "\$1" = "--version" ] && { echo 2026.01.01; exit 0; }
n=\$(cat "$tmp/count" 2>/dev/null || echo 0)
echo \$((n + 1)) >"$tmp/count"
[ -n "\$FAIL" ] && { echo "ERROR: boom" >&2; exit 1; }
sleep 1
printf '{"call":%s}\n' \$((n + 1))
EOS
# A fake mpv (#!/usr/bin/env: NixOS has no /bin/bash): it shows up in the process list as "mpv <its options>", like the real one, and
# waits on a pipe nobody writes to. (Not `exec -a ... sleep`: where coreutils is one multi-call
# binary, as on NixOS, the program is picked by that name, and "mpv ..." is no program.)
mkfifo "$tmp/hold"
cat >"$tmp/bin/mpv" <<'EOS'
#!/usr/bin/env bash
for a; do case $a in --input-ipc-server=*) : >"${a#*=}" ;; esac; done
echo "$*" >"$FAKE_MPV_ARGS"
exec -a "mpv $*" bash -c 'read -r _ <"$1"' _ "$FAKE_HOLD"
EOS
chmod +x "$tmp/bin/yt-dlp" "$tmp/bin/mpv"
PATH=$tmp/bin:$PATH
export XDG_CACHE_HOME=$tmp/cache FAKE_MPV_ARGS=$tmp/mpv.args FAKE_HOLD=$tmp/hold
calls() { cat "$tmp/count" 2>/dev/null || echo 0; }
ask="--no-warnings -J --flat-playlist -f ba/m4a --no-playlist --"
page=https://music.youtube.com/watch?v=

echo "ytdl-cache.sh"
t=$(ms)
sh "$music/ytdl-cache.sh" $ask ${page}A >"$tmp/a1"
cold=$(($(ms) - t))
check "first ask goes to yt-dlp (took ${cold} ms)" test "$(calls)" = 1 -a "$cold" -ge 900
t=$(ms)
sh "$music/ytdl-cache.sh" $ask ${page}A >"$tmp/a2"
hit=$(($(ms) - t))
check "second ask is answered from the cache (took ${hit} ms)" test "$(calls)" = 1 -a "$hit" -lt 300
check "and the answer is the same" cmp -s "$tmp/a1" "$tmp/a2"
out=$(sh "$music/ytdl-cache.sh" --warm ${page}B)
check "--warm asks yt-dlp and prints nothing" test "$(calls)" = 2 -a -z "$out"
t=$(ms)
sh "$music/ytdl-cache.sh" $ask ${page}B >/dev/null
check "a warmed song is then answered at once" test "$(calls)" = 2 -a "$(($(ms) - t))" -lt 300
check "--version goes straight to yt-dlp" test "$(sh "$music/ytdl-cache.sh" --version)" = 2026.01.01
FAIL=1 sh "$music/ytdl-cache.sh" $ask ${page}C >/dev/null 2>&1
rc=$?
check "a failure keeps yt-dlp's exit code" test "$rc" = 1
FAIL= sh "$music/ytdl-cache.sh" $ask ${page}C >/dev/null
check "and is not cached" test "$(calls)" = 4
cache=$tmp/cache/quickshell/ytdl
: >"$cache/old.json"
: >"$cache/.new.leftover"
touch -d '3 hours ago' "$cache/old.json" "$cache/.new.leftover"
: >"$cache/recent.json"
touch -d '1 hour ago' "$cache/recent.json"
sh "$music/ytdl-cache.sh" --sweep
check "--sweep deletes answers older than two hours, and leftovers" test ! -e "$cache/old.json" -a ! -e "$cache/.new.leftover"
check "and keeps the newer ones" test -e "$cache/recent.json" -a "$(calls)" = 4
sh "$music/ytdl-cache.sh" --sweep
check "--sweep keeps the answers still in use" test "$(ls "$cache"/*.json | wc -l)" -ge 3
XDG_CACHE_HOME=$tmp/none sh "$music/ytdl-cache.sh" --warm ${page}D
check "--warm before mpv has ever asked does nothing" test $? = 0 -a "$(calls)" = 4

echo "mpv-start.sh"
sock=$tmp/qs.sock
logs=$tmp/state
bash -c "exec -a 'mpv --no-config --input-ipc-server=$sock' bash -c 'read -r _ <\"\$1\"' _ '$tmp/hold'" &
stuck=$!
: >"$sock"
sleep 0.3
check "(the stuck mpv is there before the script runs)" kill -0 "$stuck"
start="sh $music/mpv-start.sh $music/ytdl-cache.sh $tmp/state/ytdl-cache.sh $sock $logs mpv --idle=yes --input-ipc-server=$sock"
$start >/dev/null 2>&1
check "leaves an mpv that started a moment ago alone (it may still be starting)" kill -0 "$stuck"
check "and says so in the log" grep -q "leaving it to finish starting" "$logs/mpv-launch.log"
echo "log of an earlier start" >"$logs/mpv.log"
(MPV_START_GRACE=0 setsid $start >/dev/null 2>&1 &)
sleep 1.5
check "ends an older mpv that holds the socket" sh -c "! kill -0 $stuck 2>/dev/null"
check "keeps the log of the start before" grep -q "earlier start" "$logs/mpv.log.prev"
check "starts the new mpv (and is not killed by its own pkill)" test -n "$(pgrep -f "^mpv .*--input-ipc-server=$sock")"
[ -n "$(pgrep -f "^mpv .*--input-ipc-server=$sock")" ] || { echo "        launch log:"; sed 's/^/        /' "$logs/mpv-launch.log"; }
check "gives it the cache script and the log files" sh -c "grep -q 'ytdl_hook-ytdl_path=$tmp/state/ytdl-cache.sh' $tmp/mpv.args && grep -q -- '--log-file=$logs/mpv.log' $tmp/mpv.args"
check "the cache script was copied and can run" test -x "$tmp/state/ytdl-cache.sh"
report=$(sh "$music/mpv-report.sh" "$logs" "$sock")
has() { printf '%s\n' "$report" | grep -q -- "$1"; }
check "mpv-report.sh shows the launch log, the processes and the socket" sh -c 'has() { printf "%s\n" "$1" | grep -q -- "$2"; }; has "$1" mpv-launch.log && has "$1" "mpv processes" && has "$1" "$2"' _ "$report" "$sock"
check "mpv-report.sh has the log's own lines in it" has "starting: "
PATH=/usr/bin:/bin sh "$music/mpv-start.sh" "$music/ytdl-cache.sh" "$tmp/state/ytdl-cache.sh" "$tmp/other.sock" "$logs" no-such-mpv 2>/dev/null
check "a missing mpv is written to mpv-launch.log" grep -q "no-such-mpv: not found" "$logs/mpv-launch.log"

[ "$fails" -eq 0 ] && echo "all passed" || echo "$fails failed"
exit "$fails"
