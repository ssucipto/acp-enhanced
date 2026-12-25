#!/bin/bash
# Generic YAML Parser with AST
# Needs Bash 3.2 or later and no other YAML tool
# Version: 1.0.0
# Created: 2026-02-21

# Bash 5.2 gives "&" a meaning in ${var//pattern/text}; older versions do not.
shopt -u patsub_replacement 2>/dev/null || true

# ============================================================================
# HOW THE TREE IS KEPT
# ============================================================================
# _YR[n] is the record of node n: "id|type|key|value|parent|children". AST_FILE holds
# the same lines. Reading goes through _YR, so no program is started per field: that
# cost seconds per command, and far more on Windows.
#
# Callers may change the tree inside $(...), for example node=$(yaml_array_append_object p).
# Such a change reaches the parent shell only through AST_FILE. Every change therefore
# also writes a new number to AST_FILE.v, and _yaml_load reads the file again when that
# number is not the one this shell knows. Call _yaml_load before using _YR.

_yaml_load() {
    local _v="" _l
    if [ -f "$AST_FILE.v" ]; then read -r _v < "$AST_FILE.v" || true; fi
    if [ "$_YR_FILE" = "$AST_FILE" ] && [ "$_YR_VERSION" = "$_v" ]; then return 0; fi
    _YR=()
    while IFS= read -r _l || [ -n "$_l" ]; do _YR[${#_YR[@]}]="$_l"; done < "$AST_FILE"
    _YR_FILE="$AST_FILE"; _YR_VERSION="$_v"
}

_yaml_changed() {
    _YR_VERSION=$((${_YR_VERSION:-0} + 1))
    printf '%s\n' "$_YR_VERSION" > "$AST_FILE.v"
}

# Usage: _yaml_put_node "node_id" "record"
_yaml_put_node() {
    _YR[$(($1))]="$2"
    printf '%s\n' "${_YR[@]}" > "$AST_FILE"
    _yaml_changed
}

# Add a record that no parent lists yet. Sets _YC to its id.
# Usage: _yaml_new_node "type" "key" "value" "parent_id"
_yaml_new_node() {
    local _k
    _yaml_load
    _yaml_pct_encode "$2"; _k="$_YE"
    _yaml_pct_encode "$3"
    _YC=${#_YR[@]}
    _YR[$_YC]="${_YC}|$1|${_k}|${_YE}|$4|"
    printf '%s\n' "${_YR[$_YC]}" >> "$AST_FILE"
    _yaml_changed
}

# ============================================================================
# GLOBAL STATE
# ============================================================================

# Prevent variable reset on re-sourcing
if [ -z "${YAML_PARSER_LOADED:-}" ]; then
    YAML_PARSER_LOADED=1
    AST_FILE=""
    AST_ROOT_ID=0
    YAML_CURRENT_FILE=""
    _YR=(); _YR_FILE=""; _YR_VERSION=""
fi

# ============================================================================
# UTILITY FUNCTIONS
# ============================================================================

init_ast() {
    cleanup_ast  # remove any prior temp file before creating a new one
    AST_FILE=$(mktemp)
    echo "0|map||root|-1|" > "$AST_FILE"
    AST_ROOT_ID=0
    _YR=("0|map||root|-1|"); _YR_FILE="$AST_FILE"; _YR_VERSION=""
    # Script-level trap cleanup_ast on EXIT is set at the bottom of this file.
    # Do NOT set trap here — subshells ($(...)) inherit the trap and would
    # delete AST_FILE on subshell exit, breaking the parent shell's AST state.
}

cleanup_ast() {
    if [ -n "$AST_FILE" ] && [ -f "$AST_FILE" ]; then
        rm -f "$AST_FILE" "$AST_FILE.v"
    fi
}

get_next_node_id() {
    _yaml_load
    echo "${#_YR[@]}"
}

# NOTE (M85 task-299 / F2-06): a SECOND definition of create_node() lived here.
# It escaped `|` as `\|`, but a later definition (further down this file, commented
# "Original create_node for backward compatibility") overrode it — bash keeps the
# last definition loaded — so the escaping never ran. `declare -f create_node`
# confirmed zero escaping lines in the live function. That shadowing duplicate was
# the actual mechanism behind F-112-01. Deleted here; the surviving definition now
# percent-encodes instead. Do not reintroduce a second definition.

get_node() {
    _yaml_load
    printf '%s\n' "${_YR[$(($1))]:-}"
}

# Percent-encode / decode the record delimiter so a value containing `|` survives
# the pipe-delimited AST format (F-112-01).
#
# Chosen over backslash escaping deliberately: with `\|` every splitter must
# distinguish an escaped delimiter from a real one, and 7 sites in this file rebuild
# a record from split fields — 7 chances to lose it silently. With percent-encoding
# no literal `|` ever reaches the record, so splitting stays trivial and those 7
# sites need no change.
#
# `%` is encoded FIRST and decoded LAST; otherwise a literal "%7C" in user data
# would decode into a delimiter.
_yaml_pct_encode() {   # sets _YE
    _YE="${1//%/%25}"
    _YE="${_YE//|/%7C}"
    # A record is one line; a line break in a value must not start another one.
    _YE="${_YE//$'\r'/}"
    _YE="${_YE//$'\n'/ }"
}

# Quote free text that would not survive as a plain scalar: " #" starts a comment.
# Usage: safe=$(yaml_text "Fix #12: login")     yaml_plain "$safe" reverses it
yaml_text() {
    local text="${1//$'\n'/ }" quote="'"   # Bash 3.2 would keep the backslash of \'
    case "$text" in
        *[[:space:]]\#*|\#*|\"*|\'*|\[*|\{*|-\ *) printf '"%s"\n' "${text//\"/$quote}" ;;
        *) printf '%s\n' "$text" ;;
    esac
}

yaml_plain() {
    local text="$1"
    case "$text" in
        \"*\") text="${text#?}"; text="${text%?}" ;;
    esac
    printf '%s\n' "$text"
}

_yaml_pct_decode() {   # sets _YD
    _YD="${1//%7C/|}"
    _YD="${_YD//%25/%}"
}

# Split an AST record into globals without forking.
#
# Records are "id|type|key|value|parent|children". Every field read used to cost a
# `cut` subprocess, and `cut` was 703 of the 1498 forks in a single 89-node parse
# (47%) — see M85 task-299 / F2-07. Parameter expansion does the same work in-process.
#
# Semantics are deliberately IDENTICAL to `cut -d'|' -fN`, including the behaviour on
# a value that itself contains `|`: the field is truncated at the first pipe and later
# fields shift. That is bug F-112-01 and it is preserved here on purpose so this change
# is byte-identical; the fix is a separate commit with its own assertions.
#
# Sets: _YN_ID _YN_TYPE _YN_KEY _YN_VALUE _YN_PARENT _YN_CHILDREN
_yaml_split_node() {
    local _rec="$1" _rest
    _YN_ID="${_rec%%|*}";       _rest="${_rec#*|}"
    _YN_TYPE="${_rest%%|*}";    _rest="${_rest#*|}"
    _YN_KEY="${_rest%%|*}";     _rest="${_rest#*|}"
    _YN_VALUE="${_rest%%|*}";   _rest="${_rest#*|}"
    _YN_PARENT="${_rest%%|*}";  _rest="${_rest#*|}"
    _YN_CHILDREN="${_rest%%|*}"
}

# Trim whitespace without forking. bash 3.2 has no extglob-free greedy suffix
# strip, so these loop — still far cheaper than `sed`, which cost one fork per call
# and was paired with `cut` on every key:value line (M85 task-299).
_YAML_TAB="$(printf '\t')"

_yaml_rtrim() {   # sets _YT
    _YT="$1"
    while :; do
        case "$_YT" in
            *' ') _YT="${_YT% }" ;;
            *"$_YAML_TAB") _YT="${_YT%?}" ;;
            *) break ;;
        esac
    done
}

_yaml_ltrim() {   # sets _YT
    _YT="$1"
    while :; do
        case "$_YT" in
            ' '*) _YT="${_YT# }" ;;
            "$_YAML_TAB"*) _YT="${_YT#?}" ;;
            *) break ;;
        esac
    done
}

get_node_field() {
    local node_id="$1"
    local field_num="$2"
    _yaml_load
    _yaml_split_node "${_YR[$((node_id))]:-}"
    case "$field_num" in
        1) printf '%s\n' "$_YN_ID" ;;
        2) printf '%s\n' "$_YN_TYPE" ;;
        3) _yaml_pct_decode "$_YN_KEY";   printf '%s\n' "$_YD" ;;
        4) _yaml_pct_decode "$_YN_VALUE"; printf '%s\n' "$_YD" ;;
        5) printf '%s\n' "$_YN_PARENT" ;;
        6) printf '%s\n' "$_YN_CHILDREN" ;;
        *) printf '\n' ;;
    esac
}

add_child() {
    local rec
    _yaml_load
    rec="${_YR[$(($1))]}"
    # The list of children is the last field
    case "$rec" in
        *\|) _yaml_put_node "$1" "${rec}$2" ;;
        *) _yaml_put_node "$1" "${rec},$2" ;;
    esac
}

update_node_type() {
    _yaml_load
    _yaml_split_node "${_YR[$(($1))]}"
    _yaml_put_node "$1" "${_YN_ID}|$2|${_YN_KEY}|${_YN_VALUE}|${_YN_PARENT}|${_YN_CHILDREN}"
}

# Count leading spaces in a string.
# Usage: get_indent_level "  key: value"  → 2
get_indent_level() {
    local line="$1"
    local count=0
    while [ "$line" != "${line# }" ]; do
        count=$((count + 1))
        line="${line# }"
    done
    echo "$count"
}

# Remove inline comments from a YAML line (quote-aware — F2-09).
# Usage: strip_comments "key: value # comment"  → "key: value "
#        strip_comments 'quoted_hash: "tracked #42 open"'  → full line preserved
# A `#` is a comment only when outside quotes AND at line start or after whitespace.
_yaml_strip_comments() {   # sets _YS
    local line="$1"

    # Fast paths — keep yaml_parse hot loop under the unit perf budget.
    case "$line" in
        *'#'*) ;;
        *) _YS="$line"; return ;;
    esac
    case "$line" in
        *\"*|*"'"*) ;;
        *)
            # Unquoted: strip from first whitespace-# (or leading #).
            local _sc="$line"
            if [[ "$_sc" =~ ^(.*[[:space:]])# ]]; then
                _YS="${BASH_REMATCH[1]}"
            elif [[ "$_sc" == \#* ]]; then
                _YS=""
            else
                # bare # without prior whitespace (e.g. URL fragment) — keep
                _YS="$line"
            fi
            return
            ;;
    esac

    local i=0
    local len=${#line}
    local out=""
    local quote=""
    local c prev

    while [ "$i" -lt "$len" ]; do
        c="${line:i:1}"
        if [ -n "$quote" ]; then
            out="${out}${c}"
            if [ "$quote" = '"' ]; then
                if [ "$c" = '\' ]; then
                    i=$((i + 1))
                    if [ "$i" -lt "$len" ]; then
                        out="${out}${line:i:1}"
                    fi
                elif [ "$c" = '"' ]; then
                    quote=""
                fi
            else
                # single-quoted: '' is an escaped quote
                if [ "$c" = "'" ]; then
                    if [ "$((i + 1))" -lt "$len" ] && [ "${line:i+1:1}" = "'" ]; then
                        i=$((i + 1))
                        out="${out}'"
                    else
                        quote=""
                    fi
                fi
            fi
        else
            case "$c" in
                '"'|"'")
                    quote="$c"
                    out="${out}${c}"
                    ;;
                '#')
                    if [ -z "$out" ]; then
                        break
                    fi
                    prev="${out: -1}"
                    if [[ "$prev" =~ [[:space:]] ]]; then
                        break
                    fi
                    out="${out}${c}"
                    ;;
                *)
                    out="${out}${c}"
                    ;;
            esac
        fi
        i=$((i + 1))
    done
    _YS="$out"
}

strip_comments() {
    _yaml_strip_comments "$1"
    printf '%s\n' "$_YS"
}

# Trim leading and trailing whitespace from a string.
# Usage: trim "  value  "  → "value"
trim() {
    local s="$1"
    s="${s#"${s%%[![:space:]]*}"}"
    s="${s%"${s##*[![:space:]]}"}"
    printf '%s' "$s"
}

# Return 0 (true) if line is a YAML array item (starts with optional whitespace then "- ").
# Usage: is_array_item "  - item"  → 0 (true)
is_array_item() {
    local trimmed="${1#"${1%%[![:space:]]*}"}"
    case "$trimmed" in
        -\ *|-) return 0 ;;
        *) return 1 ;;
    esac
}

# ============================================================================
# PARSER
# ============================================================================

yaml_parse() {
    local file="$1"
    
    if [ ! -f "$file" ]; then
        echo "Error: File not found: $file" >&2
        return 1
    fi
    
    cleanup_ast
    init_ast
    YAML_CURRENT_FILE="$file"
    
    # State tracking
    local parent_stack="0"
    local indent_stack="-1"
    local current_parent=0
    local prev_indent=-1
    local last_key_node=-1
    local line _has_colon _ekey n=1

    # Node n: its type, its "key|value|parent" and its children. Joined at the end.
    local -a types middles kids
    types=("map"); middles=("|root|-1"); kids=("")
    
    while IFS= read -r line || [ -n "$line" ]; do
        # Skip empty lines
        [ -z "$line" ] && continue
        
        # Skip comment lines, indented or not (strip_comments only removes inline
        # comments, so an indented "#  key: v  # hint" would otherwise parse as a key)
        case "${line#"${line%%[![:space:]]*}"}" in \#*) continue ;; esac
        
        # Strip inline comments (quote-aware — F2-09)
        case "$line" in *'#'*) _yaml_strip_comments "$line"; line="$_YS" ;; esac
        
        # Calculate indentation
        local indent=0
        local trimmed="$line"
        while [ "$trimmed" != "${trimmed# }" ]; do
            indent=$((indent + 1))
            trimmed="${trimmed# }"
        done
        
        # Skip empty after trim
        [ -z "$trimmed" ] && continue
        
        # Handle dedent - pop stack
        while [ "$prev_indent" -ge 0 ] && [ "$indent" -le "$prev_indent" ]; do
            # Pop one level
            # ${s%,*} strips from the LAST comma — same as sed 's/,[^,]*$//',
            # and a no-op when there is no comma, matching sed.
            parent_stack="${parent_stack%,*}"
            indent_stack="${indent_stack%,*}"
            
            # Get new current parent
            # ${s##*,} is the last comma-separated field — same as awk -F, '{print $NF}',
            # and a no-op when there is no comma, matching awk's single-field case.
            current_parent="${parent_stack##*,}"
            prev_indent="${indent_stack##*,}"
            
            # Handle empty stack
            [ -z "$current_parent" ] && current_parent=0
            [ -z "$prev_indent" ] && prev_indent=-1
            
            last_key_node=-1
        done
        
        # Parse line content
        # case-glob instead of `grep -q` — one fork per parsed line removed.
        if [ "${trimmed#-[[:space:]]}" != "$trimmed" ] || [ "${trimmed#- }" != "$trimmed" ]; then
            # Array item
            local item_content
            _yaml_ltrim "${trimmed#-}"; item_content="$_YT"
            
            # Convert last key node to array if needed
            if [ "$last_key_node" -ge 0 ]; then
                types[$last_key_node]="array"
                current_parent="$last_key_node"
                last_key_node=-1
            fi
            
            # Check if inline object (has colon on same line)
            case "$item_content" in *:*) _has_colon=1 ;; *) _has_colon=0 ;; esac
            if [ "$_has_colon" -eq 1 ]; then
                # Inline object: - name: value
                local obj_node
                obj_node=$n; n=$((n + 1))
                types[$obj_node]="map"; middles[$obj_node]="||$current_parent"; kids[$obj_node]=""
                kids[$current_parent]="${kids[$current_parent]:+${kids[$current_parent]},}$obj_node"
                
                # Parse first field
                local key value
                _yaml_rtrim "${item_content%%:*}"; key="$_YT"
                _yaml_ltrim "${item_content#*:}"; value="$_YT"
                
                local field_node
                field_node=$n; n=$((n + 1))
                _yaml_pct_encode "$key"; _ekey="$_YE"
                _yaml_pct_encode "$value"
                types[$field_node]="scalar"; middles[$field_node]="${_ekey}|${_YE}|$obj_node"; kids[$field_node]=""
                kids[$obj_node]="${kids[$obj_node]:+${kids[$obj_node]},}$field_node"
                
                # Push object onto stack for potential additional fields
                parent_stack="$parent_stack,$obj_node"
                indent_stack="$indent_stack,$indent"
                current_parent="$obj_node"
                prev_indent="$indent"
            else
                # Simple array item: - value
                local item_node
                item_node=$n; n=$((n + 1))
                _yaml_pct_encode "$item_content"
                types[$item_node]="scalar"; middles[$item_node]="|${_YE}|$current_parent"; kids[$item_node]=""
                kids[$current_parent]="${kids[$current_parent]:+${kids[$current_parent]},}$item_node"
            fi
        elif case "$trimmed" in *:*) true ;; *) false ;; esac; then
            # Key-value pair
            local key value
            _yaml_rtrim "${trimmed%%:*}"; key="$_YT"
            _yaml_ltrim "${trimmed#*:}"; value="$_YT"
            
            if [ -z "$value" ]; then
                # Key with no value - map or array follows
                local node_id
                node_id=$n; n=$((n + 1))
                _yaml_pct_encode "$key"; _ekey="$_YE"
                types[$node_id]="map"; middles[$node_id]="${_ekey}||$current_parent"; kids[$node_id]=""
                kids[$current_parent]="${kids[$current_parent]:+${kids[$current_parent]},}$node_id"
                
                # Push onto stack
                parent_stack="$parent_stack,$node_id"
                indent_stack="$indent_stack,$indent"
                current_parent="$node_id"
                prev_indent="$indent"
                last_key_node="$node_id"
            else
                # Check for empty array [] or empty map {}
                if [ "$value" = "[]" ]; then
                    # Empty array
                    local node_id
                    node_id=$n; n=$((n + 1))
                    _yaml_pct_encode "$key"; _ekey="$_YE"
                    types[$node_id]="array"; middles[$node_id]="${_ekey}||$current_parent"; kids[$node_id]=""
                    kids[$current_parent]="${kids[$current_parent]:+${kids[$current_parent]},}$node_id"
                elif [ "$value" = "{}" ]; then
                    # Empty map
                    local node_id
                    node_id=$n; n=$((n + 1))
                    _yaml_pct_encode "$key"; _ekey="$_YE"
                    types[$node_id]="map"; middles[$node_id]="${_ekey}||$current_parent"; kids[$node_id]=""
                    kids[$current_parent]="${kids[$current_parent]:+${kids[$current_parent]},}$node_id"
                else
                    # Scalar value
                    local node_id
                    node_id=$n; n=$((n + 1))
                    _yaml_pct_encode "$key"; _ekey="$_YE"
                    _yaml_pct_encode "$value"
                    types[$node_id]="scalar"; middles[$node_id]="${_ekey}|${_YE}|$current_parent"; kids[$node_id]=""
                    kids[$current_parent]="${kids[$current_parent]:+${kids[$current_parent]},}$node_id"
                fi
            fi
        fi
    done < "$file"

    local i
    _YR=()
    for ((i = 0; i < n; i++)); do _YR[$i]="${i}|${types[$i]}|${middles[$i]}|${kids[$i]}"; done
    printf '%s\n' "${_YR[@]}" > "$AST_FILE"
    return 0
}

# ============================================================================
# QUERY ENGINE
# ============================================================================

# These three set _YC to the id of the node found, and return 1 if there is none.

_yaml_child_by_key() {   # parent_id key
    local _ids _id _want
    _yaml_split_node "${_YR[$(($1))]:-}"; _ids="$_YN_CHILDREN"
    _yaml_pct_encode "$2"; _want="$_YE"
    while [ -n "$_ids" ]; do
        _id="${_ids%%,*}"
        case "$_ids" in *,*) _ids="${_ids#*,}" ;; *) _ids="" ;; esac
        _yaml_split_node "${_YR[$((_id))]:-}"
        if [ "$_YN_KEY" = "$_want" ]; then _YC="$_id"; return 0; fi
    done
    _YC=""
    return 1
}

_yaml_child_by_index() {   # parent_id index
    local _ids _n="${2:-0}"
    _YC=""
    case "$_n" in *[!0-9]*) return 1 ;; esac
    _yaml_split_node "${_YR[$(($1))]:-}"; _ids="$_YN_CHILDREN"
    while [ "$_n" -gt 0 ]; do
        case "$_ids" in *,*) _ids="${_ids#*,}" ;; *) return 1 ;; esac
        _n=$((_n - 1))
    done
    _YC="${_ids%%,*}"
    [ -n "$_YC" ]
}

# Follow a path such as "projects.demo.tags[0]", with or without a leading dot
_yaml_find() {
    local _rest="${1#.}" _seg _at="$AST_ROOT_ID" _index
    _yaml_load
    while [ -n "$_rest" ]; do
        _seg="${_rest%%.*}"
        case "$_rest" in *.*) _rest="${_rest#*.}" ;; *) _rest="" ;; esac
        case "$_seg" in
            *\[*)
                _index="${_seg##*\[}"
                _yaml_child_by_key "$_at" "${_seg%%\[*}" || return 1
                _yaml_child_by_index "$_YC" "${_index%%\]*}" || return 1
                ;;
            *) _yaml_child_by_key "$_at" "$_seg" || return 1 ;;
        esac
        _at="$_YC"
    done
    _YC="$_at"
}

find_child_by_key() {
    _yaml_load
    _yaml_child_by_key "$1" "$2" || return 1
    echo "$_YC"
}

find_child_by_index() {
    _yaml_load
    _yaml_child_by_index "$1" "$2" || return 1
    echo "$_YC"
}

# yaml_query: query the loaded AST for a value at the given dot-path.
# The path must NOT start with a dot (e.g. "acp.plan.draft.create_mode").
#
# For SCALAR nodes: returns the value with no trailing colon.
# For MAP or ARRAY nodes: returns each direct child key followed by ':'
#   (e.g. "plan:" for a map child named "plan"). This is intentional
#   for YAML-list-style output. Callers that need bare key names should
#   strip the trailing colon via: key="${key%:}"
# Returns: empty output and exit 1 if path not found.
# Note: Call yaml_get(file, path) instead if the AST is not yet loaded.
yaml_query() {
    if [ -z "$AST_FILE" ] || [ ! -f "$AST_FILE" ]; then
        echo "Error: No AST loaded. Call yaml_parse first." >&2
        return 1
    fi

    _yaml_find "$1" || return 1
    _yaml_split_node "${_YR[$((_YC))]:-}"

    case "$_YN_TYPE" in
        map|array)
            local ids="$_YN_CHILDREN" id
            while [ -n "$ids" ]; do
                id="${ids%%,*}"
                case "$ids" in *,*) ids="${ids#*,}" ;; *) ids="" ;; esac
                _yaml_split_node "${_YR[$((id))]:-}"
                if [ "$_YN_TYPE" = "scalar" ] && [ -z "$_YN_KEY" ]; then
                    # Bare array scalar item (e.g. "- production") — return value
                    _yaml_pct_decode "$_YN_VALUE"; printf '%s\n' "$_YD"
                else
                    _yaml_pct_decode "$_YN_KEY"; printf '%s:\n' "$_YD"
                fi
            done
            ;;
        *) _yaml_pct_decode "$_YN_VALUE"; printf '%s\n' "$_YD" ;;
    esac
    return 0
}

# Create a new node in the AST (used by yaml_set for auto-creation)
# Usage: node_id=$(create_node_and_link "type" "key" "value" "parent_id")
# Returns: new node ID
# NOTE: This version adds the node as a child of parent (for yaml_set)
create_node_and_link() {
    _yaml_new_node "$1" "$2" "$3" "$4"
    local new_id="$_YC"
    if [ "$4" != "-1" ]; then add_child "$4" "$new_id"; fi
    _YC="$new_id"
    echo "$new_id"
}

# Original create_node for backward compatibility (does NOT link to parent)
create_node() {
    _yaml_new_node "$1" "$2" "$3" "$4"
    echo "$_YC"
}

yaml_set() {
    local new_value="$2"

    if [ -z "$AST_FILE" ] || [ ! -f "$AST_FILE" ]; then
        echo "Error: No AST loaded. Call yaml_parse first." >&2
        return 1
    fi

    _yaml_load
    local rest="${1#.}" segment index current_node="$AST_ROOT_ID" type

    # Follow the path, creating what is missing
    while [ -n "$rest" ]; do
        segment="${rest%%.*}"
        case "$rest" in *.*) rest="${rest#*.}" ;; *) rest="" ;; esac
        case "$segment" in
            *\[*)
                index="${segment##*\[}"; index="${index%%\]*}"
                _yaml_child_by_key "$current_node" "${segment%%\[*}" \
                    || create_node_and_link "array" "${segment%%\[*}" "" "$current_node" >/dev/null
                if ! _yaml_child_by_index "$_YC" "$index"; then
                    echo "Error: Cannot create array index $index (not supported yet)" >&2
                    return 1
                fi
                ;;
            *)
                if ! _yaml_child_by_key "$current_node" "$segment"; then
                    if [ -z "$rest" ]; then
                        case "$new_value" in
                            "[]") create_node_and_link "array" "$segment" "" "$current_node" >/dev/null ;;
                            "{}") create_node_and_link "map" "$segment" "" "$current_node" >/dev/null ;;
                            *) create_node_and_link "scalar" "$segment" "$new_value" "$current_node" >/dev/null ;;
                        esac
                        return 0
                    fi
                    create_node_and_link "map" "$segment" "" "$current_node" >/dev/null
                fi
                ;;
        esac
        current_node="$_YC"
    done

    # Update existing node value
    _yaml_split_node "${_YR[$((current_node))]}"
    if [ "$new_value" = "[]" ]; then
        # Convert node to array type and clear children
        _yaml_put_node "$current_node" "${_YN_ID}|array|${_YN_KEY}||${_YN_PARENT}|"
    else
        _yaml_pct_encode "$new_value"
        _yaml_put_node "$current_node" "${_YN_ID}|${_YN_TYPE}|${_YN_KEY}|${_YE}|${_YN_PARENT}|${_YN_CHILDREN}"
    fi
}

yaml_write() {
    local output_file="$1"
    
    if [ -z "$AST_FILE" ] || [ ! -f "$AST_FILE" ]; then
        echo "Error: No AST loaded. Call yaml_parse first." >&2
        return 1
    fi
    
    _yaml_load
    serialize_node "$AST_ROOT_ID" 0 > "$output_file"
}

serialize_node() {
    local node_id="$1"
    local indent_level="$2"
    local parent_type="${3:-}"
    
    local node
    node="${_YR[$((node_id))]:-}"
    
    local type key value children parent_id
    _yaml_split_node "$node"
    type="$_YN_TYPE"
    _yaml_pct_decode "$_YN_KEY"; key="$_YD"
    _yaml_pct_decode "$_YN_VALUE"; value="$_YD"
    parent_id="$_YN_PARENT"; children="$_YN_CHILDREN"
    
    # Determine parent type if not provided
    if [ -z "$parent_type" ] && [ "$parent_id" -ge 0 ]; then
        _yaml_split_node "${_YR[$((parent_id))]:-}"
        parent_type="$_YN_TYPE"
    fi
    
    local indent=""
    local i=0
    while [ "$i" -lt "$indent_level" ]; do
        indent="$indent  "
        i=$((i + 1))
    done
    
    case "$type" in
        scalar)
            if [ -n "$key" ]; then
                echo "$indent$key: $value"
            else
                echo "$indent-  $value"
            fi
            ;;
        
        map)
            # If this map is in an array, first child gets dash prefix
            local is_first_child=true
            
            if [ "$node_id" -ne 0 ] && [ -n "$key" ]; then
                echo "$indent$key:"
            fi
            
            if [ -n "$children" ]; then
                local IFS=','
                local next_indent
                # Root node (id=0) doesn't add indentation
                if [ "$node_id" -eq 0 ]; then
                    next_indent="$indent_level"
                else
                    next_indent="$((indent_level + 1))"
                fi
                
                for child_id in $children; do
                    # If parent is array and this is first child, use dash
                    if [ "$parent_type" = "array" ] && [ "$is_first_child" = true ]; then
                        # Serialize first field with dash
                        local child_node
                        child_node="${_YR[$((child_id))]:-}"
                        local child_type child_key child_value
                        _yaml_split_node "$child_node"
                        child_type="$_YN_TYPE"
                        _yaml_pct_decode "$_YN_KEY"; child_key="$_YD"
                        _yaml_pct_decode "$_YN_VALUE"; child_value="$_YD"
                        
                        if [ "$child_type" = "scalar" ] && [ -n "$child_key" ]; then
                            echo "$indent- $child_key: $child_value"
                        fi
                        is_first_child=false
                    else
                        serialize_node "$child_id" "$next_indent" "$type"
                    fi
                done
            fi
            ;;
        
        array)
            if [ -n "$key" ]; then
                if [ -z "$children" ]; then
                    # Empty array — emit inline [] so yaml_parse reloads it as array, not map
                    echo "$indent$key: []"
                else
                    echo "$indent$key:"
                fi
            fi
            
            if [ -n "$children" ]; then
                local IFS=','
                # Array children need to be indented
                for child_id in $children; do
                    serialize_node "$child_id" "$((indent_level + 1))" "array"
                done
            fi
            ;;
    esac
}

# ============================================================================
# BACKWARD COMPATIBILITY
# ============================================================================

# _ast_valid: returns 0 if AST is loaded and the temp file still exists
_ast_valid() {
    [ -n "$AST_FILE" ] && [ -f "$AST_FILE" ]
}

yaml_get() {
    local file="$1"
    local key="$2"
    
    if [ "$YAML_CURRENT_FILE" != "$file" ] || ! _ast_valid; then
        yaml_parse "$file" || return 1
    fi
    
    yaml_query ".$key"
}

yaml_get_nested() {
    local file="$1"
    local path="$2"
    
    if [ "$YAML_CURRENT_FILE" != "$file" ] || ! _ast_valid; then
        yaml_parse "$file" || return 1
    fi
    
    yaml_query ".$path"
}

# Check if key exists (checks if node exists, not if it has a value)
yaml_has_key() {
    local file="$1"
    local key="$2"
    
    if [ "$YAML_CURRENT_FILE" != "$file" ] || ! _ast_valid; then
        yaml_parse "$file" || return 1
    fi
    
    _yaml_find "$key"
}

# Get array count (for object arrays)
# Usage: yaml_get_array file.yaml "contents.commands"
# Returns: count of array elements
yaml_get_array() {
    local file="$1"
    local path="$2"
    
    if [ "$YAML_CURRENT_FILE" != "$file" ] || ! _ast_valid; then
        yaml_parse "$file" || return 1
    fi
    
    _yaml_find "$path" || return 1
    _yaml_split_node "${_YR[$((_YC))]:-}"
    local ids="$_YN_CHILDREN" commas
    if [ -z "$ids" ]; then
        echo "0"
    else
        commas="${ids//[!,]/}"
        echo "$((${#commas} + 1))"
    fi
}

# Append scalar item to array
# Usage: yaml_array_append ".path.to.array" "value"
# Returns: node_id of new item
yaml_array_append() {
    if [ -z "$AST_FILE" ] || [ ! -f "$AST_FILE" ]; then
        echo "Error: No AST loaded. Call yaml_parse first." >&2
        return 1
    fi

    _yaml_find "$1" || return 1
    local array="$_YC" new_node
    _yaml_split_node "${_YR[$((array))]:-}"
    if [ "$_YN_TYPE" != "array" ]; then
        echo "Error: Path does not point to an array" >&2
        return 1
    fi

    _yaml_new_node "scalar" "" "$2" "$array"
    new_node="$_YC"
    add_child "$array" "$new_node"
    echo "$new_node"
}

# Delete a node at the specified path
# Usage: yaml_delete ".path.to.node"
# Returns: 0 on success, 1 on failure
yaml_delete() {
    local path="${1#.}"
    
    if [ -z "$1" ]; then
        echo "Error: Path is required" >&2
        return 1
    fi
    
    local parent_path=""
    case "$path" in *.*) parent_path="${path%.*}" ;; esac
    _yaml_find "$parent_path" || return 1
    local parent="$_YC" node_to_delete
    if ! _yaml_child_by_key "$parent" "${path##*.}"; then
        echo "Error: Node not found: $path" >&2
        return 1
    fi
    node_to_delete="$_YC"
    
    # Remove the child from its parent's list
    _yaml_split_node "${_YR[$((parent))]}"
    local ids=",${_YN_CHILDREN},"
    ids="${ids/,$node_to_delete,/,}"
    ids="${ids#,}"; ids="${ids%,}"
    _yaml_put_node "$parent" "${_YN_ID}|${_YN_TYPE}|${_YN_KEY}|${_YN_VALUE}|${_YN_PARENT}|${ids}"
    return 0
}

# Append object to array
# Usage: yaml_array_append_object ".path.to.array"
# Returns: node_id of new object (use yaml_object_set to add fields)
yaml_array_append_object() {
    if [ -z "$AST_FILE" ] || [ ! -f "$AST_FILE" ]; then
        echo "Error: No AST loaded. Call yaml_parse first." >&2
        return 1
    fi

    _yaml_find "$1" || return 1
    local array="$_YC" new_node
    _yaml_split_node "${_YR[$((array))]:-}"
    case "$_YN_TYPE" in
        array) ;;
        map)
            # An empty map becomes an array
            if [ -n "$_YN_CHILDREN" ]; then
                echo "Error: Path points to non-empty map, not array" >&2
                return 1
            fi
            update_node_type "$array" "array"
            ;;
        *) echo "Error: Path does not point to an array" >&2; return 1 ;;
    esac

    _yaml_new_node "map" "" "" "$array"
    new_node="$_YC"
    add_child "$array" "$new_node"
    echo "$new_node"
}

# Set field on object (for building objects in arrays)
# Usage: yaml_object_set node_id "field_name" "value"
yaml_object_set() {
    if [ -z "$AST_FILE" ] || [ ! -f "$AST_FILE" ]; then
        echo "Error: No AST loaded. Call yaml_parse first." >&2
        return 1
    fi

    _yaml_new_node "scalar" "$2" "$3" "$1"
    local field_node="$_YC"
    add_child "$1" "$field_node"
    echo "$field_node"
}

# ============================================================================
# MAIN
# ============================================================================

# No EXIT trap here — subshells inherit traps and cleanup_ast would
# delete AST_FILE on subshell exit, breaking the parent's AST state.
# Cleanup happens in init_ast() → cleanup_ast() before each yaml_parse.

# Only run main if script is executed directly (not sourced)
if [ -n "${1:-}" ] && [ "${1:-}" != "-" ] && [ "${BASH_SOURCE[0]}" = "${0}" ]; then
    case "$1" in
        parse)
            yaml_parse "$2"
            echo "✓ Parsed $2 ($(get_next_node_id) nodes)"
            ;;
        query)
            yaml_parse "$2"
            yaml_query "$3"
            ;;
        set)
            yaml_parse "$2"
            yaml_set "$3" "$4"
            yaml_write "$2"
            echo "✓ Updated $2"
            ;;
        debug)
            yaml_parse "$2"
            echo "AST Contents:"
            cat "$AST_FILE"
            ;;
        *)
            echo "Usage: $0 {parse|query|set|debug} file.yaml [path] [value]"
            echo ""
            echo "Examples:"
            echo "  $0 parse file.yaml"
            echo "  $0 query file.yaml .name"
            echo "  $0 query file.yaml .tags[0]"
            echo "  $0 set file.yaml .version 2.0.0"
            echo "  $0 debug file.yaml"
            exit 1
            ;;
    esac
fi
