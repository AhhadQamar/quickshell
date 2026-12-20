#!/bin/sh
# What mpv left behind when it did not answer: services/Music prints this to the shell's log.
#
#   mpv-report.sh <state folder> <socket>
dir=$1
sock=$2
exec 2>&1

echo "--- $dir/mpv-launch.log (last lines)"
tail -n 10 "$dir/mpv-launch.log"
echo "--- $dir/mpv.log (last lines)"
tail -n 10 "$dir/mpv.log"
echo "--- $dir/mpv.log.prev (last lines, the start before)"
tail -n 10 "$dir/mpv.log.prev"
echo "--- mpv processes (pid, seconds running, command)"
for pid in $(pgrep mpv); do
    ps -o pid=,etimes=,args= -p "$pid" | cut -c1-160
done
echo "--- socket"
ls -l "$sock"
echo "--- on the shell's PATH"
command -v mpv || echo "mpv: not found"
command -v yt-dlp || echo "yt-dlp: not found"
