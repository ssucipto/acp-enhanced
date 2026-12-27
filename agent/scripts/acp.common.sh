#!/usr/bin/env bash
# Common utilities for ACP scripts

# Portable in-place sed (works on both GNU and BSD/macOS sed)
# Usage: _sed_i "expression" "file"
_sed_i() {
    if [ "$(uname)" = "Darwin" ]; then
        sed -i '' "$@"
    else
        sed -i "$@"
    fi
}

# Initialize colors using tput (more reliable than ANSI codes)
init_colors() {
    if command -v tput >/dev/null 2>&1 && [ -t 1 ]; then
        RED=$(tput setaf 1)
        GREEN=$(tput setaf 2)
        YELLOW=$(tput setaf 3)
        BLUE=$(tput setaf 4)
        BOLD=$(tput bold)
        DIM=$(tput dim)
        NC=$(tput sgr0)
    else
        RED=''
        GREEN=''
        YELLOW=''
        BLUE=''
        BOLD=''
        DIM=''
        NC=''
    fi
}

# Calculate file checksum (SHA-256)
# Usage: calculate_checksum "path/to/file"
# Returns: checksum string (without "sha256:" prefix)
calculate_checksum() {
    local file="$1"
    if [ ! -f "$file" ]; then
        echo "Error: File not found: $file" >&2
        return 1
    fi
    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum "$file" 2>/dev/null | cut -d' ' -f1
    elif command -v shasum >/dev/null 2>&1; then
        shasum -a 256 "$file" 2>/dev/null | cut -d' ' -f1
    else
        echo "unknown"
    fi
}

# Get current timestamp in ISO 8601 format (UTC)
# Usage: timestamp=$(get_timestamp)
# Returns: YYYY-MM-DDTHH:MM:SSZ
get_timestamp() {
    date -u +"%Y-%m-%dT%H:%M:%SZ"
}

# Validate URL format
# Usage: if validate_url "$url"; then ...
# Returns: 0 if valid, 1 if invalid
validate_url() {
    local url="$1"
    case "$url" in
        http://*|https://*)
            return 0
            ;;
        *)
            return 1
            ;;
    esac
}

# Get script directory (portable way)
# Usage: script_dir=$(get_script_dir)
get_script_dir() {
    # Get the directory of the calling script
    dirname "$0"
}

# Source YAML parser
# Usage: source_yaml_parser
source_yaml_parser() {
    # Check if already loaded (don't re-source to preserve AST_FILE)
    if [ -n "${YAML_PARSER_LOADED:-}" ]; then
        return 0
    fi
    
    # Try to find acp.yaml-parser.sh in multiple locations
    local parser_locations=(
        "$(dirname "${BASH_SOURCE[0]}")/acp.yaml-parser.sh"
        "agent/scripts/acp.yaml-parser.sh"
        "./agent/scripts/acp.yaml-parser.sh"
        "../agent/scripts/acp.yaml-parser.sh"
    )
    
    for parser_path in "${parser_locations[@]}"; do
        if [ -f "$parser_path" ]; then
            . "$parser_path"
            return 0
        fi
    done
    
    echo "${RED}Error: acp.yaml-parser.sh not found${NC}" >&2
    return 1
}

# ACP reads its own data files with awk and sed, which take the CR of a Windows line
# ending as part of the value. Usage: acp_use_lf file...
acp_use_lf() {
    local file text
    for file in "$@"; do
        # Counted with tr: grep in Git Bash does not reliably find a carriage return
        [ -f "$file" ] && [ "$(tr -dc '\r' < "$file" | wc -c)" -gt 0 ] || continue
        text="$(tr -d '\r' < "$file")" && printf '%s\n' "$text" > "$file" || {
            echo "Error: $file has Windows line endings and cannot be rewritten" >&2
            return 1
        }
    done
}

# The version in package.yaml, without quotes. Usage: acp_package_yaml_version file
acp_package_yaml_version() {
    awk '/^version:/ { gsub(/["\047\r]/, "", $2); print $2; exit }' "$1"
}

# Initialize manifest file if it doesn't exist
# Usage: init_manifest
init_manifest() {
    if [ ! -f "agent/manifest.yaml" ]; then
        mkdir -p agent
        cat > agent/manifest.yaml << 'EOF'
# ACP Package Manifest
# Tracks installed packages and their versions

packages: {}

manifest_version: 1.0.0
last_updated: null
EOF
        echo "${GREEN}✓${NC} Created agent/manifest.yaml"
    fi
}

# Validate manifest structure
# Usage: if validate_manifest; then ...
# Returns: 0 if valid, 1 if invalid
validate_manifest() {
    local manifest="agent/manifest.yaml"
    
    if [ ! -f "$manifest" ]; then
        echo "${RED}Error: Manifest not found${NC}" >&2
        return 1
    fi
    
    # Source YAML parser if not already loaded
    if ! command -v yaml_get >/dev/null 2>&1; then
        source_yaml_parser || return 1
    fi
    
    # Check required fields
    local manifest_version
    manifest_version=$(yaml_get "$manifest" "manifest_version" 2>/dev/null)
    
    if [ -z "$manifest_version" ] || [ "$manifest_version" = "null" ]; then
        echo "${RED}Error: manifest_version missing${NC}" >&2
        return 1
    fi
    
    echo "${GREEN}✓${NC} Manifest valid"
    return 0
}

# Update manifest last_updated timestamp
# Usage: update_manifest_timestamp
update_manifest_timestamp() {
    local manifest="agent/manifest.yaml"
    local timestamp
    timestamp=$(get_timestamp)
    
    # Update timestamp using sed
    _sed_i "s/^last_updated: .*/last_updated: $timestamp/" "$manifest"
}

# Check if package exists in manifest
# Usage: if package_exists "package-name" ["manifest-path"]; then ...
# Returns: 0 if exists, 1 if not
package_exists() {
    local package_name="$1"
    local manifest="${2:-agent/manifest.yaml}"
    
    # Source YAML parser if not already loaded
    if ! command -v yaml_has_key >/dev/null 2>&1; then
        source_yaml_parser || return 1
    fi
    
    yaml_has_key "$manifest" "packages.${package_name}.source"
}

# ============================================================================
# Global Manifest Functions
# ============================================================================

# Get global manifest path
# Usage: manifest_path=$(get_global_manifest_path)
# Returns: Path to global manifest
get_global_manifest_path() {
    echo "$HOME/.acp/agent/manifest.yaml"
}

# Global manifest path, migrating the legacy ~/.acp/manifest.yaml once.
# Usage: manifest_path=$(acp_resolve_global_manifest)
acp_resolve_global_manifest() {
    local current legacy
    current="$(get_global_manifest_path)"
    legacy="$HOME/.acp/manifest.yaml"
    if [ ! -f "$current" ] && [ -f "$legacy" ]; then
        mkdir -p "$(dirname "$current")"
        cp "$legacy" "$current"
        echo "Note: migrated ${legacy} to ${current}" >&2
    fi
    echo "$current"
}

# Work in ~/.acp from here on. The functions below read and write "agent/..." in the current folder,
# so without this a --global command would change the project it was started in.
# Usage: acp_enter_global || exit 1
acp_enter_global() {
    cd "$HOME/.acp" 2>/dev/null || { echo "${RED}Error: cannot open ~/.acp${NC}" >&2; return 1; }
}

# Check if global manifest exists
# Usage: if global_manifest_exists; then ...
# Returns: 0 if exists, 1 if not
global_manifest_exists() {
    local manifest_path
    manifest_path=$(get_global_manifest_path)
    [ -f "$manifest_path" ]
}

# Initialize global manifest if it doesn't exist
# Usage: init_global_manifest
init_global_manifest() {
    local manifest_path
    manifest_path=$(get_global_manifest_path)
    
    if [ -f "$manifest_path" ]; then
        return 0
    fi
    
    # Create ~/.acp directory if needed
    mkdir -p "$HOME/.acp/projects"
    
    # Create manifest
    local timestamp
    timestamp=$(get_timestamp)
    
    cat > "$manifest_path" << EOF
# Global ACP Package Manifest
# This file tracks all globally installed ACP packages

version: 1.0.0
updated: $timestamp

packages: {}
EOF
    
    success "Initialized global manifest at $manifest_path"
}

# Read global manifest (returns full content)
# Usage: content=$(read_global_manifest)
read_global_manifest() {
    local manifest_path
    manifest_path=$(get_global_manifest_path)
    
    if [ ! -f "$manifest_path" ]; then
        echo "Error: Global manifest not found at $manifest_path" >&2
        return 1
    fi
    
    cat "$manifest_path"
}

# Update global manifest timestamp
# Usage: update_global_manifest_timestamp
update_global_manifest_timestamp() {
    local manifest_path
    manifest_path=$(get_global_manifest_path)
    
    if [ ! -f "$manifest_path" ]; then
        echo "Error: Global manifest not found" >&2
        return 1
    fi
    
    # Update timestamp using sed
    local timestamp
    timestamp=$(get_timestamp)
    _sed_i "s/^updated: .*/updated: $timestamp/" "$manifest_path"
}

# Check if package exists in global manifest
# Usage: if global_package_exists "package-name"; then ...
# Returns: 0 if exists, 1 if not
global_package_exists() {
    local package_name="$1"
    local manifest_path
    manifest_path=$(get_global_manifest_path)
    
    if [ ! -f "$manifest_path" ]; then
        return 1
    fi
    
    # Check if package exists in manifest
    grep -q "^  $package_name:" "$manifest_path"
}

# Get global package location
# Usage: location=$(get_global_package_location "package-name")
# Returns: Package installation path
get_global_package_location() {
    local package_name="$1"
    local manifest_path
    manifest_path=$(get_global_manifest_path)
    
    if [ ! -f "$manifest_path" ]; then
        return 1
    fi
    
    # Extract location using awk
    awk -v pkg="$package_name" '
        $0 ~ "^  " pkg ":" { in_package=1; next }
        in_package && /^    location:/ { print $2; exit }
        /^  [a-z]/ && in_package { exit }
    ' "$manifest_path"
}

# Initialize global ACP infrastructure if it doesn't exist
# This function is idempotent - safe to call multiple times
# Usage: init_global_acp
# Returns: 0 on success, 1 on failure
init_global_acp() {
    local global_dir="$HOME/.acp"
    
    # Check if already initialized
    if [ -d "$global_dir/agent" ] && [ -f "$global_dir/AGENT.md" ]; then
        return 0  # Already initialized, nothing to do
    fi
    
    echo "${BLUE}Initializing global ACP infrastructure at ~/.acp/...${NC}"
    echo ""
    
    # Create ~/.acp directory
    mkdir -p "$global_dir"

    # Create .gitignore for global ACP directory
    if [ ! -f "$global_dir/.gitignore" ]; then
        cat > "$global_dir/.gitignore" << 'GITIGNORE'
# Project repos have their own git
projects/

# Claude Code session data
.claude/

# Common noise
*.log
node_modules/
GITIGNORE
    fi

    # Get the directory where this script is located
    local script_dir
    script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    
    # Run standard ACP installation in ~/.acp/
    # This installs all templates, scripts, and schemas
    if [ -f "$script_dir/acp.install.sh" ]; then
        # Use local install script
        (
            cd "$global_dir" || exit 1
            bash "$script_dir/acp.install.sh"
        ) || {
            echo "${RED}Error: Failed to initialize global ACP infrastructure${NC}" >&2
            return 1
        }
    else
        # Fallback: Download from repository
        (
            cd "$global_dir" || exit 1
            curl -fsSL https://raw.githubusercontent.com/ssucipto/acp-enhanced/mainline/agent/scripts/acp.install.sh | bash
        ) || {
            echo "${RED}Error: Failed to initialize global ACP infrastructure${NC}" >&2
            return 1
        }
    fi
    
    # Create additional global directories
    mkdir -p "$global_dir/projects"
    
    # Initialize global manifest if it doesn't exist
    if [ ! -f "$global_dir/agent/manifest.yaml" ]; then
        init_global_manifest
    fi
    
    # Initialize projects registry
    if [ ! -f "$HOME/.acp/projects.yaml" ]; then
        init_projects_registry
        echo "${GREEN}✓${NC} Initialized projects registry"
    fi
    
    # Append global installation notes to AGENT.md
    if [ -f "$global_dir/AGENT.md" ] && ! grep -q "## Global Installation" "$global_dir/AGENT.md"; then
        cat >> "$global_dir/AGENT.md" << 'EOF'

---

## Global Installation

This is a global ACP installation located at `~/.acp/`.

### Purpose

This installation provides:
- **Global packages** in `~/.acp/agent/` - Packages installed with `/acp-package-install --global`
- **Project workspace** in `~/.acp/projects/` - Optional location for package development
- **Global manifest** in `~/.acp/agent/manifest.yaml` - Tracks globally installed packages
- **Templates and scripts** in `~/.acp/agent/` - All ACP templates and utilities

### Usage

**Install packages globally**:
```bash
/acp-package-install --global https://github.com/user/acp-package.git
```

**Create packages**:
```bash
cd ~/.acp/projects
/acp-package-create
```

**List global packages**:
```bash
/acp-package-list --global
```

### Discovery

Agents can discover globally installed packages by reading `~/.acp/agent/manifest.yaml`. Local packages always take precedence over global packages.
EOF
    fi
    
    echo ""
    echo "${GREEN}✓ Global ACP infrastructure initialized${NC}"
    echo ""
    echo "Location: $global_dir"
    echo "Templates: $global_dir/agent/"
    echo "Projects: $global_dir/projects/"
    echo ""
}

# Print error message and exit
# Usage: die "Error message"
die() {
    echo "${RED}Error: $1${NC}" >&2
    exit 1
}

# Print warning message
# Usage: warn "Warning message"
warn() {
    echo "${YELLOW}Warning: $1${NC}" >&2
}

# Print success message
# Usage: success "Success message"
success() {
    echo "${GREEN}✓${NC} $1"
}

# Print info message
# Usage: info "Info message"
info() {
    echo "${BLUE}ℹ${NC} $1"
}

# Remove deprecated script files (from versions < 2.0.0)
# Usage: cleanup_deprecated_scripts
cleanup_deprecated_scripts() {
    local deprecated_scripts=(
        "check-for-updates.sh"
        "common.sh"
        "install.sh"
        "package-install.sh"
        "uninstall.sh"
        "update.sh"
        "version.sh"
        "yaml.sh"
    )
    
    local removed_count=0
    for script in "${deprecated_scripts[@]}"; do
        if [ -f "agent/scripts/$script" ]; then
            # These names are common, so the file may be the project's own.
            acp_back_up "agent/scripts/$script"
            rm "agent/scripts/$script"
            warn "Removed deprecated script: $script (saved in $ACP_BACKUP_DIR/)"
            removed_count=$((removed_count + 1))
        fi
    done
    
    if [ $removed_count -gt 0 ]; then
        success "Cleaned up $removed_count deprecated script(s)"
    fi
}

# Parse package.yaml from repository
# Usage: parse_package_metadata "repo_dir"
# Sets global variables: PACKAGE_NAME, PACKAGE_VERSION, PACKAGE_DESCRIPTION
parse_package_metadata() {
    local repo_dir="$1"
    local package_yaml="${repo_dir}/package.yaml"
    
    if [ ! -f "$package_yaml" ]; then
        warn "package.yaml not found in repository"
        PACKAGE_NAME="unknown"
        PACKAGE_VERSION="0.0.0"
        PACKAGE_DESCRIPTION="No description"
        return 1
    fi
    
    # Source YAML parser if not already loaded
    if ! command -v yaml_get >/dev/null 2>&1; then
        source_yaml_parser || return 1
    fi
    
    # Extract metadata
    PACKAGE_NAME=$(yaml_plain "$(yaml_get "$package_yaml" "name" 2>/dev/null || echo "unknown")")
    PACKAGE_VERSION=$(yaml_plain "$(yaml_get "$package_yaml" "version" 2>/dev/null || echo "0.0.0")")
    PACKAGE_DESCRIPTION=$(YAML_PLAIN=1 yaml_get "$package_yaml" "description" 2>/dev/null || echo "No description")
    
    info "Package: $PACKAGE_NAME"
    info "Version: $PACKAGE_VERSION"
    info "Description: $PACKAGE_DESCRIPTION"
    
    return 0
}

# Get file version from package.yaml
# Usage: get_file_version "package.yaml" "patterns" "filename.md"
# Returns: version string or "0.0.0" if not found
get_file_version() {
    local package_yaml="$1"
    local file_type="$2"
    local file_name="$3"
    
    if [ ! -f "$package_yaml" ]; then
        echo "0.0.0"
        return 0
    fi
    
    # Use awk to parse YAML array (acp.yaml.sh doesn't support array queries)
    local version
    version=$(awk -v type="$file_type" -v name="$file_name" '
        BEGIN { in_section=0; in_item=0 }
        { gsub(/["\047\r]/, "") }
        /^  [a-z_]+:/ { in_section=0 }
        $0 ~ "^  " type ":" { in_section=1; next }
        in_section && /^    - name:/ {
            if ($3 == name) { in_item=1 }
            else { in_item=0 }
            next
        }
        in_section && in_item && /^      version:/ {
            print $2
            exit
        }
    ' "$package_yaml")
    
    if [ -z "$version" ]; then
        echo "0.0.0"
    else
        echo "$version"
    fi
    
    return 0
}

# Add package to manifest
# Usage: add_package_to_manifest "package_name" "source_url" "version" "commit_hash"
add_package_to_manifest() {
    local package_name="$1"
    local source_url="$2"
    local package_version="$3"
    local commit_hash="$4"
    local timestamp
    timestamp=$(get_timestamp)
    
    local manifest="agent/manifest.yaml"
    
    # Add package metadata using direct YAML appending (new parser doesn't support yaml_set for new keys)
    # Check if package already exists
    if grep -q "^  ${package_name}:" "$manifest" 2>/dev/null; then
        # Update existing package
        _sed_i "/^  ${package_name}:/,/^  [a-z]/ {
            s|source: .*|source: $source_url|
            s|package_version: .*|package_version: $package_version|
            s|commit: .*|commit: $commit_hash|
            s|updated_at: .*|updated_at: $timestamp|
        }" "$manifest"
    else
        # Add new package entry
        # Find the packages: line and append after it
        awk -v pkg="$package_name" -v src="$source_url" -v ver="$package_version" -v commit="$commit_hash" -v ts="$timestamp" '
            /^packages:/ {
                if ($2 == "{}") {
                    # Empty packages - replace {} with just "packages:"
                    print "packages:"
                } else {
                    print
                }
                print "  " pkg ":"
                print "    source: " src
                print "    package_version: " ver
                print "    commit: " commit
                print "    installed_at: " ts
                print "    updated_at: " ts
                print "    files:"
                print "      patterns: []"
                print "      commands: []"
                print "      designs: []"
                print "      scripts: []"
                print "      files: []"
                print "      indices: []"
                next
            }
            { print }
        ' "$manifest" > "$manifest.tmp" && mv "$manifest.tmp" "$manifest"
    fi
    
    # Update manifest timestamp
    update_manifest_timestamp
    
    success "Added package $package_name to manifest"
}

# Add file to manifest
# Usage: add_file_to_manifest "package_name" "file_type" "filename" "version" "file_path"
# file_type: patterns, commands, designs
add_file_to_manifest() {
    local package_name="$1"
    local file_type="$2"
    local filename="$3"
    local file_version="$4"
    local file_path="$5"
    local package_yaml_path="$6"  # Optional: path to package.yaml for experimental checking
    local timestamp
    timestamp=$(get_timestamp)
    
    local manifest="agent/manifest.yaml"
    
    # Calculate checksum
    local checksum
    checksum=$(calculate_checksum "$file_path")
    
    if [ $? -ne 0 ]; then
        warn "Failed to calculate checksum for $filename"
        checksum="unknown"
    fi
    
    # Check if experimental (if package.yaml provided)
    local is_experimental=""
    if [ -n "$package_yaml_path" ] && [ -f "$package_yaml_path" ]; then
        if acp_is_experimental_file "$package_yaml_path" "$file_type" "$filename"; then is_experimental=true; fi
    fi
    
    # Source YAML parser
    if ! command -v yaml_parse >/dev/null 2>&1; then
        source_yaml_parser || return 1
    fi
    
    # Convert empty arrays [] to proper format first (workaround for parser limitation)
    _sed_i "s/^      ${file_type}: \\[\\]$/      ${file_type}:/" "$manifest"
    
    # Parse manifest
    yaml_parse "$manifest"
    
    # Append object to array
    local obj_node
    obj_node=$(yaml_array_append_object ".packages.${package_name}.files.${file_type}")
    
    # Set object fields
    yaml_object_set "$obj_node" "name" "$filename" >/dev/null
    yaml_object_set "$obj_node" "version" "$file_version" >/dev/null
    yaml_object_set "$obj_node" "installed_at" "$timestamp" >/dev/null
    yaml_object_set "$obj_node" "modified" "false" >/dev/null
    yaml_object_set "$obj_node" "checksum" "sha256:$checksum" >/dev/null
    
    # Add experimental field if marked
    if [ -n "$is_experimental" ]; then
        yaml_object_set "$obj_node" "experimental" "true" >/dev/null
    fi
    
    # Write back
    yaml_write "$manifest"
    
    return 0
}

# Get package commit hash from git repository
# Usage: get_commit_hash "repo_dir"
# Returns: commit hash
get_commit_hash() {
    local repo_dir="$1"
    
    if [ ! -d "$repo_dir/.git" ]; then
        echo "unknown"
        return 0
    fi
    
    (cd "$repo_dir" && git rev-parse HEAD 2>/dev/null) || echo "unknown"
}

# Compare semantic versions
# Usage: compare_versions "1.2.3" "1.3.0"
# Returns: "newer" if remote > current, "same" if equal, "older" if remote < current
compare_versions() {
    local current="$1"
    local remote="$2"
    
    if [ "$current" = "$remote" ]; then
        echo "same"
        return 0
    fi
    
    # Use sort -V for version comparison
    local older
    older=$(printf '%s\n%s\n' "$current" "$remote" | sort -V | head -n1)
    
    if [ "$older" = "$current" ]; then
        echo "newer"
    else
        echo "older"
    fi
}

# Print the first X.Y.Z on stdin that follows the given prefix pattern.
_acp_semver_after() {
    sed -nE "s/^$1([0-9]+\.[0-9]+\.[0-9]+).*/\1/p" | head -n1
}

# Installed ACP version: manifest.yaml, then AGENTS.md, then legacy AGENT.md.
# Prints nothing when none of them has one. Usage: acp_local_version [project_dir]
acp_local_version() {
    local dir="${1:-.}" version=""
    if [ -f "$dir/agent/manifest.yaml" ]; then
        version="$(awk '
            /^  acp-core:/ { on = 1; next }
            on && /^ ? ?[^ ]/ { exit }
            on && $1 == "package_version:" { print $2; exit }
        ' "$dir/agent/manifest.yaml" | tr -d "\"'\r" | _acp_semver_after '')"
    fi
    if [ -z "$version" ] && [ -f "$dir/AGENTS.md" ]; then
        version="$(_acp_semver_after '> v' < "$dir/AGENTS.md")"
    fi
    if [ -z "$version" ] && [ -f "$dir/AGENT.md" ]; then
        version="$(_acp_semver_after '\*\*Version\*\*: *' < "$dir/AGENT.md")"
    fi
    printf '%s' "$version"
}

# Check if file was modified locally
# Usage: is_file_modified "package_name" "file_type" "filename"
# Returns: 0 if modified, 1 if not modified
is_file_modified() {
    local package_name="$1"
    local file_type="$2"
    local file_name="$3"
    local manifest="agent/manifest.yaml"
    
    # Get stored checksum from manifest
    local stored_checksum
    stored_checksum=$(awk -v pkg="$package_name" -v type="$file_type" -v name="$file_name" '
        BEGIN { in_pkg=0; in_type=0; in_file=0 }
        $0 ~ "^  " pkg ":" { in_pkg=1; next }
        in_pkg && /^  [a-z]/ && !/^    / { in_pkg=0 }
        in_pkg && $0 ~ "^      " type ":" { in_type=1; next }
        in_type && /^      [a-z]/ && !/^        / { in_type=0 }
        in_type && /^        - name:/ {
            if ($3 == name) { in_file=1 }
            else { in_file=0 }
            next
        }
        in_file && /^          checksum:/ {
            gsub(/sha256:/, "", $2)
            print $2
            exit
        }
    ' "$manifest")
    
    if [ -z "$stored_checksum" ]; then
        warn "No checksum found in manifest for $file_type/$file_name"
        return 1
    fi
    
    # Calculate current checksum
    # Map manifest key to filesystem directory (they differ for some types)
    local file_dir="$file_type"
    case "$file_type" in
        indices) file_dir="index" ;;
        designs) file_dir="design" ;;
    esac
    local current_checksum
    current_checksum=$(calculate_checksum "agent/${file_dir}/${file_name}")
    
    if [ "$stored_checksum" != "$current_checksum" ]; then
        return 0  # Modified
    else
        return 1  # Not modified
    fi
}

# Update file entry in manifest
# Usage: update_file_in_manifest "package_name" "file_type" "filename" "new_version" "new_checksum"
update_file_in_manifest() {
    local package_name="$1"
    local file_type="$2"
    local file_name="$3"
    local new_version="$4"
    local new_checksum="$5"
    local timestamp
    timestamp=$(get_timestamp)
    
    local manifest="agent/manifest.yaml"
    
    # Update using awk to modify in place
    # This is complex with acp.yaml.sh, so we'll use a temp file approach
    local temp_file
    temp_file=$(mktemp)
    
    awk -v pkg="$package_name" -v type="$file_type" -v name="$file_name" \
        -v ver="$new_version" -v chk="sha256:$new_checksum" -v ts="$timestamp" '
        BEGIN { in_pkg=0; in_type=0; in_file=0 }
        $0 ~ "^  " pkg ":" { in_pkg=1; print; next }
        in_pkg && /^  [a-z]/ && !/^    / { in_pkg=0; print; next }
        in_pkg && $0 ~ "^      " type ":" { in_type=1; print; next }
        in_type && /^      [a-z]/ && !/^        / { in_type=0; print; next }
        in_type && /^        - name:/ {
            if ($3 == name) { in_file=1 }
            else { in_file=0 }
            print
            next
        }
        in_file && /^          version:/ {
            print "          version: " ver
            next
        }
        in_file && /^          checksum:/ {
            print "          checksum: " chk
            next
        }
        in_file && /^          modified:/ {
            print "          modified: false"
            next
        }
        { print }
    ' "$manifest" > "$temp_file"
    
    mv "$temp_file" "$manifest"
}

# ============================================================================
# Template File Manifest Functions
# ============================================================================

# Check if a template file was modified locally (uses target path, not agent/ path)
# Usage: is_template_file_modified "package_name" "filename" "target_path"
# Returns: 0 if modified, 1 if not modified
is_template_file_modified() {
    local package_name="$1"
    local file_name="$2"
    local target_path="$3"
    local manifest="agent/manifest.yaml"

    # Get stored checksum from manifest
    local stored_checksum
    stored_checksum=$(awk -v pkg="$package_name" -v name="$file_name" '
        BEGIN { in_pkg=0; in_files=0; in_file=0 }
        $0 ~ "^  " pkg ":" { in_pkg=1; next }
        in_pkg && /^  [a-z]/ && !/^    / { in_pkg=0 }
        in_pkg && /^      files:/ { in_files=1; next }
        in_files && /^      [a-z]/ && !/^        / { in_files=0 }
        in_files && /^        - name:/ {
            if ($3 == name) { in_file=1 }
            else { in_file=0 }
            next
        }
        in_file && /^          checksum:/ {
            gsub(/sha256:/, "", $2)
            print $2
            exit
        }
    ' "$manifest")

    if [ -z "$stored_checksum" ]; then
        warn "No checksum found in manifest for files/$file_name"
        return 1
    fi

    # Calculate current checksum from target path
    if [ ! -f "$target_path" ]; then
        warn "Target file not found: $target_path"
        return 0  # Missing = modified (deleted)
    fi

    local current_checksum
    current_checksum=$(calculate_checksum "$target_path")

    if [ "$stored_checksum" != "$current_checksum" ]; then
        return 0  # Modified
    else
        return 1  # Not modified
    fi
}

# Get target path for a template file from manifest
# Usage: target=$(get_template_file_target "package_name" "filename")
get_template_file_target() {
    local package_name="$1"
    local file_name="$2"
    local manifest="agent/manifest.yaml"

    awk -v pkg="$package_name" -v name="$file_name" '
        BEGIN { in_pkg=0; in_files=0; in_file=0 }
        $0 ~ "^  " pkg ":" { in_pkg=1; next }
        in_pkg && /^  [a-z]/ && !/^    / { in_pkg=0 }
        in_pkg && /^      files:/ { in_files=1; next }
        in_files && /^      [a-z]/ && !/^        / { in_files=0 }
        in_files && /^        - name:/ {
            if ($3 == name) { in_file=1 }
            else { in_file=0 }
            next
        }
        in_file && /^          target:/ {
            $1=""
            gsub(/^ +/, "")
            print
            exit
        }
    ' "$manifest"
}

# Get stored variable values for a template file from manifest
# Usage: vars=$(get_template_file_variables "package_name" "filename")
# Returns: KEY=VALUE lines (one per line)
get_template_file_variables() {
    local package_name="$1"
    local file_name="$2"
    local manifest="agent/manifest.yaml"

    awk -v pkg="$package_name" -v name="$file_name" '
        BEGIN { in_pkg=0; in_files=0; in_file=0; in_vars=0 }
        $0 ~ "^  " pkg ":" { in_pkg=1; next }
        in_pkg && /^  [a-z]/ && !/^    / { in_pkg=0 }
        in_pkg && /^      files:/ { in_files=1; next }
        in_files && /^      [a-z]/ && !/^        / { in_files=0 }
        in_files && /^        - name:/ {
            if ($3 == name) { in_file=1 }
            else { in_file=0; in_vars=0 }
            next
        }
        in_file && /^          variables:/ { in_vars=1; next }
        in_vars && /^            [A-Z]/ {
            key=$1
            gsub(/:$/, "", key)
            $1=""
            gsub(/^ +/, "")
            print key "=" $0
            next
        }
        in_vars && /^          [a-z]/ { in_vars=0 }
        in_vars && /^        -/ { in_vars=0; in_file=0 }
    ' "$manifest"
}

# Update template file entry in manifest
# Usage: update_template_file_in_manifest "package_name" "filename" "new_version" "new_checksum"
update_template_file_in_manifest() {
    local package_name="$1"
    local file_name="$2"
    local new_version="$3"
    local new_checksum="$4"
    local timestamp
    timestamp=$(get_timestamp)

    local manifest="agent/manifest.yaml"

    local temp_file
    temp_file=$(mktemp)

    awk -v pkg="$package_name" -v name="$file_name" \
        -v ver="$new_version" -v chk="sha256:$new_checksum" -v ts="$timestamp" '
        BEGIN { in_pkg=0; in_files=0; in_file=0 }
        $0 ~ "^  " pkg ":" { in_pkg=1; print; next }
        in_pkg && /^  [a-z]/ && !/^    / { in_pkg=0; print; next }
        in_pkg && /^      files:/ { in_files=1; print; next }
        in_files && /^      [a-z]/ && !/^        / { in_files=0; print; next }
        in_files && /^        - name:/ {
            if ($3 == name) { in_file=1 }
            else { in_file=0 }
            print
            next
        }
        in_file && /^          version:/ {
            print "          version: " ver
            next
        }
        in_file && /^          checksum:/ {
            print "          checksum: " chk
            next
        }
        in_file && /^          modified:/ {
            print "          modified: false"
            next
        }
        { print }
    ' "$manifest" > "$temp_file"

    mv "$temp_file" "$manifest"
}

# ============================================================================
# Dependency Checking Functions
# ============================================================================

# Detect project package manager
# Usage: detect_package_manager
# Returns: npm, pip, cargo, go, or unknown
detect_package_manager() {
    if [ -f "package.json" ]; then
        echo "npm"
    elif [ -f "requirements.txt" ] || [ -f "pyproject.toml" ]; then
        echo "pip"
    elif [ -f "Cargo.toml" ]; then
        echo "cargo"
    elif [ -f "go.mod" ]; then
        echo "go"
    else
        echo "unknown"
    fi
}

# Check npm dependency
# Usage: check_npm_dependency "dep_name" "required_version"
# Returns: installed version or "not-installed"
check_npm_dependency() {
    local dep_name="$1"
    local required_version="$2"
    
    if [ ! -f "package.json" ]; then
        echo "not-installed"
        return 1
    fi
    
    # Check if jq is available
    if ! command -v jq >/dev/null 2>&1; then
        warn "jq not found, skipping npm dependency check"
        echo "unknown"
        return 0
    fi
    
    # Get installed version
    local installed_version
    installed_version=$(jq -r ".dependencies.\"${dep_name}\" // .devDependencies.\"${dep_name}\" // \"not-installed\"" package.json 2>/dev/null)
    
    if [ "$installed_version" = "not-installed" ] || [ "$installed_version" = "null" ]; then
        echo "not-installed"
        return 1
    fi
    
    # Remove ^ ~ >= etc for display
    installed_version=$(echo "$installed_version" | sed 's/[\^~>=<]//g')
    
    echo "$installed_version"
    return 0
}

# Check pip dependency
# Usage: check_pip_dependency "dep_name" "required_version"
# Returns: installed version or "not-installed"
check_pip_dependency() {
    local dep_name="$1"
    local required_version="$2"
    
    # Check requirements.txt
    if [ -f "requirements.txt" ]; then
        local version
        version=$(grep "^${dep_name}" requirements.txt 2>/dev/null | cut -d'=' -f2 | head -n1)
        if [ -n "$version" ]; then
            echo "$version"
            return 0
        fi
    fi
    
    # Check pyproject.toml
    if [ -f "pyproject.toml" ]; then
        local version
        version=$(grep "${dep_name}" pyproject.toml 2>/dev/null | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -n1 || true)
        if [ -n "$version" ]; then
            echo "$version"
            return 0
        fi
    fi
    
    echo "not-installed"
    return 1
}

# Check cargo dependency
# Usage: check_cargo_dependency "dep_name" "required_version"
# Returns: installed version or "not-installed"
check_cargo_dependency() {
    local dep_name="$1"
    local required_version="$2"
    
    if [ ! -f "Cargo.toml" ]; then
        echo "not-installed"
        return 1
    fi
    
    local version
    version=$(grep "^${dep_name}" Cargo.toml 2>/dev/null | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -n1 || true)
    
    if [ -n "$version" ]; then
        echo "$version"
        return 0
    fi
    
    echo "not-installed"
    return 1
}

# Check go dependency
# Usage: check_go_dependency "dep_name" "required_version"
# Returns: installed version or "not-installed"
check_go_dependency() {
    local dep_name="$1"
    local required_version="$2"
    
    if [ ! -f "go.mod" ]; then
        echo "not-installed"
        return 1
    fi
    
    local version
    version=$(grep "${dep_name}" go.mod 2>/dev/null | grep -oE 'v[0-9]+\.[0-9]+\.[0-9]+' | sed 's/^v//' | head -n1 || true)
    
    if [ -n "$version" ]; then
        echo "$version"
        return 0
    fi
    
    echo "not-installed"
    return 1
}

# Validate project dependencies
# Usage: validate_project_dependencies "package_yaml_path"
# Returns: 0 if valid or user confirms, 1 if invalid and user cancels
validate_project_dependencies() {
    local package_yaml="$1"
    local package_manager
    package_manager=$(detect_package_manager)
    
    if [ "$package_manager" = "unknown" ]; then
        info "No package manager detected, skipping dependency check"
        return 0
    fi
    
    echo ""
    echo "${BLUE}Checking project dependencies ($package_manager)...${NC}"
    echo ""
    
    # Source YAML parser if not already loaded
    if ! command -v yaml_get >/dev/null 2>&1; then
        source_yaml_parser || return 1
    fi
    
    # Check if requires section exists
    local has_requires
    has_requires=$(grep -c "^requires:" "$package_yaml" 2>/dev/null || true)
    
    if [ "$has_requires" -eq 0 ]; then
        success "No project dependencies required"
        return 0
    fi
    
    # Check if package manager section exists
    local has_pm_section
    has_pm_section=$(grep -c "^  ${package_manager}:" "$package_yaml" 2>/dev/null || true)
    
    if [ "$has_pm_section" -eq 0 ]; then
        success "No ${package_manager} dependencies required"
        return 0
    fi
    
    local has_incompatible=false
    local dep_count=0
    
    # Parse dependencies using awk
    while IFS=: read -r dep_name required_version; do
        # Skip empty lines and section headers
        [ -z "$dep_name" ] && continue
        [[ "$dep_name" =~ ^[[:space:]]*$ ]] && continue
        [[ "$dep_name" =~ ^requires ]] && continue
        [[ "$dep_name" =~ ^[[:space:]]*${package_manager} ]] && continue
        
        # Clean up whitespace
        dep_name=$(echo "$dep_name" | sed 's/^[[:space:]]*//' | sed 's/[[:space:]]*$//')
        required_version=$(echo "$required_version" | sed 's/^[[:space:]]*//' | sed 's/[[:space:]]*$//' | tr -d '"' | tr -d "'")
        
        # Skip if not a dependency line
        [[ ! "$dep_name" =~ ^[a-zA-Z0-9@/_-]+$ ]] && continue
        
        dep_count=$((dep_count + 1))
        
        # Check if installed
        local installed_version=""
        case $package_manager in
            npm)
                installed_version=$(check_npm_dependency "$dep_name" "$required_version")
                ;;
            pip)
                installed_version=$(check_pip_dependency "$dep_name" "$required_version")
                ;;
            cargo)
                installed_version=$(check_cargo_dependency "$dep_name" "$required_version")
                ;;
            go)
                installed_version=$(check_go_dependency "$dep_name" "$required_version")
                ;;
        esac
        
        if [ "$installed_version" = "not-installed" ]; then
            echo "  ${RED}✗${NC} $dep_name: not installed (requires $required_version)"
            has_incompatible=true
        elif [ "$installed_version" = "unknown" ]; then
            echo "  ${YELLOW}?${NC} $dep_name: unable to verify (requires $required_version)"
        else
            echo "  ${GREEN}✓${NC} $dep_name: $installed_version (requires $required_version)"
        fi
    done < <(awk -v pm="$package_manager" '
        BEGIN { in_requires=0; in_pm=0 }
        /^requires:/ { in_requires=1; next }
        in_requires && /^[a-z]/ && !/^  / { in_requires=0 }
        in_requires && $0 ~ "^  " pm ":" { in_pm=1; next }
        in_pm && /^  [a-z]/ && !/^    / { in_pm=0 }
        in_pm && /^    [a-zA-Z0-9@/_-]+:/ {
            print $0
        }
    ' "$package_yaml")
    
    echo ""
    
    if [ "$dep_count" -eq 0 ]; then
        success "No ${package_manager} dependencies required"
        return 0
    fi
    
    if [ "$has_incompatible" = true ]; then
        echo "${YELLOW}⚠️  Some dependencies are missing or incompatible${NC}"
        echo ""
        echo "Recommendation:"
        echo "  Install missing dependencies before using this package"
        echo "  The package patterns may not work correctly without them"
        echo ""
        
        # Only prompt if not in auto-confirm mode
        if [ "${SKIP_CONFIRM:-false}" != "true" ]; then
            read -p "Continue installation anyway? (y/N) " -n 1 -r
            echo
            if [[ ! $REPLY =~ ^[Yy]$ ]]; then
                return 1
            fi
        else
            warn "Auto-confirm enabled, continuing despite missing dependencies"
        fi
    else
        success "All dependencies satisfied"
    fi
    
    return 0
}

# ============================================================================
# Namespace Utilities
# ============================================================================

# Check if current directory is an ACP package
# Usage: if is_acp_package; then ...
# Returns: 0 if package.yaml exists, 1 otherwise
is_acp_package() {
    [ -f "package.yaml" ]
}

# Infer package namespace from multiple sources
# Usage: namespace=$(infer_namespace)
# Returns: namespace string or empty if can't infer
# Priority: 1) package.yaml, 2) directory name, 3) git remote
infer_namespace() {
    local namespace=""
    
    # Priority 1: Read from package.yaml
    if [ -f "package.yaml" ]; then
        namespace=$(YAML_PLAIN=1 yaml_get "package.yaml" "name" 2>/dev/null)
        if [ -n "$namespace" ]; then
            echo "$namespace"
            return 0
        fi
    fi
    
    # Priority 2: Parse from directory name (acp-{namespace})
    local dir_name=$(basename "$PWD")
    if [[ "$dir_name" =~ ^acp-(.+)$ ]]; then
        namespace="${BASH_REMATCH[1]}"
        echo "$namespace"
        return 0
    fi
    
    # Priority 3: Parse from git remote URL
    if git remote get-url origin >/dev/null 2>&1; then
        local remote_url=$(git remote get-url origin)
        if [[ "$remote_url" =~ acp-([a-z0-9-]+)(\.git)?$ ]]; then
            namespace="${BASH_REMATCH[1]}"
            echo "$namespace"
            return 0
        fi
    fi
    
    # Could not infer
    return 1
}

# Validate namespace format and check reserved names
# Usage: if validate_namespace "firebase"; then ...
# Returns: 0 if valid, 1 if invalid
validate_namespace() {
    local namespace="$1"
    
    if [ -z "$namespace" ]; then
        echo "${RED}Error: Namespace cannot be empty${NC}" >&2
        return 1
    fi
    
    # Check format (lowercase, alphanumeric, hyphens)
    if ! echo "$namespace" | grep -qE '^[a-z0-9-]+$'; then
        echo "${RED}Error: Namespace must be lowercase, alphanumeric, and hyphens only${NC}" >&2
        return 1
    fi
    
    # Check reserved names
    case "$namespace" in
        acp|local|core|system|global)
            echo "${RED}Error: Namespace '$namespace' is reserved${NC}" >&2
            return 1
            ;;
    esac
    
    return 0
}

# Get namespace for file creation (context-aware)
# Usage: namespace=$(get_namespace_for_file)
# Returns: package namespace or "local" for non-packages
get_namespace_for_file() {
    if is_acp_package; then
        local namespace=$(infer_namespace)
        if [ -n "$namespace" ]; then
            echo "$namespace"
            return 0
        else
            # In package but can't infer, ask user
            read -p "Package namespace: " namespace
            if validate_namespace "$namespace"; then
                echo "$namespace"
                return 0
            else
                return 1
            fi
        fi
    else
        # Not a package, use local namespace
        echo "local"
        return 0
    fi
}

# Validate namespace consistency across sources
# Usage: if validate_namespace_consistency; then ...
# Returns: 0 if consistent, 1 if conflicts found
validate_namespace_consistency() {
    if ! is_acp_package; then
        return 0  # Not a package, no consistency to check
    fi
    
    local from_yaml=$(YAML_PLAIN=1 yaml_get "package.yaml" "name" 2>/dev/null)
    local from_dir=$(basename "$PWD" | sed 's/^acp-//')
    local from_remote=""
    
    if git remote get-url origin >/dev/null 2>&1; then
        local remote_url=$(git remote get-url origin)
        if [[ "$remote_url" =~ acp-([a-z0-9-]+)(\.git)?$ ]]; then
            from_remote="${BASH_REMATCH[1]}"
        fi
    fi
    
    # Check for conflicts
    local has_conflict=false
    
    if [ -n "$from_yaml" ] && [ -n "$from_dir" ] && [ "$from_yaml" != "$from_dir" ]; then
        echo "${YELLOW}Warning: Namespace mismatch${NC}" >&2
        echo "  package.yaml: $from_yaml" >&2
        echo "  directory: $from_dir" >&2
        has_conflict=true
    fi
    
    if [ -n "$from_yaml" ] && [ -n "$from_remote" ] && [ "$from_yaml" != "$from_remote" ]; then
        echo "${YELLOW}Warning: Namespace mismatch${NC}" >&2
        echo "  package.yaml: $from_yaml" >&2
        echo "  git remote: $from_remote" >&2
        has_conflict=true
    fi
    
    if [ "$has_conflict" = true ]; then
        return 1
    fi
    
    return 0
}

# ============================================================================
# README Update Utilities
# ============================================================================

# Update README.md contents section from package.yaml
# Usage: update_readme_contents
# Returns: 0 if successful, 1 if error
update_readme_contents() {
    local readme="README.md"
    local package_yaml="package.yaml"
    
    if [ ! -f "$readme" ]; then
        echo "${YELLOW}Warning: README.md not found${NC}" >&2
        return 1
    fi
    
    if [ ! -f "$package_yaml" ]; then
        echo "${YELLOW}Warning: package.yaml not found${NC}" >&2
        return 1
    fi
    
    # Generate contents section
    local contents=$(generate_contents_section)
    
    # Check if markers exist
    if ! grep -q "<!-- ACP_AUTO_UPDATE_START:CONTENTS -->" "$readme"; then
        echo "${YELLOW}Warning: README.md missing auto-update markers${NC}" >&2
        return 1
    fi
    
    # Replace section between markers using awk
    awk -v contents="$contents" '
        /<!-- ACP_AUTO_UPDATE_START:CONTENTS -->/ {
            print
            print contents
            skip=1
            next
        }
        /<!-- ACP_AUTO_UPDATE_END:CONTENTS -->/ {
            skip=0
        }
        !skip
    ' "$readme" > "${readme}.tmp"
    
    mv "${readme}.tmp" "$readme"
    echo "${GREEN}✓${NC} Updated README.md contents section"
    return 0
}

# Generate contents section from package.yaml
# Usage: contents=$(generate_contents_section)
# Returns: Formatted markdown content list
generate_contents_section() {
    local package_yaml="package.yaml"
    
    # Parse and format contents using awk
    awk '
        BEGIN { section="" }
        
        /^  commands:/ { section="commands"; print "### Commands"; next }
        /^  patterns:/ { section="patterns"; print ""; print "### Patterns"; next }
        /^  designs:/ { section="designs"; print ""; print "### Designs"; next }
        
        section != "" && /^    - name:/ {
            gsub(/^    - name: /, "")
            name = $0
            getline
            if (/^      version:/) {
                getline
                if (/^      description:/) {
                    gsub(/^      description: /, "")
                    desc = $0
                    print "- `" name "` - " desc
                } else {
                    print "- `" name "`"
                }
            }
        }
        
        /^[a-z]/ && !/^  / { section="" }
    ' "$package_yaml"
}

# Add file to README contents (updates entire section)
# Usage: add_file_to_readme "patterns" "firebase.my-pattern.md" "Description"
add_file_to_readme() {
    local type="$1"
    local filename="$2"
    local description="$3"
    
    # Simply update entire contents section
    update_readme_contents
}

# ============================================================================
# Display Functions
# ============================================================================

# Display available ACP commands
# Usage: display_available_commands
display_available_commands() {
    echo "${BLUE}ACP Core Commands:${NC}"
    echo ""
    echo "  ${GREEN}/acp-init${NC}                          - Initialize agent context (start here!)"
    echo "  ${GREEN}/acp-help${NC}                          - Full command catalog (${GREEN}/acp-help <name>${NC} for one)"
    echo "  ${GREEN}/acp-insights${NC}                      - See how you use ACP commands (asks permission first)"
    echo "  ${GREEN}/acp-plan${NC}                          - Plan next task or feature"
    echo "  ${GREEN}/acp-proceed${NC}                       - Continue with next task"
    echo "  ${GREEN}/acp-resume${NC}                        - Resume from last session"
    echo "  ${GREEN}/acp-status${NC}                        - Display project status"
    echo "  ${GREEN}/acp-update${NC}                        - Update progress tracking"
    echo "  ${GREEN}/acp-sync${NC}                          - Sync documentation with code"
    echo "  ${GREEN}/acp-validate${NC}                      - Validate ACP documents"
    echo "  ${GREEN}/acp-audit${NC}                         - Deep audit of project"
    echo "  ${GREEN}/acp-report${NC}                        - Generate project report"
    echo "  ${GREEN}/acp-handoff${NC}                       - Prepare handoff summary"
    echo "  ${GREEN}/acp-sessions${NC}                      - View session history"
    echo "  ${GREEN}/acp-index${NC}                         - Rebuild key-file index"
    echo ""
    echo "${BLUE}Workflow / Quality Commands:${NC}"
    echo ""
    echo "  ${GREEN}/acp-ci${NC}                           - Run GitHub Actions gates locally (predictor)"
    echo "  ${GREEN}/acp-pr${NC}                           - Feature PR with gates via /acp-ci"
    echo "  ${GREEN}/acp-smoke${NC}                        - Optional device preflight (--host; not e2e-smoke)"
    echo ""
    echo "${BLUE}Task & Project Commands:${NC}"
    echo ""
    echo "  ${GREEN}/acp-task-create${NC}                   - Create a new task"
    echo "  ${GREEN}/acp-project-create${NC}                - Create a new project entry"
    echo "  ${GREEN}/acp-project-info${NC}                  - Show project details"
    echo "  ${GREEN}/acp-project-list${NC}                  - List all projects"
    echo "  ${GREEN}/acp-project-set${NC}                   - Set active project"
    echo "  ${GREEN}/acp-project-update${NC}                - Update project metadata"
    echo "  ${GREEN}/acp-project-remove${NC}                - Remove a project entry"
    echo "  ${GREEN}/acp-projects-sync${NC}                 - Sync project registry"
    echo "  ${GREEN}/acp-projects-restore${NC}              - Restore projects from backup"
    echo ""
    echo "${BLUE}Planning & Design Commands:${NC}"
    echo ""
    echo "  ${GREEN}/acp-spec${NC}                          - Create a specification"
    echo "  ${GREEN}/acp-design-create${NC}                 - Create a design document"
    echo "  ${GREEN}/acp-design-reference${NC}              - Reference design decisions"
    echo "  ${GREEN}/acp-pattern-create${NC}                - Capture a reusable pattern"
    echo "  ${GREEN}/acp-command-create${NC}                - Scaffold a new ACP command"
    echo ""
    echo "${BLUE}Clarification & Artifact Commands:${NC}"
    echo ""
    echo "  ${GREEN}/acp-clarification-create${NC}          - Open a clarification request"
    echo "  ${GREEN}/acp-clarification-capture${NC}         - Capture clarification answer"
    echo "  ${GREEN}/acp-clarification-address${NC}         - Mark clarification resolved"
    echo "  ${GREEN}/acp-artifact-glossary${NC}             - Create/update glossary artifact"
    echo "  ${GREEN}/acp-artifact-reference${NC}            - Create/update reference artifact"
    echo "  ${GREEN}/acp-artifact-research${NC}             - Create/update research artifact"
    echo ""
    echo "${BLUE}Preferences Commands:${NC}"
    echo ""
    echo "  ${GREEN}/acp-preferences-create${NC}            - Create preferences file"
    echo "  ${GREEN}/acp-preferences-get${NC}               - Get a preference value"
    echo "  ${GREEN}/acp-preferences-set${NC}               - Set a preference value"
    echo "  ${GREEN}/acp-preferences-show${NC}              - Show all preferences"
    echo "  ${GREEN}/acp-preferences-validate${NC}          - Validate preferences file"
    echo ""
    echo "${BLUE}Package Management Commands:${NC}"
    echo ""
    echo "  ${GREEN}/acp-package-create${NC}                - Create a new ACP package"
    echo "  ${GREEN}/acp-package-install${NC}               - Install ACP packages from GitHub"
    echo "  ${GREEN}/acp-package-list${NC}                  - List installed packages"
    echo "  ${GREEN}/acp-package-update${NC}                - Update installed packages"
    echo "  ${GREEN}/acp-package-remove${NC}                - Remove installed packages"
    echo "  ${GREEN}/acp-package-info${NC}                  - Show package details"
    echo "  ${GREEN}/acp-package-search${NC}                - Search for packages on GitHub"
    echo "  ${GREEN}/acp-package-publish${NC}               - Publish package to GitHub"
    echo "  ${GREEN}/acp-package-validate${NC}              - Validate package.yaml"
    echo ""
    echo "${BLUE}Version Commands:${NC}"
    echo ""
    echo "  ${GREEN}/acp-version-check${NC}                 - Show current ACP version"
    echo "  ${GREEN}/acp-version-check-for-updates${NC}     - Check for ACP updates"
    echo "  ${GREEN}/acp-version-update${NC}                - Update ACP to latest version"
    echo ""
    echo "${BLUE}Git Commands:${NC}"
    echo ""
    echo "  ${GREEN}/git-init${NC}                          - Initialize git repository with smart .gitignore"
    echo "  ${GREEN}/git-commit${NC}                        - Intelligent version-aware git commit"
    echo ""
    echo "${BLUE}Governance, Routing, Memory & Other Commands:${NC}"
    echo ""
    echo "  ${GREEN}/acp-carryover-query${NC}"
    echo "  ${GREEN}/acp-commit${NC}"
    echo "  ${GREEN}/acp-cost-report${NC}"
    echo "  ${GREEN}/acp-decide${NC}"
    echo "  ${GREEN}/acp-design-spec${NC}"
    echo "  ${GREEN}/acp-dispatch${NC}"
    echo "  ${GREEN}/acp-feedback${NC}"
    echo "  ${GREEN}/acp-install${NC}"
    echo "  ${GREEN}/acp-integrity${NC}"
    echo "  ${GREEN}/acp-memory-sync${NC}"
    echo "  ${GREEN}/acp-pattern-sync${NC}"
    echo "  ${GREEN}/acp-receive${NC}"
    echo "  ${GREEN}/acp-review${NC}"
    echo "  ${GREEN}/acp-route${NC}"
    echo "  ${GREEN}/acp-rule-file-audit${NC}"
    echo "  ${GREEN}/acp-session-sync${NC}"
    echo "  ${GREEN}/acp-stakeholder-report${NC}"
    echo "  ${GREEN}/acp-task${NC}"
    echo "  ${GREEN}/acp-visualize${NC}"
    echo "  ${GREEN}/acp-wiki-update${NC}"
}

# ============================================================================
# Pre-Commit Hook System
# ============================================================================

# Install pre-commit hook for package validation
# Usage: install_precommit_hook
# Returns: 0 on success, 1 on failure
install_precommit_hook() {
    local hook_file=".git/hooks/pre-commit"
    
    # Check if .git directory exists
    if [ ! -d ".git" ]; then
        echo "${RED}Error: Not a git repository${NC}" >&2
        return 1
    fi
    
    # Create hooks directory if it doesn't exist
    mkdir -p ".git/hooks"
    
    # Check if hook already exists
    if [ -f "$hook_file" ]; then
        echo "${YELLOW}⚠  Pre-commit hook already exists${NC}"
        echo "   Backing up to pre-commit.backup"
        cp "$hook_file" "${hook_file}.backup"
    fi
    
    # Create hook from template
    cat > "$hook_file" << 'EOF'
#!/bin/sh
# ACP Package Pre-Commit Hook
# Validates package.yaml before allowing commit

# Colors for output
if command -v tput >/dev/null 2>&1 && [ -t 1 ]; then
    RED=$(tput setaf 1)
    GREEN=$(tput setaf 2)
    YELLOW=$(tput setaf 3)
    NC=$(tput sgr0)
else
    RED=''
    GREEN=''
    YELLOW=''
    NC=''
fi

# Check if package.yaml exists
if [ ! -f "package.yaml" ]; then
    # Not a package directory, skip validation
    exit 0
fi

# Check if validation script exists
if [ ! -f "agent/scripts/acp.yaml-validate.sh" ]; then
    echo "${YELLOW}Warning: acp.yaml-validate.sh not found, skipping validation${NC}"
    exit 0
fi

# Check if schema exists
if [ ! -f "agent/schemas/package.schema.yaml" ]; then
    echo "${YELLOW}Warning: package.schema.yaml not found, skipping validation${NC}"
    exit 0
fi

# Validate package.yaml by running the script directly (not sourcing)
echo "Validating package.yaml..."
if ! ./agent/scripts/acp.yaml-validate.sh "package.yaml" "agent/schemas/package.schema.yaml" 2>/dev/null; then
    echo ""
    echo "${RED}✗ Pre-commit validation failed${NC}"
    echo ""
    echo "package.yaml has validation errors."
    echo "Please fix the errors and try again."
    echo ""
    echo "To see detailed errors, run:"
    echo "  ./agent/scripts/acp.yaml-validate.sh package.yaml agent/schemas/package.schema.yaml"
    echo ""
    exit 1
fi

echo "${GREEN}✓${NC} package.yaml is valid"

# Future enhancements (documented for reference):
# - Namespace consistency checking across all files
# - CHANGELOG.md validation for version changes
# - File existence verification (all files in package.yaml exist)
# - README.md structure validation
# - Prevent commits to non-release branches

exit 0
EOF
    
    # Make executable
    chmod +x "$hook_file"
    
    echo "${GREEN}✓${NC} Installed pre-commit hook"
}

# ============================================================================
# Project Registry Functions
# ============================================================================

# Get path to projects registry
# Usage: registry_path=$(get_projects_registry_path)
get_projects_registry_path() {
    echo "$HOME/.acp/projects.yaml"
}

# Check if projects registry exists
# Usage: if projects_registry_exists; then ...
projects_registry_exists() {
    local registry
    registry="$(get_projects_registry_path)"
    [ -f "$registry" ] && acp_use_lf "$registry"
}

# Initialize projects registry
# Usage: init_projects_registry
init_projects_registry() {
    local registry_path
    registry_path=$(get_projects_registry_path)
    
    if [ -f "$registry_path" ]; then
        return 0  # Already exists
    fi
    
    # Ensure ~/.acp/ exists
    mkdir -p "$HOME/.acp"
    
    # Get timestamp
    local timestamp
    timestamp=$(get_timestamp)
    
    # Create registry with timestamp
    cat > "$registry_path" << EOF
# ACP Project Registry
current_project: null
projects:
registry_version: 1.0.0
last_updated: ${timestamp}
EOF
}

# Get git remote origin URL for a directory
# Usage: origin=$(get_git_origin "/path/to/repo")
# Returns: Git remote origin URL, or empty string if not a git repo or no origin
get_git_origin() {
    local dir="${1:-.}"
    if [ -d "$dir/.git" ] || git -C "$dir" rev-parse --git-dir >/dev/null 2>&1; then
        git -C "$dir" remote get-url origin 2>/dev/null || echo ""
    else
        echo ""
    fi
}

# Get current git branch for a directory
# Usage: branch=$(get_git_branch "/path/to/repo")
# Returns: Current branch name, or empty string if not a git repo
get_git_branch() {
    local dir="${1:-.}"
    if [ -d "$dir/.git" ] || git -C "$dir" rev-parse --git-dir >/dev/null 2>&1; then
        git -C "$dir" branch --show-current 2>/dev/null || echo ""
    else
        echo ""
    fi
}

# Register project in registry
# Usage: register_project "project-name" "/path/to/project" "project-type" "description" ["git_origin"] ["git_branch"]
# NOTE: Caller must source acp.yaml-parser.sh before calling this function
# git_origin and git_branch are optional; if omitted, auto-detected from project path
register_project() {
    local project_name="$1"
    local project_path="$2"
    local project_type="$3"
    local project_description="$4"
    local git_origin="${5:-}"
    local git_branch="${6:-}"
    local registry_path
    registry_path=$(get_projects_registry_path)
    
    # Initialize registry if needed
    if ! projects_registry_exists; then
        init_projects_registry
    fi
    
    # Source YAML parser
    source_yaml_parser
    
    # Get timestamp
    local timestamp
    timestamp=$(get_timestamp)
    
    # Parse registry
    yaml_parse "$registry_path"
    
    # Add project entry (yaml_set now creates missing nodes!)
    yaml_set "projects.${project_name}.path" "$project_path"
    yaml_set "projects.${project_name}.type" "$project_type"
    yaml_set "projects.${project_name}.description" "$(yaml_text "$project_description")"
    yaml_set "projects.${project_name}.created" "$timestamp"
    yaml_set "projects.${project_name}.last_modified" "$timestamp"
    yaml_set "projects.${project_name}.last_accessed" "$timestamp"
    yaml_set "projects.${project_name}.status" "active"

    # Auto-detect git origin/branch if not provided
    local expanded_path="${project_path/#\~/$HOME}"
    if [ -z "$git_origin" ] && [ -d "$expanded_path" ]; then
        git_origin=$(get_git_origin "$expanded_path")
    fi
    if [ -z "$git_branch" ] && [ -d "$expanded_path" ]; then
        git_branch=$(get_git_branch "$expanded_path")
    fi

    # Set git fields if available
    if [ -n "$git_origin" ]; then
        yaml_set "projects.${project_name}.git_origin" "$git_origin"
    fi
    if [ -n "$git_branch" ]; then
        yaml_set "projects.${project_name}.git_branch" "$git_branch"
    fi

    # Set as current project if first project
    local current
    current=$(yaml_get "$registry_path" "current_project" 2>/dev/null || echo "")
    current=$(echo "$current" | sed "s/^['\"]//; s/['\"]$//")
    if [ -z "$current" ] || [ "$current" = "null" ]; then
        yaml_set "current_project" "$project_name"
    fi
    
    # Update registry timestamp
    yaml_set "last_updated" "$timestamp"
    
    # Write changes
    yaml_write "$registry_path"
}

# Check if project exists in registry
# Usage: if project_exists "project-name"; then ...
project_exists() {
    local project_name="$1"
    local registry_path
    registry_path=$(get_projects_registry_path)
    
    if ! projects_registry_exists; then
        return 1
    fi
    
    grep -q "^  ${project_name}:" "$registry_path"
}

# Get current project name
# Usage: current=$(get_current_project)
get_current_project() {
    local registry_path
    registry_path=$(get_projects_registry_path)
    
    if ! projects_registry_exists; then
        return 1
    fi
    
    local current
    current=$(awk '/^current_project:/ { gsub(/["\047]/, "", $2); print $2; exit }' "$registry_path")
    if [ -n "$current" ] && [ "$current" != "null" ]; then
        echo "$current"
    fi
}

# Get current project path
# Usage: path=$(get_current_project_path)
get_current_project_path() {
    local current
    current=$(get_current_project)
    
    if [ -z "$current" ]; then
        pwd  # Fallback to current directory
        return 0
    fi
    
    local registry_path
    registry_path=$(get_projects_registry_path)
    local path
    source_yaml_parser || return 1
    path=$(yaml_plain "$(yaml_get "$registry_path" "projects.${current}.path" 2>/dev/null)")
    case "$path" in
        "~"|"~/"*) path="$HOME${path#\~}" ;;
    esac
    printf '%s\n' "$path"
}

# ── Safe install/update tier helpers (M68) ───────────────────────────────────
# Callers must export TEMP_DIR (upstream clone root) or set ACP_UPSTREAM_ROOT.
# Control flags (export before copy): ACP_DIFF_ONLY, ACP_FORCE, ACP_PRESERVE_PROJECT_CORE, ACP_YES

acp_scaffold_flag_is() {
    local manifest="$1" key="$2" value="$3"
    [ -f "$manifest" ] && grep -qE "^[[:space:]]*${key}:[[:space:]]*${value}([[:space:]]|#|$)" "$manifest"
}

# Regenerate the IDE wrapper surfaces a project has enabled, from its command docs.
# Usage: acp_sync_enabled_wrappers <target_dir> [force_prompts] [force_opencode] [force_cline]
acp_sync_enabled_wrappers() {
    local target="$1" force_prompts="${2:-false}" force_opencode="${3:-false}"
    local manifest="$1/agent/manifest.yaml"
    local surfaces="cursor-commands claude-commands" surface script

    if [ "$force_opencode" = true ] || [ -d "$target/.opencode/commands" ] \
        || ! acp_scaffold_flag_is "$manifest" generate_opencode false; then
        surfaces="$surfaces opencode-commands"
    fi
    if [ "$force_prompts" = true ] || [ -d "$target/.github/prompts" ] \
        || acp_scaffold_flag_is "$manifest" generate_prompts true; then
        surfaces="$surfaces github-prompts"
    fi

    if [ "${4:-false}" = true ] || [ -f "$target/.clinerules/workflows/acp-init.md" ] \
        || acp_scaffold_flag_is "$manifest" generate_cline true; then
        surfaces="$surfaces cline-workflows"
    fi

    for surface in $surfaces; do
        script="$target/agent/scripts/acp.${surface}-sync.sh"
        if [ ! -f "$script" ]; then
            echo "Warning: ${script} missing; wrapper surface not generated" >&2
            continue
        fi
        bash "$script" || echo "Warning: ${surface} sync failed" >&2
    done
}

# ── Pre-commit hook ──────────────────────────────────────────────────────────
# Plain sh that never exits: it goes first in a project's own hook, which may end with exit.
_acp_agents_hook_block() {
    cat <<'HOOK'
# ACP: auto-sync AGENTS.md (begin). Commits the same text as CLAUDE.md and copilot-instructions.md.
if git diff --cached --name-only --diff-filter=ACMR | grep -qx 'AGENTS.md'; then
  for acp_copy in CLAUDE.md .github/copilot-instructions.md; do
    if [ ! -d "$(dirname "$acp_copy")" ] || [ -L "$acp_copy" ] || git check-ignore -q "$acp_copy"; then continue; fi
    acp_edited=no
    if [ -f "$acp_copy" ] && ! git diff --quiet -- "$acp_copy"; then acp_edited=yes; fi
    git update-index --add --cacheinfo "100644,$(git rev-parse :AGENTS.md),$acp_copy" || continue
    # "git commit FILE" uses a temporary index; the index that stays is waiting in index.lock.
    case "${GIT_INDEX_FILE:-}" in
      *next-index-*) GIT_INDEX_FILE="$(git rev-parse --git-path index.lock)" git update-index --add --cacheinfo "100644,$(git rev-parse :AGENTS.md),$acp_copy" || true ;;
    esac
    if [ "$acp_edited" = yes ]; then
      echo "[ACP] $acp_copy: committed the text of AGENTS.md; your unfinished edit stays in the file"
    else
      git checkout-index -f -- "$acp_copy"
    fi
  done
  echo "[ACP] CLAUDE.md and copilot-instructions.md synced from AGENTS.md"
fi
# ACP: auto-sync AGENTS.md (end)
HOOK
}

# Install the hook in the current folder, or with --refresh only replace ACP's own older one.
acp_install_agents_hook() {
    local refresh=false top hooks file text rest first
    [ "${1:-}" != --refresh ] || refresh=true
    top="$(git rev-parse --show-toplevel 2>/dev/null || true)"
    if [ -z "$top" ] || [ "$(cd "$top" && pwd -P)" != "$(pwd -P)" ]; then
        [ "$refresh" = true ] || echo "  Hook not installed: this folder is not the top of a Git repository. Run setup again after 'git init'."
        return 0
    fi
    hooks="$(git rev-parse --git-path hooks)"
    if [ -n "$(git config core.hooksPath 2>/dev/null || true)" ]; then
        case "$hooks" in
            "$top"/*) hooks="${hooks#"$top"/}" ;;
            /*|[A-Za-z]:*|..*|"~"*)
                [ "$refresh" = true ] || echo "  Hook not installed: core.hooksPath points outside this project ($hooks). After changing AGENTS.md, copy it to CLAUDE.md and .github/copilot-instructions.md."
                return 0 ;;
        esac
        case "$hooks" in */_) hooks="${hooks%/_}" ;; esac  # husky: its generated folder is not the place to edit
    fi
    file="$hooks/pre-commit"
    if [ -f "$file" ]; then
        text="$(cat "$file")"
        case "$text" in *"# ACP: auto-sync AGENTS.md"*) ;; *) [ "$refresh" = false ] || return 0 ;; esac
        first="${text%%$'\n'*}"
        case "$first" in
            "#!"*sh|"#!"*sh" "*) ;;
            "#!"*) echo "  Hook not installed: $file is not a shell script. After changing AGENTS.md, copy it to CLAUDE.md and .github/copilot-instructions.md."; return 0 ;;
            *) first="" ;;
        esac
        # Without ACP's part: the marked one, or the one written up to v6.45.0
        rest="$(printf '%s\n' "$text" | awk -v shebang="$first" '
            NR == 1 && shebang != "" { next }
            /^# ACP: auto-sync AGENTS.md \(begin\)/ { skip = 1 }
            /^# ACP: auto-sync AGENTS.md →/ { old = 1 }
            old { if ($0 == "fi") old = 0; next }
            !skip { print }
            /^# ACP: auto-sync AGENTS.md \(end\)/ { skip = 0 }
        ')"
    else
        [ "$refresh" = false ] || return 0
        first="#!/bin/sh"; rest=""
        mkdir -p "$hooks"
    fi
    { [ -z "$first" ] || printf '%s\n' "$first"; _acp_agents_hook_block; [ -z "$rest" ] || printf '%s\n' "$rest"; } > "$file.acp-tmp"
    if [ -f "$file" ] && cmp -s "$file.acp-tmp" "$file"; then rm -f "$file.acp-tmp"; return 0; fi
    cat "$file.acp-tmp" > "$file"; rm -f "$file.acp-tmp"
    chmod +x "$file"
    echo "  ✓ $file keeps CLAUDE.md and copilot-instructions.md equal to AGENTS.md"
}

acp_upstream_root() {
    echo "${TEMP_DIR:-${ACP_UPSTREAM_ROOT:-}}"
}

acp_sha256_file() {
    calculate_checksum "$1"
}

# ── Customised files ─────────────────────────────────────────────────────────
# A file that matches no version ACP ever published was changed by the project.
# ACP's own Git history answers that, so a project needs no list of checksums.
# The lists hold one path per line. Do not reset them here: the updater loads this file twice.
: "${ACP_KEEP:=}" "${ACP_REPLACE:=}" "${ACP_OUTDATED:=}" "${ACP_HISTORY:=unknown}"

_acp_in_list() {
    case "
$2
" in *"
$1
"*) return 0 ;; esac
    return 1
}
acp_is_kept() { _acp_in_list "$1" "$ACP_KEEP"; }

# Other scripts load these. An old copy would break new scripts, so they are always replaced.
_acp_is_shared_script() {
    case "$1" in
        agent/scripts/acp.common.sh|agent/scripts/acp.yaml-parser.sh|agent/scripts/acp.python-compat.sh) return 0 ;;
        agent/scripts/acp.integrity-output.sh|agent/scripts/acp.preferences.sh|agent/scripts/acp.driver-yaml.sh) return 0 ;;
        agent/scripts/acp.version-update.sh|agent/scripts/acp.install.sh) return 0 ;;
    esac
    return 1
}

# B: settings and notes a project is expected to edit. C: everything else ACP ships.
acp_tier_of() {
    case "$1" in
        agent/wiki/integrity-rules.md|agent/wiki/exec-host.md|agent/wiki/cross-agent-handoff.md) echo C ;;
        agent/wiki/coderabbit-local-thorough-review.md|agent/configurables/acp.configurables.yaml) echo C ;;
        *.template.*) echo C ;;
        agent/wiki/*|agent/configurables/*|agent/core/*|agent/routing/*.*) echo B ;;
        *) echo C ;;
    esac
}

# Paths ACP may copy over a project's file. Run in the upstream root.
_acp_shipped_paths() {
    local f
    for f in AGENT.md agent/*.template.* agent/commands/{acp,git}.*.md agent/commands/command.template.md \
        agent/scripts/*.{sh,py,ps1} agent/skills/*.md agent/schemas/* agent/configurables/*.y*ml agent/templates/* \
        agent/index/acp.core.yaml agent/index/*.template.yaml agent/wiki/* agent/core/{constraints,routing}.yml \
        agent/core/*.template.yml agent/routing/{taxonomy.yml,rules.md,config.yml} agent/routing/tasks/route-template.md \
        agent/preferences/acp.{batch-planning,interactive-planning,rapid-prototyping}.yaml \
        agent/{design,milestones,patterns,tasks,specs,clarifications,artifacts,drafts}/*.template.md; do
        case "$f" in */local.*) continue ;; esac
        [ ! -f "$f" ] || printf '%s\n' "$f"
    done
    [ ! -d agent/benchmarks ] || find agent/benchmarks/runner agent/benchmarks/suite -type f 2>/dev/null || true
}

# "blob-id path" for the paths in file $2, read in directory $1. Windows line endings do not count.
# $3 is an empty bare repository: a project's own Git settings (SHA-256, filters, attributes)
# would give other ids, and every file would look customised.
_acp_blob_ids() {
    (cd "$1" && unset GIT_WORK_TREE GIT_INDEX_FILE && export GIT_DIR="$3" GIT_ATTR_NOSYSTEM=1 \
        && git -c core.autocrlf=input -c core.safecrlf=false -c core.attributesFile=/dev/null \
            hash-object --stdin-paths < "$2" 2>/dev/null) \
        | paste -d ' ' - "$2"
}

# Some early versions are no longer in ACP's Git history; their fingerprints are in a list.
_acp_published_early() {
    local list="$1/scripts/acp-published-early.txt" print
    [ -f "$list" ] || return 1
    print="$({ printf '%s\n' "$2"; tr -d '\r' < "$2"; } | { sha256sum 2>/dev/null || shasum -a 256; } | cut -c1-20)"
    grep -qxF "$print $2" "$list"
}

# Fill the lists. Run from the project root, before anything is copied.
acp_detect_customised() {
    local root work line state path f
    root="$(acp_upstream_root)"
    ACP_KEEP="" ACP_REPLACE="" ACP_OUTDATED="" ACP_HISTORY=unknown
    [ -n "$root" ] || return 0
    work="$(mktemp -d)"
    (cd "$root" && _acp_shipped_paths) > "$work/shipped"
    while IFS= read -r f; do
        if [ -f "$f" ]; then printf '%s\n' "$f"; fi
    done < "$work/shipped" > "$work/paths"
    if [ ! -s "$work/paths" ]; then rm -rf "$work"; ACP_HISTORY=known; return 0; fi

    if ! command -v git >/dev/null 2>&1 \
        || ! { git init -q --bare --object-format=sha1 "$work/git" >/dev/null 2>&1 || git init -q --bare "$work/git" >/dev/null 2>&1; } \
        || ! _acp_blob_ids . "$work/paths" "$work/git" > "$work/mine" \
        || ! _acp_blob_ids "$root" "$work/paths" "$work/git" > "$work/new"; then
        while IFS= read -r f; do
            cmp -s "$f" "$root/$f" || printf 'own %s\n' "$f"
        done < "$work/paths" > "$work/result"
    else
        : > "$work/published"
        if [ -n "${ACP_PUBLISHED_FILE:-}" ]; then
            cat "$ACP_PUBLISHED_FILE" > "$work/published"
        elif [ "$(git -C "$root" rev-parse --is-shallow-repository 2>/dev/null)" = false ] \
            && [ -z "$(git -C "$root" rev-parse --show-prefix 2>/dev/null)" ]; then
            git -C "$root" log --format= --raw --no-abbrev --no-renames -m HEAD -- agent AGENT.md 2>/dev/null \
                | awk '/^:/ { print $4, $6 }' > "$work/published" || : > "$work/published"
        fi
        [ ! -s "$work/published" ] || ACP_HISTORY=known
        awk -v pub="$work/published" -v new="$work/new" '
            FILENAME == pub { published[$0] = 1; next }
            FILENAME == new { fresh[$0] = 1; next }
            $0 in fresh { next }
            { id = $1; path = substr($0, length(id) + 2) }
            $0 in published { print "old " path; next }
            { print "own " path }
        ' "$work/published" "$work/new" "$work/mine" > "$work/result"
    fi

    while IFS= read -r line; do
        state="${line%% *}" path="${line#* }"
        if [ "$state" = own ] && _acp_published_early "$root" "$path"; then state=old; fi
        if [ "$state" = old ]; then
            ACP_OUTDATED="${ACP_OUTDATED:+$ACP_OUTDATED
}$path"
        elif [ "${ACP_FORCE:-false}" = true ] || _acp_is_shared_script "$path" \
            || { [ "$ACP_HISTORY" = unknown ] && [ "$(acp_tier_of "$path")" = C ]; }; then
            ACP_REPLACE="${ACP_REPLACE:+$ACP_REPLACE
}$path"
        else
            ACP_KEEP="${ACP_KEEP:+$ACP_KEEP
}$path"
        fi
    done < "$work/result"
    rm -rf "$work"

    [ "${ACP_DIFF_ONLY:-false}" != true ] || return 0
    [ -z "$ACP_REPLACE" ] || while IFS= read -r path; do acp_back_up "$path"; done <<< "$ACP_REPLACE"
}

# Save a project's version of a file that is about to be replaced. It stays out of Git.
acp_back_up() {
    [ -n "${ACP_BACKUP_DIR:-}" ] || ACP_BACKUP_DIR="agent/.acp-backup/$(date +%Y-%m-%d-%H%M%S)"
    mkdir -p "$ACP_BACKUP_DIR/$(dirname "$1")"
    [ -f agent/.acp-backup/.gitignore ] || echo '*' > agent/.acp-backup/.gitignore
    cp "$1" "$ACP_BACKUP_DIR/$1"
}

# Say what happened to the project's changes, and put new versions beside kept files.
acp_report_customised() {
    local root path id kept=agent/.acp-kept record="" new=0 list=""
    root="$(acp_upstream_root)"
    if [ -n "$ACP_KEEP" ]; then
        while IFS= read -r path; do
            [ "$(acp_tier_of "$path")" = C ] || continue
            if ! acp_is_self_repo . && acp_is_self_repo_artifact "$path"; then continue; fi
            list="$list  - $path
"
            [ "${ACP_DIFF_ONLY:-false}" != true ] || continue
            id="$(tr -d '\r' < "$root/$path" | git hash-object --stdin) $path"
            record="$record$id
"
            # Offered before and since removed by the project: do not offer the same version again.
            if [ -f "$kept" ] && grep -qxF "$id" "$kept"; then continue; fi
            cp "$root/$path" "$path.acp-new"
            new=$((new + 1))
        done <<< "$ACP_KEEP"
    fi
    if [ "${ACP_DIFF_ONLY:-false}" != true ]; then
        # A file that is no longer kept needs no offer beside it. Leave one that somebody edited.
        if [ -f "$kept" ]; then
            while IFS=' ' read -r id path; do
                [ "$id" != "#" ] && [ -f "$path.acp-new" ] && ! _acp_in_list "$path" "$ACP_KEEP" || continue
                if [ "$(tr -d '\r' < "$path.acp-new" | git hash-object --stdin)" = "$id" ]; then rm -f "$path.acp-new"; fi
            done < "$kept"
        fi
        if [ -n "$record" ]; then
            printf '# ACP files this project changed, with the ACP version last offered beside them\n%s' "$record" > "$kept"
        else
            rm -f "$kept"
        fi
    fi
    if [ -n "$list" ]; then
        echo ""
        if [ "${ACP_DIFF_ONLY:-false}" = true ]; then
            echo "Your changed ACP files would be kept:"
        else
            echo "Your changed ACP files were kept:"
        fi
        printf '%s' "$list"
        [ "$new" -eq 0 ] || echo "  For $new of them ACP has a newer version, saved beside it as <file>.acp-new. Compare, merge what you want, then delete the .acp-new file."
    fi
    if [ -n "$ACP_REPLACE" ]; then
        echo ""
        if [ "${ACP_DIFF_ONLY:-false}" = true ]; then
            echo "These differ from ACP's version and would be replaced, after a backup:"
        else
            echo "Replaced, with your version saved in $ACP_BACKUP_DIR/:"
        fi
        printf '%s\n' "$ACP_REPLACE" | sed 's/^/  - /'
    fi
}

acp_file_differs_from_upstream() {
    local rel="$1"
    local upstream_root
    upstream_root=$(acp_upstream_root)
    [ -z "$upstream_root" ] && return 1
    local upstream_path="${upstream_root}/${rel}"
    if [ ! -f "$upstream_path" ]; then
        return 1
    fi
    if [ ! -f "$rel" ]; then
        return 0
    fi
    local local_hash upstream_hash
    local_hash=$(acp_sha256_file "$rel")
    upstream_hash=$(acp_sha256_file "$upstream_path")
    [ "$local_hash" != "$upstream_hash" ]
}

acp_identity_is_customized() {
    local identity_file="${1:-agent/core/identity.yml}"
    [ ! -f "$identity_file" ] && return 1
    if grep -q 'YOUR_PROJECT_NAME' "$identity_file" 2>/dev/null; then
        return 1
    fi
    if grep -q 'YOUR_USERNAME' "$identity_file" 2>/dev/null; then
        return 1
    fi
    return 0
}

acp_should_skip_tier_b() {
    local rel="$1"
    if [ "${ACP_FORCE:-false}" = true ]; then
        return 1
    fi
    if [ "${ACP_PRESERVE_PROJECT_CORE:-false}" = true ] && [ -f "$rel" ]; then
        return 0
    fi
    case "$rel" in
        agent/core/identity.yml)
            if acp_identity_is_customized "$rel"; then
                return 0
            fi
            ;;
    esac
    # Never edited, only from an older release
    if _acp_in_list "$rel" "$ACP_OUTDATED"; then return 1; fi
    if [ -f "$rel" ] && acp_file_differs_from_upstream "$rel"; then
        return 0
    fi
    return 1
}

# Tier-aware framework file copy. tier: A | B | C
acp_copy_framework_file() {
    local rel="$1"
    local tier="$2"
    local upstream_root dest_dir
    upstream_root=$(acp_upstream_root)
    local src="${upstream_root}/${rel}"
    case "$rel" in */*) dest_dir="${rel%/*}" ;; *) dest_dir="." ;; esac

    case "$tier" in
        A)
            if [ -f "$rel" ]; then
                if [ "${ACP_DIFF_ONLY:-false}" = true ]; then
                    echo "  ⊘ preserved (tier A): ${rel}"
                fi
                return 0
            fi
            if [ ! -f "$src" ]; then
                return 0
            fi
            [ -d "$dest_dir" ] || mkdir -p "$dest_dir"
            if [ "${ACP_DIFF_ONLY:-false}" = true ]; then
                echo "  + create (tier A): ${rel}"
            else
                cp "$src" "$rel"
                echo "  + created: ${rel}"
            fi
            ;;
        B)
            if acp_should_skip_tier_b "$rel"; then
                if [ "${ACP_DIFF_ONLY:-false}" = true ]; then
                    echo "  ⊘ preserved (tier B): ${rel}"
                else
                    echo "  ⊘ preserved: ${rel}"
                fi
                return 0
            fi
            if [ ! -f "$src" ]; then
                return 0
            fi
            [ -d "$dest_dir" ] || mkdir -p "$dest_dir"
            if [ "${ACP_DIFF_ONLY:-false}" = true ]; then
                echo "  ↻ would update (tier B): ${rel}"
            else
                cp "$src" "$rel"
                echo "  ↻ updated: ${rel}"
            fi
            ;;
        C)
            if [ ! -f "$src" ] || acp_is_kept "$rel"; then
                return 0
            fi
            [ -d "$dest_dir" ] || mkdir -p "$dest_dir"
            if [ "${ACP_DIFF_ONLY:-false}" = true ]; then
                echo "  ↻ would update (tier C): ${rel}"
            else
                cp "$src" "$rel"
                echo "  ↻ updated: ${rel}"
            fi
            ;;
        *)
            echo "WARN: unknown tier '${tier}' for ${rel}" >&2
            return 1
            ;;
    esac
}

# True when target_dir is a checkout of ACP Enhanced itself. identity.yml is not
# evidence: older installers copied the self-repo identity into consumer projects.
# Set ACP_SELF_REPO=true|false to override (CI, tests).
acp_is_self_repo() {
    local origin
    case "${ACP_SELF_REPO:-}" in
        true) return 0 ;;
        false) return 1 ;;
    esac
    origin="$(git -C "${1:-.}" remote get-url origin 2>/dev/null || true)"
    printf '%s\n' "${origin%/}" | grep -qE '[:/]ssucipto/acp-enhanced(\.git)?$'
}

# Files that only make sense inside the ACP Enhanced repo; never ship them.
acp_is_self_repo_artifact() {
    case "${1##*/}" in
        acp.m94-purge-paths.sh|acp.m95-name-scan.sh|acp.private-pack.sh) return 0 ;;
        m95-name-deny.b64|command-e2e-coverage.yaml) return 0 ;;
    esac
    # Coding rules for ACP Enhanced itself; a project has its own in agent/skills/project.md
    case "$1" in
        *agent/skills/commands.md|*agent/skills/crosscut.md|*agent/skills/schemas.md|*agent/skills/scripts.md) return 0 ;;
        *agent/skills/testing.md|*agent/skills/typescript.md|*agent/skills/upstream-sync.md) return 0 ;;
    esac
    return 1
}

# Skill files. A project gets a standards template of its own; ACP's rules for itself
# are not shipped, and a copy from an older release is removed when it was never edited.
# Run from the project root, after acp_detect_customised.
acp_sync_skills() {
    local root rel f self=false
    root="$(acp_upstream_root)"
    if acp_is_self_repo .; then self=true; fi
    for f in "$root"/agent/skills/*.md; do
        [ -f "$f" ] || continue
        rel="agent/skills/${f##*/}"
        case "$rel" in
            */local.*) [ ! -f "$rel" ] || echo "  ⊘ preserved: ${rel}"; continue ;;
        esac
        if [ "$self" = false ] && acp_is_self_repo_artifact "$rel"; then
            if [ ! -f "$rel" ] || [ "$ACP_HISTORY" = unknown ] || acp_is_kept "$rel" || _acp_in_list "$rel" "$ACP_REPLACE"; then continue; fi
            if [ "${ACP_DIFF_ONLY:-false}" = true ]; then
                echo "  - would remove: ${rel} (rules for ACP itself, never edited here)"
            else
                rm -f "$rel"
                echo "  - removed: ${rel} (rules for ACP itself, never edited here)"
            fi
            continue
        fi
        acp_copy_framework_file "$rel" C
    done
    if [ "$self" = false ] && [ ! -f agent/skills/project.md ] && [ -f "$root/agent/skills/project.template.md" ]; then
        if [ "${ACP_DIFF_ONLY:-false}" = true ]; then
            echo "  + would create: agent/skills/project.md"
        else
            mkdir -p agent/skills
            cp "$root/agent/skills/project.template.md" agent/skills/project.md
            echo "  + created: agent/skills/project.md (your coding standards; /acp-init helps to fill it)"
        fi
    fi
}

# The text of an AGENTS.md outside "Who You Are", without the version line.
_acp_agents_rest() {
    awk '{ sub(/\r$/, "") } /^> v[0-9]/ { next } /^## Who You Are/ { off = 1 } /^## Context Loading Protocol/ { off = 0 } !off' "$1"
}

# Write the AGENTS.md of the release that file $1 came from to $2. Fails when that is unknown,
# or when the file has little in common with it.
_acp_agents_base() {
    local root ver
    root="$(acp_upstream_root)"
    ver="$(sed -n 's/^> v\([0-9][0-9.]*\).*/\1/p' "$1" | head -1)"
    [ -n "$ver" ] || return 1
    if grep -q "^> v$ver " "$root/AGENTS.md"; then
        cat "$root/AGENTS.md" > "$2"
    else
        git -C "$root" show "v$ver:AGENTS.md" > "$2" 2>/dev/null || return 1
    fi
    awk '{ sub(/\r$/, "") } NR == FNR { have[$0] = 1; next } /[^ ]/ { all++; if ($0 in have) same++ } END { exit !(all && same * 2 > all) }' "$1" "$2"
}

# True when a project changed AGENTS.md outside "Who You Are". Also when that cannot be known.
_acp_agents_rest_changed() {
    local dest="$1" root old rc=0
    root="$(acp_upstream_root)"
    [ -f "$dest" ] && grep -q '^## Context Loading Protocol' "$dest" || return 1
    [ "$(_acp_agents_rest "$dest")" != "$(_acp_agents_rest "$root/AGENTS.md")" ] || return 1
    old="$(mktemp)"
    if _acp_agents_base "$dest" "$old"; then
        [ "$(_acp_agents_rest "$dest")" != "$(_acp_agents_rest "$old")" ] || rc=1
    fi
    rm -f "$old"
    return "$rc"
}

# Print the lines a project added to file $1 outside "Who You Are", under the heading they
# were found below. Lines already in the text $2 are left out.
_acp_agents_own_lines() {
    local work root
    root="$(acp_upstream_root)"
    [ -f "$1" ] && grep -q '^## Context Loading Protocol' "$1" || return 0
    work="$(mktemp -d)"
    if _acp_agents_base "$1" "$work/base"; then
        printf '%s\n' "$2" > "$work/who"
        _acp_agents_rest "$1" > "$work/rest"
        awk '
            function close_group() { if (fenced) print "```"; fenced = 0; group = 0 }
            { sub(/\r$/, "") }
            FNR == 1 { file++ }
            file < 4 { known[$0] = 1; next }
            /^[ >]*```/ { inside = !inside; opening = $0; if (!inside && fenced) { print "```"; fenced = 0 } next }
            /^[ >]*$/ || $0 == "---" { gap = 1; next }
            !inside && /^#+ / && ($0 in known) { close_group(); heading = $0; sub(/^#+ /, "", heading); next }
            $0 in known { close_group(); gap = 0; next }
            /^## (Who You Are|Context Loading Protocol)/ { next }
            {
                if (!group) { print (any ? "\n" : "") "From \"" (heading ? heading : "the top of the file") "\":\n"; group = any = 1 }
                else if (gap) print ""
                gap = 0
                if (inside && !fenced) { print opening; fenced = 1 }
                print
            }
            END { close_group() }
        ' "$work/base" "$root/AGENTS.md" "$work/who" "$work/rest"
    fi
    rm -rf "$work"
}

# An instruction file written without ACP has no section that updates keep. Print its text,
# with headings that fit below "### Rules of this project".
_acp_foreign_rules() {
    [ -f "$1" ] || return 0
    if grep -q '^## Who You Are' "$1" || grep -q '^## Context Loading Protocol' "$1"; then return 0; fi
    awk '
        { sub(/\r$/, "") }
        /^[ >]*(```|~~~)/ { code = !code }
        !code && /^#+ / { n = match($0, /[^#]/) - 1; $0 = substr("######", 1, n + 3 > 6 ? 6 : n + 3) substr($0, n + 1) }
        !code && /^---[ \t]*$/ { next }
        /[^ \t]/ { found = 1 }
        found { print }
    ' "$1"
}

# True when a "Who You Are" text was written for a project.
_acp_who_is_own() {
    case "$1" in
        ""|*"This project is the ACP protocol itself"*|*"TODO: Add 2-3 sentences"*) return 1 ;;
    esac
    return 0
}

# A project's own "Who You Are" that an older update replaced: from the copies of
# AGENTS.md, else from the project's Git history. Prints the source, then the text.
_acp_find_own_who() {
    local target="$1" file commit text
    for file in CLAUDE.md .github/copilot-instructions.md; do
        [ -f "$target/$file" ] || continue
        text="$(_acp_who_section "$target/$file")"
        if _acp_who_is_own "$text"; then printf '%s\n%s\n' "$file" "$text"; return 0; fi
    done
    command -v git >/dev/null 2>&1 || return 1
    for file in AGENTS.md CLAUDE.md; do
        for commit in $(git -C "$target" log -n 100 --format=%h -- "$file" 2>/dev/null || true); do
            text="$(git -C "$target" show "$commit:./$file" 2>/dev/null | _acp_who_section - || true)"
            if _acp_who_is_own "$text"; then printf 'commit %s\n%s\n' "$commit" "$text"; return 0; fi
        done
    done
    return 1
}

# One paragraph about the project from its identity.yml; nothing when that is not filled in.
_acp_identity_text() {
    [ -f "$1" ] || return 0
    awk '
        { sub(/\r$/, "") }
        /^project:/ { name = $0; sub(/^project:[ \t]*/, "", name); sub(/[ \t]+#.*$/, "", name); gsub(/["\047]/, "", name) }
        /^[^ #]/ { on = 0 }
        on && NF { sub(/^[ \t]+/, ""); text = text (text ? "\n" : "") $0 }
        /^description:/ {
            on = 1; rest = $0; sub(/^description:[ \t]*/, "", rest)
            if (rest !~ /^[|>]/) { gsub(/^["\047]|["\047]$/, "", rest); text = rest }
        }
        END {
            if (name == "" || name ~ /^(YOUR_|agent-context-protocol)/) exit
            if (text ~ /^One or two sentences/) text = ""
            print "This project is **" name "**." (text ? "\n" text : "")
        }
    ' "$1"
}

# Print the "## Who You Are" section of an AGENTS.md, without its closing rule.
_acp_who_section() {
    awk '
        { sub(/\r$/, "") }
        /^## Who You Are/ && !n { on = 1 }
        on && /^## Context Loading Protocol/ { found = 1; on = 0 }
        on { buf[++n] = $0; if ($0 == "---") { last = n; if (!first) first = n } }
        END {
            stop = found ? last : first
            end = stop ? stop - 1 : n
            for (i = 1; i <= end; i++) print buf[i]
            # A line of text directly above "---" would become a heading.
            if (end > 0 && buf[end] !~ /^[[:space:]]*$/) print ""
        }
    ' "$1"
}

# Keep a copy of an instruction file that ACP did not write before replacing it.
_acp_backup_foreign_doc() {
    [ -f "$1" ] || return 0
    if ! grep -q '^## Context Loading Protocol' "$1" && [ ! -e "$1.pre-acp.bak" ]; then
        cp "$1" "$1.pre-acp.bak"
        echo "  ⚠ $(basename "$1") was not an ACP file; your original is saved as $1.pre-acp.bak"
    fi
}

# Refresh AGENTS.md from upstream but keep the project's own "Who You Are".
# CLAUDE.md and copilot-instructions.md become identical copies: only where they
# exist, or always when create_mirrors is true (install).
# Usage: acp_sync_consumer_agents_md <upstream_dir> <target_dir> [create_mirrors]
acp_sync_consumer_agents_md() {
    local src="$1/AGENTS.md" target="$2" create_mirrors="${3:-false}"
    local dest="$2/AGENTS.md" who="" new mirror found about own rules="" lost=""

    if ! grep -q '^## Who You Are' "$src" 2>/dev/null || ! grep -q '^## Context Loading Protocol' "$src"; then
        echo "Warning: ${src} is missing or not an ACP protocol file; AGENTS.md left unchanged" >&2
        return 0
    fi
    if [ "${ACP_DIFF_ONLY:-false}" = true ]; then
        echo "  ↻ would update (tier C): AGENTS.md (your 'Who You Are' section is kept)"
        return 0
    fi

    new="$(mktemp)"
    if acp_is_self_repo "$target"; then
        cp "$src" "$new"
    else
        # The x keeps the blank lines at the end, so an update changes nothing here.
        [ ! -f "$dest" ] || { who="$(_acp_who_section "$dest"; printf x)"; who="${who%x}"; }
        case "$who" in
            ""|*"This project is the ACP protocol itself"*)
                if [ -n "$who" ] && found="$(_acp_find_own_who "$target")"; then
                    who="${found#*$'\n'}"$'\n\n'
                    echo "  ↻ restored: 'Who You Are' in AGENTS.md, from ${found%%$'\n'*}. An older update had replaced it with ACP's own; please check it."
                else
                    [ -z "$who" ] || echo "  ⚠ AGENTS.md: 'Who You Are' described ACP Enhanced, not this project; please check the new text."
                    who="## Who You Are

You are an AI coding assistant working on this project under the
Agent Context Protocol (ACP) Enhanced framework. You have structured
access to persistent project memory, a task routing system, and a
self-improving correction layer.

<!-- TODO: Add 2-3 sentences here describing what this project is -->

"
                fi
                ;;
        esac
        case "$who" in *"<!-- TODO: Add 2-3 sentences"*)
            about="$(_acp_identity_text "$target/agent/core/identity.yml")"
            if [ -n "$about" ]; then
                who="$(printf '%s' "$who" | ABOUT="$about" awk '/^<!-- TODO: Add 2-3 sentences/ { print ENVIRON["ABOUT"]; next } { print }'; printf x)"
                who="${who%x}"
                echo "  ↻ filled in: 'Who You Are' in AGENTS.md, from agent/core/identity.yml"
            fi ;;
        esac
        # Rules a project wrote elsewhere in these files move to the section that updates keep.
        for mirror in AGENTS.md CLAUDE.md .github/copilot-instructions.md; do
            own="$(_acp_foreign_rules "$target/$mirror")"
            case "$rules" in *"$own"*) own="" ;; esac  # the same text in several files
            [ -n "$own" ] || own="$(_acp_agents_own_lines "$target/$mirror" "$who$rules")"
            [ -z "$own" ] || rules="${rules:+$rules$'\n\n'}$own"
        done
        if [ -n "$rules" ]; then
            case "$who" in *"### Rules of this project"*) ;; *) who="$who### Rules of this project"$'\n\n' ;; esac
            who="$who$rules"$'\n\n'
            echo "  ↻ moved: your own rules elsewhere in AGENTS.md or its copies are now in 'Who You Are', under 'Rules of this project'. Please check that they still fit."
        fi
        {
            awk '/^## Who You Are/ { exit } { print }' "$src"
            printf '%s---\n\n' "$who"
            awk '/^## Context Loading Protocol/ { on = 1 } on' "$src"
        } > "$new"
    fi

    _acp_backup_foreign_doc "$dest"
    if ! acp_is_self_repo "$target"; then
        for mirror in AGENTS.md CLAUDE.md .github/copilot-instructions.md; do
            [ -f "$target/$mirror" ] || continue
            if _acp_agents_rest_changed "$target/$mirror" \
                || { [ "$mirror" != AGENTS.md ] && [ -f "$dest" ] && grep -q '^## Who You Are' "$target/$mirror" \
                    && [ "$(_acp_who_section "$target/$mirror")" != "$(_acp_who_section "$dest")" ]; }; then
                [ -n "${ACP_BACKUP_DIR:-}" ] || ACP_BACKUP_DIR="agent/.acp-backup/$(date +%Y-%m-%d-%H%M%S)"
                (cd "$target" && acp_back_up "$mirror")
                lost="$lost $mirror"
            fi
        done
        [ -z "$lost" ] || echo "  ⚠ Changed by this project, so saved in $ACP_BACKUP_DIR/ before the refresh:$lost. Updates keep only 'Who You Are'."
    fi
    cat "$new" > "$dest"
    rm -f "$new"
    for mirror in CLAUDE.md .github/copilot-instructions.md; do
        [ "$create_mirrors" = true ] || [ -f "$target/$mirror" ] || continue
        mkdir -p "$(dirname "$target/$mirror")"
        _acp_backup_foreign_doc "$target/$mirror"
        cp "$dest" "$target/$mirror"
    done
    echo "  ↻ updated: AGENTS.md (project 'Who You Are' section kept)"
}

# identity.yml without the parts that differ between ACP releases.
_acp_identity_fingerprint() {
    tr -d '\r' < "$1" | grep -vE '^version:|^team_members:|^ *#|^ *$|^  - [^ ]+@[^ ]+$' || true
}

# Create agent/core files a consumer owns from the neutral *.template.yml, and
# replace an untouched copy of ACP Enhanced's own identity. Run from the project root.
acp_sync_consumer_core() {
    local root rel tmpl identity="agent/core/identity.yml"
    root="$(acp_upstream_root)"
    if acp_is_self_repo .; then
        acp_copy_framework_file "$identity" B
        acp_copy_framework_file agent/core/network_whitelist.yml B
        return 0
    fi

    if [ -f "$identity" ] && grep -qE '^repo:.*ssucipto/acp-enhanced' "$identity"; then
        if [ -f "$root/$identity" ] && [ -f "$root/agent/core/identity.template.yml" ] \
            && [ "$(_acp_identity_fingerprint "$identity")" = "$(_acp_identity_fingerprint "$root/$identity")" ]; then
            if [ "${ACP_DIFF_ONLY:-false}" = true ]; then
                echo "  ↻ would replace: ${identity} (it describes ACP Enhanced, not this project)"
            else
                cp "$root/agent/core/identity.template.yml" "$identity"
                echo "  ↻ replaced: ${identity} described ACP Enhanced, not this project — fill in your details"
            fi
        else
            echo "Warning: ${identity} still contains ACP Enhanced's own details. Please correct:" >&2
            grep -nE '^repo:.*ssucipto/acp-enhanced|^project:[[:space:]]*agent-context-protocol|^team_members:|^  - [^ ]+@[^ ]+' "$identity" >&2 || true
        fi
    fi

    # Setup before v6.44.0 wrote smaller limits than AGENTS.md names. Values that a
    # project chose itself stay.
    rel=agent/core/constraints.yml
    if [ -f "$rel" ] && [ "$(tr -d ' \r' < "$rel" | grep -cxE 'layer1_max_tokens:300|layer2_max_tokens:500|layer3_max_tokens:2000|total_max_tokens:2800')" = 4 ]; then
        if [ "${ACP_DIFF_ONLY:-false}" = true ]; then
            echo "  ↻ would update: context limits in ${rel}"
        else
            tmpl="$(mktemp)"
            sed -e 's/layer1_max_tokens: 300/layer1_max_tokens: 500/' -e 's/layer2_max_tokens: 500/layer2_max_tokens: 1000/' \
                -e 's/layer3_max_tokens: 2000/layer3_max_tokens: 3500/' -e 's/total_max_tokens: 2800/total_max_tokens: 5000/' "$rel" > "$tmpl"
            cat "$tmpl" > "$rel"; rm -f "$tmpl"
            echo "  ↻ updated: context limits in ${rel}, now as in AGENTS.md"
        fi
    fi

    for rel in "$identity" agent/core/network_whitelist.yml; do
        tmpl="${rel%.yml}.template.yml"
        if [ -f "$rel" ]; then
            echo "  ⊘ preserved: ${rel}"
        elif [ ! -f "$root/$tmpl" ]; then
            echo "Warning: upstream has no ${tmpl}; ${rel} not created" >&2
        elif [ "${ACP_DIFF_ONLY:-false}" = true ]; then
            echo "  + would create: ${rel}"
        else
            mkdir -p agent/core
            cp "$root/$tmpl" "$rel"
            echo "  + created: ${rel} (from template)"
        fi
    done
}

# Create agent/progress.yaml from the template, with the project's name and today's date.
# An existing file is never touched. Usage: acp_create_progress [target_dir]
acp_create_progress() {
    local target="${1:-.}" name="" tmpl
    local file="$target/agent/progress.yaml"
    tmpl="$(acp_upstream_root)/agent/progress.template.yaml"
    [ -f "$tmpl" ] || tmpl="$target/agent/progress.template.yaml"
    if [ -e "$file" ] || [ ! -f "$tmpl" ]; then return 0; fi
    if [ "${ACP_DIFF_ONLY:-false}" = true ]; then
        echo "  + would create: agent/progress.yaml"
        return 0
    fi
    name="$(sed -n 's/^project:[[:space:]]*\([^#]*\).*/\1/p' "$target/agent/core/identity.yml" 2>/dev/null | tr -d "\r\"'" | sed 's/[[:space:]]*$//' | head -1 || true)"
    case "$name" in ""|YOUR_*) name="$(basename "$(cd "$target" && pwd)")" ;; esac
    name="$(printf '%s' "$name" | sed 's/[\"]//g')"
    # Quote only what YAML could read as something other than text.
    if [[ ! "$name" =~ ^[A-Za-z][A-Za-z0-9._\ -]*$ || "$name" =~ ^([Tt]rue|[Ff]alse|[Yy]es|[Nn]o|[Oo]n|[Oo]ff|[Nn]ull)$ ]]; then
        name="\"$name\""
    fi
    ACP_NAME="$name" ACP_DAY="$(date +%Y-%m-%d)" awk '
        /^  name: project-name/ { print "  name: " ENVIRON["ACP_NAME"]; next }
        /^  started: YYYY-MM-DD/ { print "  started: " ENVIRON["ACP_DAY"]; next }
        { print }
    ' "$tmpl" > "$file"
    echo "  + created: agent/progress.yaml (your plan; /acp-plan fills it)"
}

# Create agent/.gitignore. An existing one is only commented on: files a project kept
# private must not become part of its Git history because of an update.
# Usage: acp_create_agent_gitignore [target_dir]
acp_create_agent_gitignore() {
    local file="${1:-.}/agent/.gitignore"
    if [ -f "$file" ]; then
        if grep -qxE '(milestones|tasks)/\*\*' "$file" && ! acp_is_self_repo "${1:-.}"; then
            echo "Note: agent/.gitignore ignores milestones/ or tasks/. Older installs added this; remove those lines to commit your plans."
        fi
        if ! grep -q 'handoff-' "$file" && ! acp_is_self_repo "${1:-.}"; then
            echo "Note: handoffs and project preferences are not shared through Git in this project."
            echo "  To share them, see 'What your team shares' in the User Guide:"
            echo "  https://github.com/ssucipto/acp-enhanced/blob/mainline/docs/USER-GUIDE.md#what-your-team-shares"
        fi
        return 0
    fi
    [ "${ACP_DIFF_ONLY:-false}" != true ] || return 0
    cat > "$file" << 'EOF'
# Agent Context Protocol - Local Files
# These files stay on your computer. Everything else in agent/ is shared through Git.

clarifications/
drafts/**
!drafts/.gitkeep
!drafts/draft.template.md

# Settings: the project's own defaults and the presets are shared
preferences/*
!preferences/*.default.yaml
!preferences/acp.batch-planning.yaml
!preferences/acp.interactive-planning.yaml
!preferences/acp.rapid-prototyping.yaml

# Reports stay local; handoffs are shared, so a colleague can continue the work
reports/**
!reports/.gitkeep
!reports/README.md
!reports/handoff-*.md
reports/HANDOFF-LATEST.md
feedback/**
!feedback/.gitkeep
!feedback/README.md

# Machine-local session state and notes
sessions/**
!sessions/.gitkeep
!sessions/README.md
progress.local.yaml

# Personal e-mail addresses for the author check (IG-37)
team.local.yml
EOF
    echo "  + created: agent/.gitignore"
}

# Copy every upstream script, except self-repo tools for a consumer.
# The scripts a project needs, one per line: those bound to its commands in package.yaml,
# without the experimental ones unless the third argument is true or the project already
# has the command. Usage: acp_required_scripts package.yaml path/to/commands/ [true|false]
acp_required_scripts() {
    [ -f "$1" ] || return 0
    awk -v with_exp="${3:-false}" -v dir="$2" '
    /^  commands:/ { section = "c"; next }
    /^  scripts:/  { section = "s"; next }
    /^  [a-z_]+:/  { section = ""; next }
    /^[a-z]/       { section = "" }
    $1 == "-" && $2 == "name:" { item = $3; if (section == "c") cmds[++nc] = item; in_list = 0; next }
    section != "" && $1 == "experimental:" && $2 == "true" { experimental[item] = 1; next }
    section == "c" && $1 == "scripts:" { in_list = 1; next }
    section == "c" && in_list && $1 == "-" { bound[item] = bound[item] " " $2; next }
    section == "c" && NF && $1 !~ /^#/ { in_list = 0 }
    END {
        for (i = 1; i <= nc; i++) {
            allowed = (with_exp == "true")
            if (experimental[cmds[i]] && !allowed) {
                if ((getline line < (dir cmds[i])) <= 0) continue
                close(dir cmds[i])
                allowed = 1
            }
            n = split(bound[cmds[i]], list, " ")
            for (j = 1; j <= n; j++) {
                if (experimental[list[j]] && !allowed) continue
                if (seen[list[j]]++) continue
                print list[j]
            }
        }
    }
    ' "$1"
}

# The empty list of findings that audits, reviews and imports add to
acp_create_findings_file() {
    [ ! -e "$1/agent/memory/audit-carryovers.md" ] || return 0
    mkdir -p "$1/agent/memory"
    printf '%s\n' '# Open findings of audits, reviews and scans. Read at the start of a session.' \
        '# Set status to fixed when a fix is applied. The fields are described in agent/commands/acp.audit.md.' \
        '' 'carryovers: []' > "$1/agent/memory/audit-carryovers.md"
}

# Framework scripts for an update: the same choice as a new installation, plus those already here.
# Without package.yaml, all of them. Usage: acp_copy_all_scripts project-folder [with experimental]
acp_copy_all_scripts() {
    local target="$1" f self=false files=() needed=""
    if acp_is_self_repo "$target"; then self=true; fi
    [ "$self" = true ] || needed=" $(acp_required_scripts "$(acp_upstream_root)/package.yaml" "$target/agent/commands/" "${2:-false}" | tr '\n' ' ')"
    for f in "$(acp_upstream_root)"/agent/scripts/*.{sh,py,ps1}; do
        [ -f "$f" ] || continue
        if [ "$self" = false ] && acp_is_self_repo_artifact "$f"; then continue; fi
        if [ -n "${needed// /}" ] && [ ! -f "$target/agent/scripts/${f##*/}" ]; then
            case "$needed" in *" ${f##*/} "*) ;; *) continue ;; esac
        fi
        if acp_is_kept "agent/scripts/${f##*/}"; then continue; fi
        files+=("$f")
    done
    [ ${#files[@]} -eq 0 ] || cp "${files[@]}" "$target/agent/scripts/"
}

# Every framework file shared by install and update, apart from commands, scripts,
# skills, routing, core and AGENTS.md. Run from the project root.
acp_sync_framework_assets() {
    local root f rel tier self=false
    root="$(acp_upstream_root)"
    if acp_is_self_repo .; then self=true; fi

    # Keeps LF line endings in a Windows checkout. A project's own file stays.
    acp_copy_framework_file agent/.gitattributes A

    for f in "$root"/agent/{design,milestones,patterns,tasks,specs,clarifications,artifacts,drafts}/*.template.md \
        "$root"/agent/{progress,manifest,package,driver}.template.yaml \
        "$root"/agent/core/*.template.yml "$root"/agent/upstream-delta.template.yml \
        "$root"/agent/index/acp.core.yaml "$root"/agent/index/*.template.yaml \
        "$root"/agent/preferences/acp.{batch-planning,interactive-planning,rapid-prototyping}.yaml \
        "$root"/agent/templates/*.template* \
        "$root"/agent/schemas/* "$root"/agent/configurables/*.y*ml "$root"/agent/wiki/*; do
        [ -f "$f" ] || continue
        rel="${f#"$root"/}"
        if [ "$self" = false ] && acp_is_self_repo_artifact "$rel"; then continue; fi
        tier=C
        case "$rel" in
            agent/wiki/local.*) continue ;;
            agent/wiki/integrity-rules.md|agent/wiki/exec-host.md|agent/wiki/cross-agent-handoff.md) ;;
            agent/wiki/coderabbit-local-thorough-review.md) ;;
            agent/wiki/*) tier=B ;;
            agent/configurables/acp.configurables.yaml) ;;
            agent/configurables/*) tier=B ;;  # ci/pr/smoke settings are edited per project
        esac
        acp_copy_framework_file "$rel" "$tier"
    done
}

# Portable basename list (no xargs — Windows Git Bash safe)
acp_list_basenames() {
    local dir="$1"
    local pattern="$2"
    local f
    for f in "$dir"/$pattern; do
        [ -e "$f" ] || continue
        basename "$f"
    done
}

# Tier D: merge acp-core version block only — never cat > whole manifest
acp_merge_manifest_acp_core() {
    local version="$1"
    local manifest="${2:-agent/manifest.yaml}"
    local source_url="${3:-https://github.com/ssucipto/acp-enhanced.git}"
    local update_date
    update_date=$(get_timestamp)

    if [ ! -f "$manifest" ]; then
        cat > "$manifest" <<EOF
# ACP Package Manifest
# Tracks installed packages and their versions

packages:
  acp-core:
    source: ${source_url}
    package_version: ${version}
    installed_at: ${update_date}
    updated_at: ${update_date}

manifest_version: 1.0.0
last_updated: ${update_date}
EOF
        return 0
    fi

    if grep -q '^  acp-core:' "$manifest" 2>/dev/null; then
        local has_source=0
        awk '/^  acp-core:/ { on = 1; next } on && /^ ? ?[^ ]/ { exit } on && /^    source:/ { found = 1 } END { exit !found }' \
            "$manifest" && has_source=1
        awk -v ver="$version" -v dt="$update_date" -v src="$source_url" -v has_source="$has_source" '
            /^packages:[[:space:]]*\{\}/ { print "packages:"; next }  # repair older installs
            /^  acp-core:/ { in_core=1; print; if (!has_source) print "    source: " src; next }
            in_core && /^ ? ?[^ ]/ { in_core=0 }  # next package or top-level key
            in_core && /^    source:/ { print "    source: " src; next }
            in_core && /^    package_version:/ { sub(/package_version: .*/, "package_version: " ver) }
            in_core && /^    updated_at:/ { sub(/updated_at: .*/, "updated_at: " dt); in_core=0 }
            { print }
        ' "$manifest" > "${manifest}.tmp" && mv "${manifest}.tmp" "$manifest"
    else
        awk -v ver="$version" -v dt="$update_date" -v src="$source_url" '
            /^packages:/ && !inserted {
                print "packages:"  # drop the "{}" of an empty manifest
                print "  acp-core:"
                print "    source: " src
                print "    package_version: " ver
                print "    installed_at: " dt
                print "    updated_at: " dt
                inserted=1
                next
            }
            { print }
        ' "$manifest" > "${manifest}.tmp" && mv "${manifest}.tmp" "$manifest"
    fi

    if grep -q '^last_updated:' "$manifest" 2>/dev/null; then
        _sed_i "s/^last_updated: .*/last_updated: ${update_date}/" "$manifest"
    else
        printf '\nlast_updated: %s\n' "$update_date" >> "$manifest"
    fi
}

# Install path: refresh acp-core files list while preserving other packages
acp_install_manifest_acp_core() {
    local target_dir="$1"
    local version="$2"
    local manifest="${target_dir}/agent/manifest.yaml"
    local install_date
    install_date=$(get_timestamp)
    local source_url="https://github.com/ssucipto/acp-enhanced.git"

    local cmd_block="" pat_block="" des_block="" name
    while IFS= read -r name; do
        [ -z "$name" ] && continue
        cmd_block="${cmd_block}        - name: ${name}"$'\n'
    done < <(acp_list_basenames "${target_dir}/agent/commands" "acp.*.md"; acp_list_basenames "${target_dir}/agent/commands" "git.*.md")
    while IFS= read -r name; do
        [ -z "$name" ] && continue
        pat_block="${pat_block}        - name: ${name}"$'\n'
    done < <(acp_list_basenames "${target_dir}/agent/patterns" "*.template.md")
    while IFS= read -r name; do
        [ -z "$name" ] && continue
        des_block="${des_block}        - name: ${name}"$'\n'
    done < <(acp_list_basenames "${target_dir}/agent/design" "*.template.md")

    local has_other_packages=false
    if [ -f "$manifest" ]; then
        acp_merge_manifest_acp_core "$version" "$manifest" "$source_url"
        return 0
    fi

    cat > "$manifest" <<EOF
# ACP Package Manifest
# Tracks installed packages and their versions

packages:
  acp-core:
    source: ${source_url}
    package_version: ${version}
    installed_at: ${install_date}
    updated_at: ${install_date}
    files:
      commands:
${cmd_block}      patterns:
${pat_block}      designs:
${des_block}
manifest_version: 1.0.0
last_updated: ${install_date}
EOF
}

# acp_in_list <item> [list...]
# Exact membership test. Safe for empty arrays on Bash 3.2 when called with
# ${arr[@]+"${arr[@]}"}, and has no pipe for pipefail to misreport.
acp_in_list() {
    local item="$1" entry
    shift
    for entry in "$@"; do
        [ "$entry" != "$item" ] || return 0
    done
    return 1
}

# acp_retire_legacy_agent_dir <project_dir>
# Drop .agent/ after migration, or keep it renamed when files remain that were
# not migrated (unknown files, or ones agent/ already has).
acp_retire_legacy_agent_dir() {
    local old="$1/.agent" kept="$1/.agent.pre-acp.bak" n=1
    if [ -z "$(find "$old" ! -type d 2>/dev/null)" ]; then
        rm -rf "$old"
        echo "✓ Legacy .agent/ merged and removed"
        return 0
    fi
    while [ -e "$kept" ]; do n=$((n + 1)); kept="$1/.agent.pre-acp.bak$n"; done
    mv "$old" "$kept"
    echo "⚠ Legacy .agent/ had files that were not migrated; they are kept in $(basename "$kept")/"
}

# True when package.yaml marks this entry of a section experimental. Reads only that
# entry: the flag of the next one is not its own.
# Usage: acp_is_experimental_file package.yaml type name   (type: commands, designs, ...)
acp_is_experimental_file() {
    local type="$2"
    case "$type" in design) type=designs ;; index) type=indices ;; esac
    [ -f "$1" ] || return 1
    awk -v type="$type" -v name="$3" '
        { gsub(/["\047\r]/, "") }
        /^[^[:space:]#]/ { section = 0 }
        /^  [A-Za-z_]+:/ { section = ($1 == type ":"); depth = 0; current = 0; next }
        !section { next }
        $1 == "-" {
            match($0, /^ */)
            if (!depth) depth = RLENGTH + 1
            if (RLENGTH + 1 != depth) next
            current = ($2 == "name:" && $3 == name)
            next
        }
        $1 == "name:" { current = ($2 == name) }
        current && $1 == "experimental:" && $2 == "true" { found = 1 }
        END { exit !found }
    ' "$1"
}

# True when package.yaml marks the command experimental.
acp_is_experimental_command() {
    [ -f "$1" ] || return 1
    awk -v name="$2" '
        $1 == "-" && $2 == "name:" { current = ($3 == name); next }
        current && $1 == "experimental:" && $2 == "true" { found = 1 }
        END { exit !found }
    ' "$1"
}
