#!/bin/bash
# acp.driver-yaml.sh — Pluggable Driver System helpers
# Reads and queries agent/driver.yaml to determine how ACP routes tool invocations.
#
# Usage: source agent/scripts/acp.driver-yaml.sh
#
# All functions are POSIX-portable and macOS bash 3.2+ compatible.
# No external deps. No declare -A, mapfile, or bash 4+ features.
#
# Driver config is read from ${DRIVER_YAML:-agent/driver.yaml}.
# Override DRIVER_YAML in tests to point to a fixture file.
#
# See: agent/schemas/driver.schema.yaml (validation schema)
# See: agent/driver.template.yaml (starter config)

# Prevent duplicate sourcing
if [ -n "${ACP_DRIVER_YAML_LOADED:-}" ]; then
    return 0
fi
ACP_DRIVER_YAML_LOADED=1

# ---------------------------------------------------------------------------
# Internal helpers
# ---------------------------------------------------------------------------

# _driver_file — resolves the path to driver.yaml (or override via env)
_driver_file() {
    echo "${DRIVER_YAML:-agent/driver.yaml}"
}

# _driver_exists — returns 0 if driver.yaml is present, 1 otherwise
_driver_exists() {
    [ -f "$(_driver_file)" ]
}

# _driver_section <key>
# Prints the lines inside one top-level map (drivers: or overrides:).
_driver_section() {
    _driver_exists || return 0
    awk -v key="$1" '
        /^[^[:space:]#]/ { inside = ($0 ~ "^" key ":"); next }
        inside { sub(/\r$/, ""); print }
    ' "$(_driver_file)"
}

# _driver_block <section> <name>
# Prints the lines (4+ spaces) under "  <name>:" within a section.
_driver_block() {
    _driver_section "$1" | awk -v name="$2" '
        /^  [^[:space:]#]/ { inside = (index($0, "  " name ":") == 1); next }
        inside && /^    / { print }
    '
}

# _driver_tool_block <tool>
_driver_tool_block() {
    _driver_exists || return 1
    _driver_block drivers "$1"
}

# ---------------------------------------------------------------------------
# Public API
# ---------------------------------------------------------------------------

# driver_get <tool> [field]
# Returns driver config for a tool. If field specified, returns only that field value.
# Returns empty string if driver.yaml doesn't exist or tool not configured.
driver_get() {
    local tool="$1"
    local field="${2:-}"
    _driver_exists || return 0

    if [ -n "$field" ]; then
        driver_query "$tool" "$field"
    else
        _driver_tool_block "$tool"
    fi
}

# driver_list
# Lists all configured tool names, one per line.
driver_list() {
    _driver_section drivers | grep -E '^  [a-zA-Z0-9_-]+:' | sed 's/^  //' | sed 's/:.*//'
}

# driver_override_commands
# Lists the commands that have step overrides, one per line.
driver_override_commands() {
    _driver_section overrides | grep -E '^  [a-zA-Z0-9_.-]+:' | sed 's/^  //' | sed 's/:.*//'
}

# driver_step_override <command> <step>
# Prints "skip" when overrides.<command>.<step> is skip, nothing otherwise.
driver_step_override() {
    local value
    value="$(_driver_block overrides "$1" | grep "^    $2:" | head -1 \
        | sed "s/^    $2:[[:space:]]*//" | sed 's/[[:space:]]*#.*//' | sed "s/^['\"]//;s/['\"]$//")"
    [ "$value" = "skip" ] && echo "skip"
    return 0
}

# driver_query <tool> <field>
# Returns the value of a specific field for a tool driver.
# Returns empty string if not found.
driver_query() {
    local tool="$1"
    local field="$2"
    _driver_tool_block "$tool" | grep "^    ${field}:" | head -1 | sed "s/^    ${field}:[[:space:]]*//" | sed 's/[[:space:]]*#.*//' | sed "s/^['\"]//;s/['\"]$//"
}

# driver_type <tool>
# Returns driver type (native|mcp|http|custom) for a tool.
# Returns 'native' if driver.yaml absent or tool not configured.
driver_type() {
    local tool="$1"
    local dtype
    _driver_exists || { echo "native"; return 0; }
    dtype="$(driver_query "$tool" "type")"
    if [ -z "$dtype" ]; then
        echo "native"
    else
        echo "$dtype"
    fi
}

# driver_is_native <tool>
# Returns 0 (success/true) if tool uses native driver or driver.yaml doesn't exist.
# Returns 1 if tool uses a non-native driver.
driver_is_native() {
    local tool="$1"
    local dtype
    dtype="$(driver_type "$tool")"
    [ "$dtype" = "native" ]
}

# driver_override <tool> <field> <value>
# Writes a field override to driver.yaml.
# Adds the field under the tool block if it doesn't exist; updates it if it does.
# Creates the drivers: map and tool block if missing.
# POSIX-safe write (BSD sed compatible via temp file approach).
driver_override() {
    local tool="$1"
    local field="$2"
    local value="$3"
    local file
    file="$(_driver_file)"

    # Create driver.yaml if absent
    if [ ! -f "$file" ]; then
        printf '---\ndrivers:\n  %s:\n    %s: %s\n' "$tool" "$field" "$value" > "$file"
        return 0
    fi

    # Rewrite through a temp file (BSD-safe), touching only the drivers: map.
    local tmpfile
    tmpfile="$(mktemp)"
    tr -d '\r' < "$file" | awk -v tool="$tool" -v field="$field" -v val="$value" '
        function add_field() { printf "    %s: %s\n", field, val; done = 1 }
        function add_tool() { printf "  %s:\n", tool; add_field() }
        function leave_tool() { if (in_tool && !done) add_field(); in_tool = 0 }
        /^[^[:space:]#]/ {
            leave_tool()
            if (in_drivers && !done) add_tool()
            in_drivers = ($0 ~ /^drivers:/)
            if (in_drivers) seen = 1
            print; next
        }
        in_drivers && /^  [^[:space:]#]/ {
            leave_tool()
            in_tool = (index($0, "  " tool ":") == 1)
            print; next
        }
        in_tool && index($0, "    " field ":") == 1 { add_field(); next }
        { print }
        END {
            leave_tool()
            if (!done) {
                if (!seen) print "drivers:"
                add_tool()
            }
        }
    ' > "$tmpfile" && mv "$tmpfile" "$file"
}

# driver_validate
# Validates driver.yaml structure: checks required fields exist.
# Prints an error message to stderr and returns 1 if invalid.
# Returns 0 if valid or if driver.yaml is absent (absent = native defaults, always valid).
driver_validate() {
    _driver_exists || return 0
    local file
    file="$(_driver_file)"

    # Must have drivers: key
    if ! grep -q "^drivers:" "$file"; then
        echo "driver_validate: missing required 'drivers:' key in $(basename "$file")" >&2
        return 1
    fi

    # Each tool block must have a type: field
    local errors=0 tool dtype
    while IFS= read -r tool; do
        dtype="$(driver_query "$tool" "type")"
        if [ -z "$dtype" ]; then
            echo "driver_validate: tool '${tool}' is missing required 'type:' field" >&2
            errors=$((errors + 1))
        else
            case "$dtype" in
                native|mcp|http|custom) ;;
                *)
                    echo "driver_validate: tool '${tool}' has invalid type '${dtype}' (must be: native, mcp, http, custom)" >&2
                    errors=$((errors + 1))
                    ;;
            esac
        fi
        # mcp requires server + method
        if [ "$dtype" = "mcp" ]; then
            [ -z "$(driver_query "$tool" "server")" ] && {
                echo "driver_validate: tool '${tool}' type=mcp requires 'server:' field" >&2
                errors=$((errors + 1))
            }
            [ -z "$(driver_query "$tool" "method")" ] && {
                echo "driver_validate: tool '${tool}' type=mcp requires 'method:' field" >&2
                errors=$((errors + 1))
            }
        fi
        # http requires url
        if [ "$dtype" = "http" ]; then
            [ -z "$(driver_query "$tool" "url")" ] && {
                echo "driver_validate: tool '${tool}' type=http requires 'url:' field" >&2
                errors=$((errors + 1))
            }
        fi
        # custom requires command
        if [ "$dtype" = "custom" ]; then
            [ -z "$(driver_query "$tool" "command")" ] && {
                echo "driver_validate: tool '${tool}' type=custom requires 'command:' field" >&2
                errors=$((errors + 1))
            }
        fi
    done <<EOF
$(driver_list)
EOF

    # overrides: every key is a command doc and every step value is "skip"
    local commands_dir command line
    commands_dir="$(dirname "$file")/commands"
    while IFS= read -r command; do
        [ -n "$command" ] || continue
        if [ -d "$commands_dir" ] && [ ! -f "${commands_dir}/${command}.md" ]; then
            echo "driver_validate: override '${command}' has no command doc in ${commands_dir}" >&2
            errors=$((errors + 1))
        fi
        while IFS= read -r line; do
            line="${line%%#*}"
            [ -n "${line// /}" ] || continue
            if ! printf '%s\n' "$line" | grep -qE "^    [a-zA-Z0-9_]+:[[:space:]]*['\"]?skip['\"]?[[:space:]]*$"; then
                echo "driver_validate: override '${command}' step must be 'skip': ${line# }" >&2
                errors=$((errors + 1))
            fi
        done <<EOF
$(_driver_block overrides "$command")
EOF
    done <<EOF
$(driver_override_commands)
EOF

    [ "$errors" -eq 0 ] && return 0 || return 1
}

# driver_status
# Prints a human-readable summary of configured drivers.
driver_status() {
    if ! _driver_exists; then
        echo "Driver config: absent (all tools use native defaults)"
        return 0
    fi
    echo "Driver config: $(_driver_file)"
    echo ""
    local count=0 tool dtype server method url cmd
    while IFS= read -r tool; do
        dtype="$(driver_type "$tool")"
        case "$dtype" in
            native)
                printf "  %-16s  native\n" "$tool"
                ;;
            mcp)
                server="$(driver_query "$tool" "server")"
                method="$(driver_query "$tool" "method")"
                printf "  %-16s  mcp → %s::%s\n" "$tool" "$server" "$method"
                ;;
            http)
                url="$(driver_query "$tool" "url")"
                printf "  %-16s  http → %s\n" "$tool" "$url"
                ;;
            custom)
                cmd="$(driver_query "$tool" "command")"
                printf "  %-16s  custom → %s\n" "$tool" "$cmd"
                ;;
            *)
                printf "  %-16s  %s\n" "$tool" "$dtype"
                ;;
        esac
        count=$((count + 1))
    done <<EOF
$(driver_list)
EOF
    echo ""
    echo "  $count driver(s) configured"
}
