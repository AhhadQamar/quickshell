# IPC contract

Your Hyprland binds call `qs ipc call <target> <function>`. The new shell keeps
the same targets so the binds do not change. Status in the new shell:

| Target | Functions (old shell) | New shell |
|---|---|---|
| `downloads` | toggle open close add addx grab schedule whendone cancelaction usage pause resume | toggle, open, close (the rest in phase 2) |
| `launcher` | toggle open close | pending |
| `powermenu` | toggle open close | pending |
| `clipboard` | toggle open close clear pin incognito | pending |
| `notifications` | toggle open close clear dnd dndfor unread | pending |
| `wallpaper` | toggle open close rescan | pending |
| `nightlight` | toggle open close power reapply | pending |
| `screentime` | toggle open close show | pending |
| `capture` | toggle | pending (standalone) |
| `pkgsearch` | toggle open close search | pending |
| `sysupd` | toggle open close check preview apply test boot cancel | pending |
| `music` | toggle open close media playpause next prev stop rescan download resume like shuffleall sleep lyrics | pending |
| `focus` | toggle | pending |
| `screenshot` | toggle open show showTo close | pending (standalone) |

Extra in the new shell: `shell open <name>`, `shell close`, `shell status`.
Locking goes through `loginctl lock-session`, not through the shell.
