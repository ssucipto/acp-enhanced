#!/bin/bash

# Agent Context Protocol (ACP) Package Info Script
# Shows detailed information about an installed package

set -euo pipefail
trap 'echo "[acp.package-info] Error on line $LINENO" >&2; exit 1' ERR
trap 'echo "ERROR: $(basename "$0") failed at line $LINENO -- check output above for details." >&2; exit 1' ERR

# Source common utilities
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
. "${SCRIPT_DIR}/acp.common.sh"

# Initialize colors
init_colors

# Parse arguments
GLOBAL_MODE=false
PACKAGE_NAME=""

while [[ $# -gt 0 ]]; do
    case $1 in
        --global|-g)
            GLOBAL_MODE=true
            shift
            ;;
        *)
            PACKAGE_NAME="$1"
            shift
            ;;
    esac
done

if [ -z "$PACKAGE_NAME" ]; then
    echo "${RED}Error: Package name required${NC}"
    echo "Usage: $0 [--global] <package-name>"
    echo ""
    echo "Example: $0 firebase"
    echo "Example: $0 --global firebase"
    echo ""
    echo "To see installed packages: ./agent/scripts/acp.package-list.sh [--global]"
    exit 1
fi

# Determine manifest file based on mode
if [ "$GLOBAL_MODE" = true ]; then
    MANIFEST_FILE="$(acp_resolve_global_manifest)"
    echo "${BLUE}📦 Global Package Information:${NC}"
else
    MANIFEST_FILE="./agent/manifest.yaml"
    echo "${BLUE}📦 Package Information:${NC}"
fi
echo ""

# Check if manifest exists
if [ ! -f "$MANIFEST_FILE" ]; then
    if [ "$GLOBAL_MODE" = true ]; then
        die "No global manifest found. No global packages installed."
    else
        die "No manifest found. No packages installed."
    fi
fi
[ "$GLOBAL_MODE" = false ] || acp_enter_global || exit 1

acp_use_lf "$MANIFEST_FILE" || exit 1

# Source YAML parser
source_yaml_parser

# Check if package is installed
if ! package_exists "$PACKAGE_NAME" "$MANIFEST_FILE"; then
    die "Package not installed: $PACKAGE_NAME"
fi

# Get package metadata
version=$(awk -v pkg="$PACKAGE_NAME" '
    $0 ~ "^  " pkg ":" { in_pkg=1; next }
    in_pkg && /^  [a-z]/ { in_pkg=0 }
    in_pkg && /^    package_version:/ { print $2; exit }
' "$MANIFEST_FILE")

source_url=$(awk -v pkg="$PACKAGE_NAME" '
    $0 ~ "^  " pkg ":" { in_pkg=1; next }
    in_pkg && /^  [a-z]/ { in_pkg=0 }
    in_pkg && /^    source:/ { print $2; exit }
' "$MANIFEST_FILE")

commit_hash=$(awk -v pkg="$PACKAGE_NAME" '
    $0 ~ "^  " pkg ":" { in_pkg=1; next }
    in_pkg && /^  [a-z]/ { in_pkg=0 }
    in_pkg && /^    commit:/ { print $2; exit }
' "$MANIFEST_FILE")

installed_at=$(awk -v pkg="$PACKAGE_NAME" '
    $0 ~ "^  " pkg ":" { in_pkg=1; next }
    in_pkg && /^  [a-z]/ { in_pkg=0 }
    in_pkg && /^    installed_at:/ { print $2; exit }
' "$MANIFEST_FILE")

updated_at=$(awk -v pkg="$PACKAGE_NAME" '
    $0 ~ "^  " pkg ":" { in_pkg=1; next }
    in_pkg && /^  [a-z]/ { in_pkg=0 }
    in_pkg && /^    updated_at:/ { print $2; exit }
' "$MANIFEST_FILE")

# Get location for global packages
location=""
if [ "$GLOBAL_MODE" = true ]; then
    location=$(awk -v pkg="$PACKAGE_NAME" '
        $0 ~ "^  " pkg ":" { in_pkg=1; next }
        in_pkg && /^  [a-z]/ { in_pkg=0 }
        in_pkg && /^    location:/ { print $2; exit }
    ' "$MANIFEST_FILE")
fi

# Display header
echo "${BLUE}📦 $PACKAGE_NAME${NC} (${GREEN}$version${NC})"
echo ""
if [ "$GLOBAL_MODE" = true ] && [ -n "$location" ]; then
    echo "${BLUE}Location:${NC} $location"
fi
echo "${BLUE}Source:${NC} $source_url"
echo "${BLUE}Commit:${NC} $commit_hash"
echo "${BLUE}Installed:${NC} $installed_at"
if [ "$installed_at" != "$updated_at" ]; then
    echo "${BLUE}Updated:${NC} $updated_at"
fi
echo ""

# Get installed files by type
patterns_files=$(awk -v pkg="$PACKAGE_NAME" '
    BEGIN { in_pkg=0; in_patterns=0 }
    $0 ~ "^  " pkg ":" { in_pkg=1; next }
    in_pkg && /^  [a-z]/ { in_pkg=0 }
    in_pkg && /^      patterns:/ { in_patterns=1; next }
    in_patterns && /^      [a-z]/ { in_patterns=0 }
    in_patterns && /^        - name:/ { print $3 }
' "$MANIFEST_FILE")

commands_files=$(awk -v pkg="$PACKAGE_NAME" '
    BEGIN { in_pkg=0; in_commands=0 }
    $0 ~ "^  " pkg ":" { in_pkg=1; next }
    in_pkg && /^  [a-z]/ { in_pkg=0 }
    in_pkg && /^      commands:/ { in_commands=1; next }
    in_commands && /^      [a-z]/ { in_commands=0 }
    in_commands && /^        - name:/ { print $3 }
' "$MANIFEST_FILE")

designs_files=$(awk -v pkg="$PACKAGE_NAME" '
    BEGIN { in_pkg=0; in_designs=0 }
    $0 ~ "^  " pkg ":" { in_pkg=1; next }
    in_pkg && /^  [a-z]/ { in_pkg=0 }
    in_pkg && /^      designs:/ { in_designs=1; next }
    in_designs && /^      [a-z]/ { in_designs=0 }
    in_designs && /^        - name:/ { print $3 }
' "$MANIFEST_FILE")

indices_files=$(awk -v pkg="$PACKAGE_NAME" '
    BEGIN { in_pkg=0; in_indices=0 }
    $0 ~ "^  " pkg ":" { in_pkg=1; next }
    in_pkg && /^  [a-z]/ { in_pkg=0 }
    in_pkg && /^      indices:/ { in_indices=1; next }
    in_indices && /^      [a-z]/ { in_indices=0 }
    in_indices && /^        - name:/ { print $3 }
' "$MANIFEST_FILE")

scripts_files=$(awk -v pkg="$PACKAGE_NAME" '
    $0 ~ "^  " pkg ":" { in_pkg=1; next }
    in_pkg && /^  [a-z]/ { in_pkg=0 }
    in_pkg && /^      [a-z]/ { in_scripts = ($1 == "scripts:"); next }
    in_pkg && in_scripts && /^        - name:/ { print $3 }
' "$MANIFEST_FILE")

# Files installed into the project: name|target
template_entries=$(awk -v pkg="$PACKAGE_NAME" '
    $0 ~ "^  " pkg ":" { in_pkg=1; next }
    in_pkg && /^  [a-z]/ { in_pkg=0 }
    in_pkg && /^      [a-z]/ { in_files = ($1 == "files:"); next }
    in_pkg && in_files && /^        - name:/ { name=$3 }
    in_pkg && in_files && /^          target:/ { $1=""; gsub(/^ +/, ""); print name "|" $0 }
' "$MANIFEST_FILE")

# Count files (grep -c . || echo 0 yields "0\n0" on empty input — avoid)
if [ -n "$patterns_files" ]; then patterns_count=$(echo "$patterns_files" | wc -l | tr -d ' '); else patterns_count=0; fi
if [ -n "$commands_files" ]; then commands_count=$(echo "$commands_files" | wc -l | tr -d ' '); else commands_count=0; fi
if [ -n "$designs_files" ]; then designs_count=$(echo "$designs_files" | wc -l | tr -d ' '); else designs_count=0; fi
if [ -n "$indices_files" ]; then indices_count=$(echo "$indices_files" | wc -l | tr -d ' '); else indices_count=0; fi
if [ -n "$scripts_files" ]; then scripts_count=$(echo "$scripts_files" | wc -l | tr -d ' '); else scripts_count=0; fi
if [ -n "$template_entries" ]; then templates_count=$(echo "$template_entries" | wc -l | tr -d ' '); else templates_count=0; fi
total_files=$((patterns_count + commands_count + designs_count + indices_count + scripts_count + templates_count))

echo "${BLUE}Contents:${NC}"
echo ""

# Display patterns
if [ "$patterns_count" -gt 0 ]; then
    echo "  ${GREEN}Patterns ($patterns_count):${NC}"
    for file in $patterns_files; do
        file_version=$(awk -v pkg="$PACKAGE_NAME" -v name="$file" '
            BEGIN { in_pkg=0; in_patterns=0; in_file=0 }
            $0 ~ "^  " pkg ":" { in_pkg=1; next }
            in_pkg && /^  [a-z]/ { in_pkg=0 }
            in_pkg && /^      patterns:/ { in_patterns=1; next }
            in_patterns && /^      [a-z]/ { in_patterns=0 }
            in_patterns && /^        - name:/ {
                if ($3 == name) { in_file=1 }
                else { in_file=0 }
                next
            }
            in_file && /^          version:/ { print $2; exit }
        ' "$MANIFEST_FILE")
        
        # Check if modified
        if is_file_modified "$PACKAGE_NAME" "patterns" "$file"; then
            echo "    - $file (v$file_version) ${YELLOW}[MODIFIED]${NC}"
        else
            echo "    - $file (v$file_version)"
        fi
    done
    echo ""
fi

# Display commands
if [ "$commands_count" -gt 0 ]; then
    echo "  ${GREEN}Commands ($commands_count):${NC}"
    for file in $commands_files; do
        file_version=$(awk -v pkg="$PACKAGE_NAME" -v name="$file" '
            BEGIN { in_pkg=0; in_commands=0; in_file=0 }
            $0 ~ "^  " pkg ":" { in_pkg=1; next }
            in_pkg && /^  [a-z]/ { in_pkg=0 }
            in_pkg && /^      commands:/ { in_commands=1; next }
            in_commands && /^      [a-z]/ { in_commands=0 }
            in_commands && /^        - name:/ {
                if ($3 == name) { in_file=1 }
                else { in_file=0 }
                next
            }
            in_file && /^          version:/ { print $2; exit }
        ' "$MANIFEST_FILE")
        
        # Check if modified
        if is_file_modified "$PACKAGE_NAME" "commands" "$file"; then
            echo "    - $file (v$file_version) ${YELLOW}[MODIFIED]${NC}"
        else
            echo "    - $file (v$file_version)"
        fi
    done
    echo ""
fi

# Display designs
if [ "$designs_count" -gt 0 ]; then
    echo "  ${GREEN}Designs ($designs_count):${NC}"
    for file in $designs_files; do
        file_version=$(awk -v pkg="$PACKAGE_NAME" -v name="$file" '
            BEGIN { in_pkg=0; in_designs=0; in_file=0 }
            $0 ~ "^  " pkg ":" { in_pkg=1; next }
            in_pkg && /^  [a-z]/ { in_pkg=0 }
            in_pkg && /^      designs:/ { in_designs=1; next }
            in_designs && /^      [a-z]/ { in_designs=0 }
            in_designs && /^        - name:/ {
                if ($3 == name) { in_file=1 }
                else { in_file=0 }
                next
            }
            in_file && /^          version:/ { print $2; exit }
        ' "$MANIFEST_FILE")
        
        # Check if modified
        if is_file_modified "$PACKAGE_NAME" "designs" "$file"; then
            echo "    - $file (v$file_version) ${YELLOW}[MODIFIED]${NC}"
        else
            echo "    - $file (v$file_version)"
        fi
    done
    echo ""
fi

if [ "$indices_count" -gt 0 ]; then
    echo "  ${GREEN}Indices ($indices_count):${NC}"
    for file in $indices_files; do
        if is_file_modified "$PACKAGE_NAME" "indices" "$file"; then
            echo "    - $file (agent/index/$file) ${YELLOW}[MODIFIED]${NC}"
        else
            echo "    - $file (agent/index/$file)"
        fi
    done
    echo ""
fi

if [ "$scripts_count" -gt 0 ]; then
    echo "  ${GREEN}Scripts ($scripts_count):${NC}"
    for file in $scripts_files; do
        if is_file_modified "$PACKAGE_NAME" "scripts" "$file"; then
            echo "    - $file (agent/scripts/$file) ${YELLOW}[MODIFIED]${NC}"
        else
            echo "    - $file (agent/scripts/$file)"
        fi
    done
    echo ""
fi

if [ "$templates_count" -gt 0 ]; then
    echo "  ${GREEN}Project files ($templates_count):${NC}"
    while IFS='|' read -r file target; do
        if is_template_file_modified "$PACKAGE_NAME" "$file" "$target"; then
            echo "    - $file ($target) ${YELLOW}[MODIFIED]${NC}"
        else
            echo "    - $file ($target)"
        fi
    done <<< "$template_entries"
    echo ""
fi

# Count modified files
modified_count=0
for file in $patterns_files; do
    if is_file_modified "$PACKAGE_NAME" "patterns" "$file"; then
        modified_count=$((modified_count + 1))
    fi
done
for file in $commands_files; do
    if is_file_modified "$PACKAGE_NAME" "commands" "$file"; then
        modified_count=$((modified_count + 1))
    fi
done
for file in $designs_files; do
    if is_file_modified "$PACKAGE_NAME" "designs" "$file"; then
        modified_count=$((modified_count + 1))
    fi
done

for file in $indices_files; do
    if is_file_modified "$PACKAGE_NAME" "indices" "$file"; then
        modified_count=$((modified_count + 1))
    fi
done
for file in $scripts_files; do
    if is_file_modified "$PACKAGE_NAME" "scripts" "$file"; then
        modified_count=$((modified_count + 1))
    fi
done
while IFS='|' read -r file target; do
    [ -n "$file" ] || continue
    if is_template_file_modified "$PACKAGE_NAME" "$file" "$target"; then
        modified_count=$((modified_count + 1))
    fi
done <<< "$template_entries"

if [ $modified_count -gt 0 ]; then
    echo "${YELLOW}Modified Files: $modified_count${NC}"
    echo ""
fi

echo "Total Files: $total_files"
echo ""
