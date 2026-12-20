#!/bin/sh
# yt-dlp with a memory, for the music player.
#
# mpv asks yt-dlp for a stream's address only when a song starts, which is seconds of silence
# for every online song (mpv's own --prefetch-playlist does not work for addresses that yt-dlp
# resolves). services/Music starts mpv with `ytdl_hook-ytdl_path` pointing here, and while one
# song plays services/MusicQueue asks this script to resolve the next few (--warm). The answers
# are kept for a while, so when mpv asks for them it gets them at once.
#
#   ytdl-cache.sh <what mpv passes to yt-dlp> -- <url>   answer from the cache, or ask yt-dlp
#   ytdl-cache.sh --warm <url>                           ask yt-dlp now and keep the answer
#   ytdl-cache.sh --sweep                                delete the answers that are too old
#
# Anything that is not a web page (mpv's --version check) goes straight to yt-dlp, and so does
# everything if a tool here is missing: the worst case is the old, slow behaviour.
dir=${XDG_CACHE_HOME:-$HOME/.cache}/quickshell/ytdl
ttl=7200

# An answer older than ttl is never used again (its addresses stop working), so it goes
sweep() {
    find "$dir" \( -name '*.json' -o -name '.new.*' \) -mmin +$((ttl / 60)) -delete 2>/dev/null
}

if [ "$1" = "--sweep" ]; then
    sweep
    exit 0
fi

for tool in sha1sum stat date mktemp; do
    command -v "$tool" >/dev/null 2>&1 || exec yt-dlp "$@"
done

warm=
if [ "$1" = "--warm" ]; then
    # Ask the way mpv asks: the arguments it used last time, with this page at the end
    [ -s "$dir/template" ] || exit 0
    url=$2
    set --
    while IFS= read -r a; do
        set -- "$@" "$a"
    done <"$dir/template"
    set -- "$@" "$url"
    warm=1
fi

for last; do :; done
case $last in
    http://* | https://*) ;;
    *) exec yt-dlp "$@" ;;
esac

mkdir -p "$dir" || exec yt-dlp "$@"

# Remember how mpv asks (everything but the page), for --warm
if [ -z "$warm" ]; then
    n=$#
    i=0
    : >"$dir/template.tmp"
    for a; do
        i=$((i + 1))
        [ "$i" -lt "$n" ] && printf '%s\n' "$a" >>"$dir/template.tmp"
    done
    mv -f "$dir/template.tmp" "$dir/template"
fi

key=$(printf '%s\n' "$@" | sha1sum | cut -d' ' -f1)
file=$dir/$key.json

if [ -s "$file" ]; then
    age=$(($(date +%s) - $(stat -c %Y "$file")))
    if [ "$age" -lt "$ttl" ]; then
        [ -n "$warm" ] || cat "$file"
        exit 0
    fi
fi

tmp=$(mktemp "$dir/.new.XXXXXX") || exec yt-dlp "$@"
yt-dlp "$@" >"$tmp"
rc=$?
if [ "$rc" -eq 0 ] && [ -s "$tmp" ]; then
    mv -f "$tmp" "$file"
    [ -n "$warm" ] || cat "$file"
    sweep
    exit 0
fi
[ -n "$warm" ] || cat "$tmp"
rm -f "$tmp"
exit "$rc"
