#!/usr/bin/env bash
# Marks the WezTerm tab orange while a Claude/Codex agent waits for input
# (~/.config/wezterm/events/tab-title.lua reads the `agent_state` user var).
# Works for agents on Linux hosts reached via a WezTerm SSH or mux domain, with
# or without tmux (needs allow-passthrough all, see tmux/tmux.conf). Not on
# Windows: hooks there have no terminal, and ConPTY drops the sequence.
#
# Usage: agent-state.sh waiting|clear (wired up in claude/settings.json).
# Codex, ~/.codex/hooks.json: PermissionRequest and Stop -> waiting;
# UserPromptSubmit, PostToolUse and SessionEnd -> clear (approve with /hooks).
# The tmux window also gets @agent_state, for use in window-status-format.

case $OSTYPE in msys* | cygwin*) exit 0 ;; esac

state=$1
[ "$state" = waiting ] || state=

# Find the agent's terminal: hooks may run without a controlling tty, so walk up
# the process tree to the first ancestor that has one.
tty=
if { : >/dev/tty; } 2>/dev/null; then
   tty=/dev/tty
else
   pid=$PPID
   while [ -n "$pid" ] && [ "$pid" -gt 1 ]; do
      t=$(ps -o tty= -p "$pid" 2>/dev/null | tr -d ' ')
      if [ -n "$t" ] && [ "$t" != '?' ]; then
         tty=/dev/$t
         break
      fi
      pid=$(ps -o ppid= -p "$pid" 2>/dev/null | tr -d ' ')
   done
fi
[ -n "$tty" ] || exit 0

seq=$(printf '\033]1337;SetUserVar=agent_state=%s\007' "$(printf %s "$state" | base64 | tr -d '\n')")

if [ -n "$TMUX" ]; then
   tmux set-option -w -t "$TMUX_PANE" @agent_state "$state" 2>/dev/null
   # tmux passthrough: wrap in DCS and double the inner ESC
   seq=$(printf '\033Ptmux;\033%s\033\\' "$seq")
fi

printf %s "$seq" >"$tty" 2>/dev/null
exit 0
