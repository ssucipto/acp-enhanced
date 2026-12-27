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
#
# What the tree does not hold is kept beside it, by node id, so that yaml_write can put
# it back: _YPRE (comments and blank lines above), _YTAIL (comment on the same line),
# _YPOST (further lines of a value; _YORIG is the value they belong to), _YFLOW ("{}")
# and _YEND (what follows the last node). Their indentation is relative to the node.

_yaml_load() {
    local _v="" _l
    [ "$_YMEM" = 0 ] || return 0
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

_yaml_forget_extras() { _YPRE=(); _YTAIL=(); _YPOST=(); _YORIG=(); _YFLOW=(); _YEND=""; }

# ============================================================================
# GLOBAL STATE
# ============================================================================

# Prevent variable reset on re-sourcing
if [ -z "${YAML_PARSER_LOADED:-}" ]; then
    YAML_PARSER_LOADED=1
    AST_FILE=""
    AST_ROOT_ID=0
    YAML_CURRENT_FILE=""
    AST_OWNER=0
    _YR=(); _YR_FILE=""; _YR_VERSION=""
    _YMEM=0   # 1: the tree is only in memory, see _yaml_open
    _YDASH=""
    _yaml_forget_extras
fi

# ============================================================================
# UTILITY FUNCTIONS
# ============================================================================

init_ast() {
    cleanup_ast  # remove any prior temp file before creating a new one
    AST_FILE=$(mktemp "${TMPDIR:-/tmp}/acp-ast.XXXXXX")
    AST_OWNER=$BASH_SUBSHELL
    _YMEM=0
    echo "0|map||root|-1|" > "$AST_FILE"
    AST_ROOT_ID=0
    _YR=("0|map||root|-1|"); _YR_FILE="$AST_FILE"; _YR_VERSION=""
    # Do NOT set an EXIT trap here: it would replace the calling script's own.
}

# A subshell inherits AST_FILE but must leave it: the parent still uses it.
cleanup_ast() {
    [ "$AST_OWNER" = "$BASH_SUBSHELL" ] || return 0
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

# Quote free text that would not survive as a plain scalar: " #" starts a comment,
# ": " a mapping, and some first characters have a meaning of their own.
# Usage: safe=$(yaml_text "Fix #12: login")     yaml_plain "$safe" reverses it
yaml_text() {
    local text="${1//$'\n'/ }" quote="'"   # Bash 3.2 would keep the backslash of \'
    case "$text" in
        *[[:space:]]\#*|\#*|\"*|\'*|\[*|\{*|-\ *|*:\ *|*:|\&*|\**|!*|%*|@*|\`*|\|*|\>*|\?\ *) printf '"%s"\n' "${text//\"/$quote}" ;;
        *) printf '%s\n' "$text" ;;
    esac
}

yaml_plain() {
    local text="$1"
    case "$text" in
        \"*\") text="${text#?}"; text="${text%?}" ;;
        \'*\') text="${text#?}"; text="${text%?}"; text="${text//$_YAML_QUOTE$_YAML_QUOTE/$_YAML_QUOTE}" ;;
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
_YAML_TAB=$'\t'
_YAML_QUOTE="'"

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

# Is a quoted value still open at the end of the line? Usage: _yaml_quote_open "text" '"' 0|1
# The last argument says whether the text starts inside the quotes.
_yaml_quote_open() {
    local text="$1" rest
    if [ "$2" = '"' ]; then text="${text//\\\\/}"; text="${text//\\\"/}"; fi
    rest="${text//[!$2]/}"
    [ $(( (${#rest} + $3) % 2 )) -eq 1 ]
}

# Remember the comments and blank lines in "above" as belonging to node $1, indented by $2.
# Uses the variables of yaml_parse.
_yaml_keep_above() {
    local text="" l pad
    while IFS= read -r l; do
        pad="${l%%[! ]*}"
        if [ "${#pad}" -gt "$2" ]; then l="${l:$2}"; else l="${l:${#pad}}"; fi
        text="$text$l"$'\n'
    done <<< "${above%$'\n'}"
    _YPRE[$1]="$text"
    above=""
}

# Usage: yaml_parse file [memory]     "memory": read only, without a temporary file
yaml_parse() {
    local file="$1"
    
    if [ ! -f "$file" ]; then
        echo "Error: File not found: $file" >&2
        return 1
    fi
    
    cleanup_ast
    if [ "${2:-}" = memory ]; then
        AST_FILE=""; AST_OWNER=$BASH_SUBSHELL; AST_ROOT_ID=0; _YMEM=1
    else
        init_ast
    fi
    _yaml_forget_extras
    YAML_CURRENT_FILE="$file"
    
    # Open levels, innermost last: node ids and their indentation
    local parent_stack="0" indent_stack="-1"
    local current_parent=0 prev_indent=-1
    local last_key_node=-1          # a key without a value: a map or a list may follow
    local line trimmed indent tail is_item content column key value node n=1 _ekey
    local above="" gap=""           # comments and blank lines not yet given to a node
    # The value that may go on in the next lines: its node, indentation and kind
    local open=-1 open_indent=0 open_kind=""

    # Node n: its type, its "key|value|parent" and its children. Joined at the end.
    local -a types middles kids
    types=("map"); middles=("|root|-1"); kids=("")
    
    while IFS= read -r line || [ -n "$line" ]; do
        line="${line%$'\r'}"
        trimmed="${line%%[! ]*}"; indent=${#trimmed}; trimmed="${line:$indent}"

        # Further lines of a value
        if [ "$open" -ge 0 ]; then
            case "$trimmed" in *[![:space:]]*) ;; *) gap="$gap"$'\n'; continue ;; esac
            if [ "$indent" -le "$open_indent" ]; then open=-1
            elif [ "$open_kind" = plain ]; then
                case "$trimmed" in \#*|"- "*|-) open=-1 ;; esac
            fi
            if [ "$open" -ge 0 ]; then
                _YPOST[$open]="${_YPOST[$open]:-}$gap${line:$open_indent}"$'\n'; gap=""
                case "$open_kind" in
                    \"|\') _yaml_quote_open "$trimmed" "$open_kind" 1 || open=-1 ;;
                esac
                continue
            fi
            above="$gap"; gap=""
        fi

        case "$trimmed" in
            \#*) above="$above$line"$'\n'; continue ;;
            *[![:space:]]*) ;;
            *) above="$above"$'\n'; continue ;;
        esac

        # Inline comment (quote-aware, F2-09) and trailing spaces
        tail=""
        case "$trimmed" in
            *'#'*) _yaml_strip_comments "$trimmed"; _yaml_rtrim "$_YS"; tail="${trimmed#"$_YT"}"; trimmed="$_YT" ;;
            *[[:space:]]) _yaml_rtrim "$trimmed"; trimmed="$_YT" ;;
        esac

        case "$trimmed" in "- "*|-|"-$_YAML_TAB"*) is_item=1 ;; *) is_item=0 ;; esac

        # Close the levels that end here
        while [ "$prev_indent" -ge 0 ] && [ "$indent" -le "$prev_indent" ]; do
            # A list may have the same indentation as its key
            if [ "$is_item" -eq 1 ] && [ "$indent" -eq "$prev_indent" ]; then
                if [ "$last_key_node" -ge 0 ] || [ "${types[$current_parent]}" = array ]; then break; fi
            fi
            parent_stack="${parent_stack%,*}"; indent_stack="${indent_stack%,*}"
            current_parent="${parent_stack##*,}"; prev_indent="${indent_stack##*,}"
            last_key_node=-1
        done

        content="$trimmed"; column=$indent
        if [ "$is_item" -eq 1 ]; then
            if [ "$last_key_node" -ge 0 ]; then types[$last_key_node]="array"; last_key_node=-1; fi
            _yaml_ltrim "${trimmed#-}"; content="$_YT"
            column=$((indent + ${#trimmed} - ${#content}))
            # An item is a map if it is "key: value" or "key:"; a bare dash is followed by one
            case "$content" in
                \"*) case "$content" in *\":|*\":[[:space:]]*) ;; *) is_item=2 ;; esac ;;
                \'*) case "$content" in *\':|*\':[[:space:]]*) ;; *) is_item=2 ;; esac ;;
                ""|*:|*:[[:space:]]*) ;;
                *) is_item=2 ;;
            esac
            node=$n; n=$((n + 1))
            kids[$node]=""
            kids[$current_parent]="${kids[$current_parent]:+${kids[$current_parent]},}$node"
            [ -z "$above" ] || _yaml_keep_above "$node" "$indent"
            if [ "$is_item" -eq 2 ]; then
                _yaml_pct_encode "$content"
                types[$node]="scalar"; middles[$node]="|${_YE}|$current_parent"
                value="$content"; column=$indent
            else
                types[$node]="map"; middles[$node]="||$current_parent"
                parent_stack="$parent_stack,$node"; indent_stack="$indent_stack,$indent"
                current_parent="$node"; prev_indent="$indent"
                if [ -z "$content" ]; then
                    [ -z "$tail" ] || above="$tail"$'\n'
                    continue
                fi
            fi
        fi

        if [ "$is_item" -ne 2 ]; then
            case "$content" in
                *:*) ;;
                *) above="$above$line"$'\n'; continue ;;   # such as "---"
            esac
            _yaml_rtrim "${content%%:*}"; key="$_YT"
            _yaml_ltrim "${content#*:}"; value="$_YT"
            _yaml_pct_encode "$key"; _ekey="$_YE"
            node=$n; n=$((n + 1))
            kids[$node]=""
            kids[$current_parent]="${kids[$current_parent]:+${kids[$current_parent]},}$node"
            [ -z "$above" ] || _yaml_keep_above "$node" "$indent"
            case "$value" in
                "")
                    types[$node]="map"; middles[$node]="${_ekey}||$current_parent"
                    parent_stack="$parent_stack,$node"; indent_stack="$indent_stack,$column"
                    current_parent="$node"; prev_indent="$column"; last_key_node="$node"
                    ;;
                "[]") types[$node]="array"; middles[$node]="${_ekey}||$current_parent" ;;
                "{}") types[$node]="map"; middles[$node]="${_ekey}||$current_parent"; _YFLOW[$node]=1 ;;
                *)
                    _yaml_pct_encode "$value"
                    types[$node]="scalar"; middles[$node]="${_ekey}|${_YE}|$current_parent"
                    ;;
            esac
        fi

        [ -z "$tail" ] || _YTAIL[$node]="$tail"
        if [ "${types[$node]}" = scalar ]; then
            open=$node; open_indent=$column; open_kind=plain
            case "$value" in
                [\|\>]|[\|\>][-+0-9]|[\|\>][-+0-9][-+0-9]) open_kind=block ;;
                \"*|\'*)
                    open_kind="${value:0:1}"
                    _yaml_quote_open "$value" "$open_kind" 0 || open=-1
                    ;;
            esac
            _YORIG[$node]="$value"
        fi
    done < "$file"
    _YEND="$above$gap"

    local i
    _YR=()
    for ((i = 0; i < n; i++)); do
        # A dash with nothing after it is an empty value
        case "${types[$i]}|${middles[$i]}|${kids[$i]}" in
            "map|||"*"|") if [ "${types[${middles[$i]##*|}]}" = array ]; then types[$i]="scalar"; fi ;;
        esac
        _YR[$i]="${i}|${types[$i]}|${middles[$i]}|${kids[$i]}"
    done
    if [ "$_YMEM" = 0 ]; then printf '%s\n' "${_YR[@]}" > "$AST_FILE"; fi
    return 0
}

# Is a tree loaded? Changes also need the temporary file: pass "change".
_yaml_ready() {
    if [ "$_YMEM" = 1 ]; then
        [ "${1:-}" = change ] || return 0
        local records=("${_YR[@]}")
        init_ast
        _YR=("${records[@]}")
        printf '%s\n' "${_YR[@]}" > "$AST_FILE"
        return 0
    fi
    if [ -n "$AST_FILE" ] && [ -f "$AST_FILE" ]; then return 0; fi
    echo "Error: No AST loaded. Call yaml_parse first." >&2
    return 1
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

# Print a value; the lines of a longer one are joined, except those of a "|" text.
# Prints a value as it is written, with its quotes. YAML_PLAIN=1 before yaml_get or
# yaml_query removes them: name=$(YAML_PLAIN=1 yaml_get package.yaml name)
_yaml_print_value() {
    local id="$1" text line first="" joint=" "
    _yaml_split_node "${_YR[$((id))]:-}"
    _yaml_pct_decode "$_YN_VALUE"; text="$_YD"
    if [ -n "${_YPOST[$id]:-}" ] && [ "$text" = "${_YORIG[$id]:-}" ]; then
        case "$text" in
            [\|\>]*) case "$text" in \|*) joint=$'\n' ;; esac; text="" ;;
        esac
        while IFS= read -r line; do
            if [ -z "$first" ]; then first="${line%%[! ]*}"; fi
            if [ "$joint" = " " ]; then _yaml_ltrim "$line"; _yaml_rtrim "$_YT"; line="$_YT"; else line="${line#"$first"}"; fi
            text="${text:+$text$joint}$line"
        done <<< "${_YPOST[$id]%$'\n'}"
    fi
    if [ -n "${YAML_PLAIN:-}" ]; then yaml_plain "$text"; return 0; fi
    printf '%s\n' "$text"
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
    _yaml_ready || return 1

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
                    _yaml_pct_decode "$_YN_VALUE"
                    if [ -n "${YAML_PLAIN:-}" ]; then yaml_plain "$_YD"; else printf '%s\n' "$_YD"; fi
                else
                    _yaml_pct_decode "$_YN_KEY"; printf '%s:\n' "$_YD"
                fi
            done
            ;;
        *) _yaml_print_value "$_YC" ;;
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

    _yaml_ready change || return 1

    _yaml_load
    local rest="${1#.}" segment index current_node="$AST_ROOT_ID"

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
        if [ -n "$rest" ]; then
            _yaml_split_node "${_YR[$((current_node))]}"
            case "$_YN_TYPE|$_YN_VALUE" in
                scalar\||scalar\|null|scalar\|~) _yaml_put_node "$current_node" "${_YN_ID}|map|${_YN_KEY}||${_YN_PARENT}|" ;;
                scalar\|*)
                    echo "Error: Cannot set $1: '$segment' already has the value '$_YN_VALUE'" >&2
                    return 1
                    ;;
            esac
        fi
    done

    # Update existing node value
    _yaml_split_node "${_YR[$((current_node))]}"
    if [ "$new_value" = "[]" ]; then
        # Convert node to array type and clear children
        _yaml_put_node "$current_node" "${_YN_ID}|array|${_YN_KEY}||${_YN_PARENT}|"
    elif [ "$new_value" = "{}" ]; then
        _yaml_put_node "$current_node" "${_YN_ID}|map|${_YN_KEY}||${_YN_PARENT}|"
    elif [ -n "$_YN_CHILDREN" ]; then
        echo "Error: Cannot set $1: it holds other values" >&2
        return 1
    else
        _yaml_pct_encode "$new_value"
        _yaml_put_node "$current_node" "${_YN_ID}|scalar|${_YN_KEY}|${_YE}|${_YN_PARENT}|"
    fi
}

yaml_write() {
    local output_file="$1"
    
    _yaml_ready || return 1
    
    _yaml_load
    {
        serialize_node "$AST_ROOT_ID" 0
        printf '%s' "$_YEND"
    } > "$output_file"
}

# Print one line of the file. The first line of a map in a list starts with a dash.
_yaml_line() {   # indent text
    printf '%s%s\n' "${_YDASH:-$1}" "$2"
    _YDASH=""
}

_yaml_kept_lines() {   # indent text
    local l
    [ -n "$2" ] || return 0
    while IFS= read -r l; do printf '%s\n' "${l:+$1$l}"; done <<< "${2%$'\n'}"
}

# Usage: serialize_node "node_id" "indent_level"
serialize_node() {
    local id="$1" level="$2" indent="" i key value children tail type
    _yaml_split_node "${_YR[$((id))]:-}"
    type="$_YN_TYPE"; children="$_YN_CHILDREN"
    _yaml_pct_decode "$_YN_KEY"; key="$_YD"
    _yaml_pct_decode "$_YN_VALUE"; value="$_YD"
    for ((i = 0; i < level; i++)); do indent="$indent  "; done
    tail="${_YTAIL[$id]:-}"
    _yaml_kept_lines "$indent" "${_YPRE[$id]:-}"

    case "$type" in
        scalar)
            if [ -n "$key" ]; then
                _yaml_line "$indent" "$key: $value$tail"
            else
                _yaml_line "$indent" "-  $value$tail"
            fi
            if [ "$value" = "${_YORIG[$id]:-}" ]; then _yaml_kept_lines "$indent" "${_YPOST[$id]:-}"; fi
            return 0
            ;;
        array)
            # An empty array needs its [], or it would be read back as a map
            if [ -z "$children" ]; then _yaml_line "$indent" "$key: []$tail"; return 0; fi
            _yaml_line "$indent" "$key:$tail"
            ;;
        map)
            if [ -n "$key" ]; then
                if [ -z "$children" ] && [ -n "${_YFLOW[$id]:-}" ]; then tail=" {}$tail"; fi
                _yaml_line "$indent" "$key:$tail"
            elif [ "$id" -ne 0 ]; then
                _YDASH="$indent- "
            fi
            ;;
    esac

    if [ "$id" -ne 0 ]; then level=$((level + 1)); fi
    while [ -n "$children" ]; do
        i="${children%%,*}"
        case "$children" in *,*) children="${children#*,}" ;; *) children="" ;; esac
        serialize_node "$i" "$level"
    done
    _YDASH=""
}

# ============================================================================
# BACKWARD COMPATIBILITY
# ============================================================================

# _ast_valid: returns 0 if AST is loaded and the temp file still exists
_ast_valid() {
    [ "$_YMEM" = 1 ] || { [ -n "$AST_FILE" ] && [ -f "$AST_FILE" ]; }
}

# Load a file unless it is loaded already. In $(...) the tree ends with the subshell,
# so it stays in memory and leaves no temporary file.
_yaml_open() {
    if [ "$YAML_CURRENT_FILE" = "$1" ] && _ast_valid; then return 0; fi
    if [ "$BASH_SUBSHELL" -gt 0 ]; then yaml_parse "$1" memory; else yaml_parse "$1"; fi
}

yaml_get() {
    local file="$1"
    local key="$2"
    
    _yaml_open "$file" || return 1
    
    yaml_query ".$key"
}

yaml_get_nested() {
    local file="$1"
    local path="$2"
    
    _yaml_open "$file" || return 1
    
    yaml_query ".$path"
}

# Check if key exists (checks if node exists, not if it has a value)
yaml_has_key() {
    local file="$1"
    local key="$2"
    
    _yaml_open "$file" || return 1
    
    _yaml_find "$key"
}

# Get array count (for object arrays)
# Usage: yaml_get_array file.yaml "contents.commands"
# Returns: count of array elements
yaml_get_array() {
    local file="$1"
    local path="$2"
    
    _yaml_open "$file" || return 1
    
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
    _yaml_ready change || return 1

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
    
    _yaml_ready change || return 1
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
    _yaml_ready change || return 1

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
    _yaml_ready change || return 1

    _yaml_new_node "scalar" "$2" "$3" "$1"
    local field_node="$_YC"
    add_child "$1" "$field_node"
    echo "$field_node"
}

# ============================================================================
# MAIN
# ============================================================================

# No EXIT trap here: it would replace the one of the script that sources this file.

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
