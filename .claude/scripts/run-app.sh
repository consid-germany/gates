#!/usr/bin/env bash
# Starts the real app for acceptance (delegate skill, "Check in the real app") in the background, with the profile's
# command (stack_run_app). Output goes to .agent/run-app/slot-<N>.log; prints the PID.
#   run-app.sh [--slot N] [-- arguments]     default slot 1
#   run-app.sh --stop <pid>                  stops the app and its child processes
source "$(dirname "$0")/lib.sh"

if [ "${1:-}" = "--stop" ]; then
  pid="${2:?--stop needs a PID}"
  pkill -TERM -P "$pid" 2>/dev/null; kill -TERM "$pid" 2>/dev/null
  sleep 1; kill -0 "$pid" 2>/dev/null && kill -KILL "$pid"
  echo "stopped: $pid"; exit 0
fi

slot=1
[ "${1:-}" = "--slot" ] && { slot="$2"; shift 2; }
[ "${1:-}" = "--" ] && shift
need stack_run_app
if [ -d "$OUT/build.lock" ] && kill -0 "$(cat "$OUT/build.lock/pid" 2>/dev/null || echo 0)" 2>/dev/null; then
  echo "A build is running in this tree; start the app only after it." >&2; exit 2
fi
slot_env "$slot"
mkdir -p "$OUT/run-app"
log="$OUT/run-app/slot-$slot.log"
cd "$ROOT" || exit 2
RUN_ARGS="$*" nohup bash -c "source '$ROOT/.claude/scripts/lib.sh'; slot_env $slot; stack_run_app" >"$log" 2>&1 &
pid=$!
sleep 2
if kill -0 "$pid" 2>/dev/null; then
  echo "running: PID $pid, slot $slot (AGENT_PORT_BASE=$AGENT_PORT_BASE), log: ${log#"$ROOT"/}"
else
  echo "exited after starting; log: ${log#"$ROOT"/}" >&2; tail -n 20 "$log" >&2; exit 1
fi
