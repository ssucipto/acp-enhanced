#!/usr/bin/env bash
# acp.sessions.sh - Global session tracking for concurrent multi-project agent work
# Part of Agent Context Protocol (ACP)
# Usage: ./acp.sessions.sh <subcommand> [options]
#
# Subcommands:
#   register    Register a new session
#   deregister  Remove a session
#   list        List active sessions
#   clean       Remove stale sessions
#   heartbeat   Update session activity
#   count       Output count of active sessions

set -euo pipefail
trap 'echo "ERROR: $(basename "$0") failed at line $LINENO -- check output above for details." >&2; exit 1' ERR

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Source common utilities
source "${SCRIPT_DIR}/acp.common.sh"

# For yaml_text and yaml_plain
source_yaml_parser

# Sessions file location
SESSIONS_FILE="${HOME}/.acp/sessions.yaml"

# Stale thresholds (in seconds)
IDLE_THRESHOLD=1800    # 30 minutes
REMOVE_THRESHOLD=7200  # 2 hours

# ============================================================================
# HELPERS
# ============================================================================

# Generate a unique session ID
generate_session_id() {
    echo "sess_$(od -An -N3 -tx1 /dev/urandom | tr -d ' \n')"
}

# The process to tie a session to when no --pid is given. Agents run each command in
# a shell that ends right away ("zsh -c ..."), so step over those to what started them.
owner_pid() {
    local pid="$PPID" args parent
    while args=$(ps -o args= -p "$pid" 2>/dev/null); do
        case "${args%% *}" in
            sh|bash|zsh|dash|*/sh|*/bash|*/zsh|*/dash) ;;
            *) break ;;
        esac
        case "$args" in *" -c "*|*" -lc "*) ;; *) break ;; esac
        parent=$(ps -o ppid= -p "$pid" 2>/dev/null | tr -d ' ') || break
        if [ -z "$parent" ] || [ "$parent" -le 1 ]; then break; fi
        pid="$parent"
    done
    echo "$pid"
}

# Every subcommand rewrites the file, so only one may run at a time.
LOCK_FILE="${SESSIONS_FILE}.lock"
LOCK_HELD=false
# Bash 3.2 hands status 0 to an EXIT trap after an unbound-variable abort.
ACP_DONE=false
trap '_rc=$?; [ "$LOCK_HELD" = false ] || rm -f "$LOCK_FILE" 2>/dev/null || true; [ "$ACP_DONE" = true ] || [ "$_rc" -ne 0 ] || { echo "ERROR: acp.sessions.sh stopped before finishing" >&2; _rc=1; }; exit "$_rc"' EXIT

take_lock() {
    local give_up=$((SECONDS + 100))   # one command can take several seconds on Windows
    mkdir -p "$(dirname "$SESSIONS_FILE")"
    # Not mkdir: with the uutils version (Ubuntu 26.04) two callers can both succeed.
    # With noclobber, bash itself creates the file and fails if it already exists.
    until (set -C; echo "$$" > "$LOCK_FILE") 2>/dev/null; do
        # A lock this old was left by a command that was killed
        if [ -n "$(find "$LOCK_FILE" -prune -mmin +2 2>/dev/null)" ]; then
            rm -f "$LOCK_FILE" 2>/dev/null || true
        fi
        if [ "$SECONDS" -ge "$give_up" ]; then
            echo "Error: Another session command is still running. Try again, or remove ${LOCK_FILE}" >&2
            return 1
        fi
        sleep 0.2
    done
    LOCK_HELD=true
}

# ============================================================================
# SESSIONS FILE
# ============================================================================

# The file is a flat list, so bash reads and writes it directly. The general YAML
# parser starts several programs per value: over 20 seconds a command on Windows.
FIELDS=(id project description started last_activity status current_milestone current_task pid terminal remote_url)
WIDTH=${#FIELDS[@]}
F_ID=0 F_PROJECT=1 F_DESCRIPTION=2 F_STARTED=3 F_ACTIVITY=4 F_STATUS=5 F_TASK=7 F_PID=8 F_TERMINAL=9 F_URL=10
VALUES=()   # session i, field f: VALUES[i * WIDTH + f], as written in the file
COUNT=0

# Usage: field 2 "$F_PID"     sets VALUE
field() { VALUE="${VALUES[$(($1 * WIDTH + $2))]:-}"; }
set_field() { VALUES[$(($1 * WIDTH + $2))]="$3"; }

load_sessions() {
    local line key value f
    VALUES=(); COUNT=0
    [ -f "$SESSIONS_FILE" ] || return 0
    while IFS= read -r line || [ -n "$line" ]; do
        line="${line%$'\r'}"
        case "$line" in " "*:*) ;; *) continue ;; esac   # top-level keys are not session data
        line="${line#"${line%%[! ]*}"}"
        case "$line" in
            \#*) continue ;;
            "- "*)
                COUNT=$((COUNT + 1))
                line="${line#-}"; line="${line#"${line%%[! ]*}"}"
                ;;
        esac
        [ "$COUNT" -gt 0 ] || continue
        key="${line%%:*}"
        value="${line#*:}"; value="${value#"${value%%[! ]*}"}"
        [ "$value" != "null" ] || value=""
        for ((f = 0; f < WIDTH; f++)); do
            if [ "${FIELDS[$f]}" = "$key" ]; then set_field $((COUNT - 1)) "$f" "$value"; fi
        done
    done < "$SESSIONS_FILE"
}

# Write all sessions except those whose numbers are given, e.g. " 0 3 "
save_sessions() {
    local without="${1:-}" i f prefix kept=0 tmp_file="${SESSIONS_FILE}.tmp"
    {
        echo "# ~/.acp/sessions.yaml"
        echo "# Managed by acp.sessions.sh — do not edit manually"
        echo ""
        for ((i = 0; i < COUNT; i++)); do
            case "$without" in *" $i "*) continue ;; esac
            if [ "$kept" -eq 0 ]; then echo "sessions:"; fi
            kept=$((kept + 1))
            prefix="  - "
            for ((f = 0; f < WIDTH; f++)); do
                field "$i" "$f"
                printf '%s%s: %s\n' "$prefix" "${FIELDS[$f]}" "$VALUE"
                prefix="    "
            done
        done
        if [ "$kept" -eq 0 ]; then echo "sessions: []"; fi
        echo ""
        echo "last_updated: $(get_timestamp)"
    } > "$tmp_file"
    mv "$tmp_file" "$SESSIONS_FILE"
}

# Usage: find_session "$F_ID" "sess_1a2b3c"     sets FOUND, empty if there is none
find_session() {
    local i
    FOUND=""
    for ((i = 0; i < COUNT; i++)); do
        field "$i" "$1"
        if [ "$VALUE" = "$2" ]; then FOUND="$i"; return 0; fi
    done
}

# Find the session given with --id, or the one of the calling process. Sets FOUND and TARGET_ID.
find_target() {
    TARGET_ID="$1"
    if [ -n "$TARGET_ID" ]; then
        find_session "$F_ID" "$TARGET_ID"
        if [ -z "$FOUND" ]; then echo "Session ${TARGET_ID} not found."; return 1; fi
    else
        local current_pid
        current_pid=$(owner_pid)
        find_session "$F_PID" "$PPID"
        [ -n "$FOUND" ] || find_session "$F_PID" "$current_pid"
        if [ -z "$FOUND" ]; then echo "No session found for current process (PID: ${current_pid})."; return 1; fi
        field "$FOUND" "$F_ID"; TARGET_ID="$VALUE"
    fi
}

# Get current timestamp in epoch seconds
get_epoch() {
    date +%s
}

# Convert ISO timestamp to epoch seconds
iso_to_epoch() {
    date -d "$1" +%s 2>/dev/null || date -j -u -f "%Y-%m-%dT%H:%M:%SZ" "$1" +%s 2>/dev/null || echo "0"
}

# Format seconds as relative time (e.g., "2m ago", "1h ago")
format_relative_time() {
    local seconds="$1"
    if [ "$seconds" -lt 60 ]; then
        echo "now"
    elif [ "$seconds" -lt 3600 ]; then
        echo "$((seconds / 60))m ago"
    elif [ "$seconds" -lt 86400 ]; then
        echo "$((seconds / 3600))h ago"
    else
        echo "$((seconds / 86400))d ago"
    fi
}

# ============================================================================
# SUBCOMMANDS
# ============================================================================

# Remove stale sessions (dead PID or timed out), mark quiet ones idle.
# Loads the file and leaves the remaining sessions loaded.
do_clean() {
    local verbose="${1:-false}" now_epoch i pid activity elapsed reason remove=" " idle=false cleaned=0
    load_sessions
    if [ "$COUNT" -eq 0 ]; then
        if [ "$verbose" = "true" ]; then echo "No sessions to clean."; fi
        return 0
    fi

    now_epoch=$(get_epoch)
    for ((i = 0; i < COUNT; i++)); do
        reason=""
        field "$i" "$F_PID"; pid="$VALUE"
        field "$i" "$F_ACTIVITY"; activity="$VALUE"
        if [ -n "$pid" ] && [ "$pid" != "0" ] && ! kill -0 "$pid" 2>/dev/null; then
            reason="PID ${pid} not running"
        elif [ -n "$activity" ]; then
            elapsed=$((now_epoch - $(iso_to_epoch "$activity")))
            if [ "$elapsed" -gt "$REMOVE_THRESHOLD" ]; then
                reason="inactive for $(format_relative_time "$elapsed")"
            elif [ "$elapsed" -gt "$IDLE_THRESHOLD" ]; then
                set_field "$i" "$F_STATUS" "idle"
                idle=true
            fi
        fi
        if [ -n "$reason" ]; then
            remove="${remove}${i} "
            cleaned=$((cleaned + 1))
            if [ "$verbose" = "true" ]; then
                field "$i" "$F_ID"; printf '  %s' "$VALUE"
                field "$i" "$F_PROJECT"; echo "  ${VALUE} (${reason})"
            fi
        fi
    done

    if [ "$cleaned" -gt 0 ] || [ "$idle" = true ]; then
        save_sessions "$remove"
        load_sessions
    fi

    if [ "$verbose" = "true" ]; then
        if [ "$cleaned" -gt 0 ]; then
            echo ""
            echo "Active sessions remaining: ${COUNT}"
        else
            echo "No stale sessions found."
        fi
    fi
}

do_register() {
    local project="" description="" remote_url="" explicit_pid=""

    while [ $# -gt 0 ]; do
        case "$1" in
            --project) project="${2?--project needs a value}"; shift 2 ;;
            --description) description="${2?--description needs a value}"; shift 2 ;;
            --remote-url) remote_url="${2?--remote-url needs a value}"; shift 2 ;;
            --pid) explicit_pid="${2?--pid needs a value}"; shift 2 ;;
            *) shift ;;
        esac
    done

    if [ -z "$project" ]; then
        echo "Error: --project is required" >&2
        echo "Usage: $0 register --project <name> [--description <desc>] [--remote-url <url>] [--pid <pid>]" >&2
        return 1
    fi

    do_clean

    local session_id now terminal i="$COUNT"
    session_id=$(generate_session_id)
    now=$(get_timestamp)
    terminal=$(tty 2>/dev/null) || terminal="unknown"
    COUNT=$((COUNT + 1))
    set_field "$i" "$F_ID" "$session_id"
    set_field "$i" "$F_PROJECT" "${project//$'\n'/ }"
    set_field "$i" "$F_DESCRIPTION" "$(yaml_text "${description:-Working on ${project}}")"
    set_field "$i" "$F_STARTED" "$now"
    set_field "$i" "$F_ACTIVITY" "$now"
    set_field "$i" "$F_STATUS" "active"
    set_field "$i" "$F_PID" "${explicit_pid:-$(owner_pid)}"
    set_field "$i" "$F_TERMINAL" "$terminal"
    set_field "$i" "$F_URL" "$(yaml_text "$remote_url")"
    save_sessions

    echo "Session ${session_id} registered for ${project}."
    echo "$session_id"
}

do_deregister() {
    local target_id=""

    while [ $# -gt 0 ]; do
        case "$1" in
            --id) target_id="${2?--id needs a value}"; shift 2 ;;
            *) shift ;;
        esac
    done

    load_sessions
    if [ "$COUNT" -eq 0 ]; then
        echo "No active sessions."
        return 0
    fi

    find_target "$target_id" || return 1
    save_sessions " ${FOUND} "
    echo "Session ${TARGET_ID} deregistered."
    echo "Active sessions remaining: $((COUNT - 1))"
}

do_list() {
    local filter_project=""

    while [ $# -gt 0 ]; do
        case "$1" in
            --project) filter_project="${2?--project needs a value}"; shift 2 ;;
            *) shift ;;
        esac
    done

    do_clean

    local i matching=0
    for ((i = 0; i < COUNT; i++)); do
        field "$i" "$F_PROJECT"
        if [ -z "$filter_project" ] || [ "$VALUE" = "$filter_project" ]; then matching=$((matching + 1)); fi
    done

    if [ "$matching" -eq 0 ]; then
        if [ "$COUNT" -gt 0 ]; then
            echo "No active sessions for project: ${filter_project}"
        else
            echo "No active sessions."
        fi
        return 0
    fi

    echo "Active Sessions (${matching}):"
    echo ""

    local now_epoch current_pid project line times
    now_epoch=$(get_epoch)
    current_pid=$(owner_pid)
    for ((i = 0; i < COUNT; i++)); do
        field "$i" "$F_PROJECT"; project="$VALUE"
        if [ -n "$filter_project" ] && [ "$project" != "$filter_project" ]; then continue; fi

        field "$i" "$F_ID"; line="  ${VALUE}  ${project}"
        field "$i" "$F_PID"
        if [ "$VALUE" = "$current_pid" ] || [ "$VALUE" = "$PPID" ]; then line="${line}  (this session)"; fi
        field "$i" "$F_STATUS"
        if [ "$VALUE" = "idle" ]; then line="${line} [idle]"; fi
        echo "$line"

        field "$i" "$F_DESCRIPTION"
        if [ -n "$VALUE" ]; then echo "               $(yaml_plain "$VALUE")"; fi

        times=""
        field "$i" "$F_STARTED"
        if [ -n "$VALUE" ]; then
            times="Started $(format_relative_time $((now_epoch - $(iso_to_epoch "$VALUE"))))"
        fi
        field "$i" "$F_ACTIVITY"
        if [ -n "$VALUE" ]; then
            times="${times:+${times}, }last active $(format_relative_time $((now_epoch - $(iso_to_epoch "$VALUE"))))"
        fi
        if [ -n "$times" ]; then echo "               ${times}"; fi
        echo ""
    done
}

do_heartbeat() {
    local target_id="" new_task="" new_description=""

    while [ $# -gt 0 ]; do
        case "$1" in
            --id) target_id="${2?--id needs a value}"; shift 2 ;;
            --task) new_task="${2?--task needs a value}"; shift 2 ;;
            --description) new_description="${2?--description needs a value}"; shift 2 ;;
            *) shift ;;
        esac
    done

    load_sessions
    if [ "$COUNT" -eq 0 ]; then
        echo "No active sessions."
        return 1
    fi

    find_target "$target_id" || return 1
    set_field "$FOUND" "$F_ACTIVITY" "$(get_timestamp)"
    set_field "$FOUND" "$F_STATUS" "active"
    if [ -n "$new_task" ]; then set_field "$FOUND" "$F_TASK" "$(yaml_text "$new_task")"; fi
    if [ -n "$new_description" ]; then set_field "$FOUND" "$F_DESCRIPTION" "$(yaml_text "$new_description")"; fi
    save_sessions
    echo "Session ${TARGET_ID} updated."
}

do_count() {
    do_clean
    echo "$COUNT"
}

# ============================================================================
# MAIN DISPATCH
# ============================================================================

main() {
    local subcommand="${1:-}"

    if [ -z "$subcommand" ]; then
        echo "Usage: $0 <subcommand> [options]"
        echo ""
        echo "Subcommands:"
        echo "  register    Register a new session"
        echo "  deregister  Remove a session"
        echo "  list        List active sessions"
        echo "  clean       Remove stale sessions"
        echo "  heartbeat   Update session activity"
        echo "  count       Output count of active sessions"
        echo ""
        echo "Options:"
        echo "  --project <name>       Project name (register, list)"
        echo "  --description <desc>   Session description (register, heartbeat)"
        echo "  --remote-url <url>     Remote session URL (register)"
        echo "  --id <session-id>      Target session (deregister, heartbeat)"
        echo "  --task <task-id>       Current task (heartbeat)"
        echo "  --pid <pid>            Explicit PID for stale detection (register)"
        return 1
    fi

    shift
    take_lock
    [ -f "$SESSIONS_FILE" ] || save_sessions

    case "$subcommand" in
        register) do_register "$@" ;;
        deregister) do_deregister "$@" ;;
        list) do_list "$@" ;;
        clean) do_clean "true" ;;
        heartbeat) do_heartbeat "$@" ;;
        count) do_count ;;
        *)
            echo "Error: Unknown subcommand '${subcommand}'" >&2
            echo "Run '$0' without arguments for usage." >&2
            return 1
            ;;
    esac
}

main "$@"
ACP_DONE=true
