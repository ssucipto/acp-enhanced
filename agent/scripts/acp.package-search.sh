#!/usr/bin/env bash
# Agent Context Protocol (ACP) Package Search Script
# Search for ACP packages on GitHub using the GitHub API

set -euo pipefail
trap 'echo "Error: package-search.sh failed at line $LINENO" >&2; exit 3' ERR

# Source common utilities
SCRIPT_DIR="$(dirname "$0")"
# shellcheck source=acp.common.sh
. "${SCRIPT_DIR}/acp.common.sh"

# Initialize colors
init_colors

# Parse arguments
QUERY=""
TAG=""
USER=""
ORG=""
SORT="stars"
LIMIT=10

while [[ $# -gt 0 ]]; do
    case $1 in
        --tag)
            TAG="${2?--tag needs a value}"
            shift 2
            ;;
        --user)
            USER="${2?--user needs a value}"
            shift 2
            ;;
        --org)
            ORG="${2?--org needs a value}"
            shift 2
            ;;
        --sort)
            SORT="${2?--sort needs a value}"
            shift 2
            ;;
        --limit)
            LIMIT="${2?--limit needs a value}"
            shift 2
            ;;
        *)
            QUERY="${QUERY:+$QUERY }$1"
            shift
            ;;
    esac
done

echo "${BLUE}🔍 ACP Package Search${NC}"
echo "========================================"
echo ""

# Build search query
# Always filter by topic:acp-package to ensure only actual ACP packages are returned
url_text() {
    local text="${1//%/%25}"
    text="${text//+/%2B}"
    text="${text//&/%26}"
    text="${text//\#/%23}"
    printf '%s\n' "${text// /+}"
}

if [ -n "$QUERY" ]; then
    SEARCH_QUERY="$(url_text "$QUERY")+topic:acp-package"
else
    SEARCH_QUERY="topic:acp-package"
fi

if [ -n "$TAG" ]; then
    SEARCH_QUERY="$SEARCH_QUERY+topic:$(url_text "$TAG")"
fi

if [ -n "$USER" ]; then
    SEARCH_QUERY="$SEARCH_QUERY+user:$(url_text "$USER")"
fi

if [ -n "$ORG" ]; then
    SEARCH_QUERY="$SEARCH_QUERY+org:$(url_text "$ORG")"
fi

info "Searching GitHub for: $SEARCH_QUERY"
info "Sort by: $SORT"
info "Limit: $LIMIT"
echo ""

# Search GitHub repositories
GITHUB_API="https://api.github.com/search/repositories"
SEARCH_URL="${GITHUB_API}?q=${SEARCH_QUERY}&sort=${SORT}&per_page=${LIMIT}"

# Make API request
RESPONSE=$(curl -s --max-time 30 -H "Accept: application/vnd.github+json" "$SEARCH_URL")

# Check for API errors
if echo "$RESPONSE" | grep -q '"message"'; then
    ERROR_MSG=$(echo "$RESPONSE" | grep -o '"message":"[^"]*"' | cut -d'"' -f4)
    die "GitHub API error: $ERROR_MSG"
fi

# Parse results (handle spaces in JSON)
TOTAL_COUNT=$(echo "$RESPONSE" | grep -o '"total_count"[: ]*[0-9]*' | grep -o '[0-9]*$')

if [ -z "$TOTAL_COUNT" ] || [ "$TOTAL_COUNT" -eq 0 ]; then
    echo "${YELLOW}No packages found matching your search${NC}"
    echo ""
    echo "Try:"
    echo "  - Broader search terms"
    echo "  - Different tags"
    echo "  - Removing filters"
    exit 0
fi

echo "${GREEN}📦 Found $TOTAL_COUNT package(s)${NC}"
echo ""

# One "full_name<TAB>branch<TAB>stars<TAB>description" line per repository, whether
# the API answered with compact or indented JSON.
parse_repos() {
    tr '\n' ' ' | awk '{ gsub(/[{,][ ]*"/, "&\n\""); print }' | awk '
        function text(line) {
            sub(/^"[a-z_]+"[ ]*:[ ]*"/, "", line)
            if (!sub(/"[ ]*[]},{ ]*"?$/, "", line)) return ""
            return line
        }
        function flush() { if (name != "") print name "\t" (branch == "" ? "main" : branch) "\t" stars "\t" desc }
        /^"full_name"/ { flush(); name = text($0); branch = desc = ""; stars = 0 }
        /^"description"/ && desc == "" && $0 !~ /:[ ]*null/ { desc = text($0); gsub(/\t/, " ", desc); gsub(/\\"/, "\"", desc) }
        /^"stargazers_count"/ { line = $0; gsub(/[^0-9]/, "", line); stars = line }
        /^"default_branch"/ { branch = text($0) }
        END { flush() }
    '
}

REPO_COUNT=0
while IFS=$'\t' read -r full_name BRANCH STARS DESCRIPTION; do
    [ -n "$full_name" ] || continue
    REPO_COUNT=$((REPO_COUNT + 1))
    URL="https://github.com/$full_name"

    # Fetch package.yaml to get version and tags
    PACKAGE_YAML_URL="https://raw.githubusercontent.com/$full_name/$BRANCH/package.yaml"
    PACKAGE_YAML=$(curl -fs --max-time 30 "$PACKAGE_YAML_URL" 2>/dev/null || true)

    if [ -n "$PACKAGE_YAML" ]; then
        VERSION=$(echo "$PACKAGE_YAML" | awk '/^version:/ {gsub(/["\047\r]/, "", $2); print $2; exit}')
        PACKAGE_NAME=$(echo "$PACKAGE_YAML" | awk '/^name:/ {gsub(/["\047\r]/, "", $2); print $2; exit}')
        TAGS=$(echo "$PACKAGE_YAML" | awk '/^tags:/,/^[a-z]/ {if (/^  - /) {gsub(/^  - /, ""); print}}' | tr '\n' ', ' | sed 's/,$//')
    else
        VERSION="unknown"
        PACKAGE_NAME=$(echo "$full_name" | cut -d'/' -f2)
        TAGS=""
    fi

    # Display result
    echo "${GREEN}$REPO_COUNT. $PACKAGE_NAME${NC} (${BLUE}$VERSION${NC}) ⭐ $STARS"
    echo "   $URL"
    if [ -n "$DESCRIPTION" ] && [ "$DESCRIPTION" != "null" ]; then
        echo "   $DESCRIPTION"
    fi
    if [ -n "$TAGS" ]; then
        echo "   Tags: $TAGS"
    fi
    echo "   Install: ./agent/scripts/acp.package-install.sh --repo $URL.git"
    echo ""
done < <(printf '%s' "$RESPONSE" | parse_repos)

echo "Showing $REPO_COUNT of $TOTAL_COUNT result(s)"
echo ""
echo "To install a package:"
echo "  ./agent/scripts/acp.package-install.sh --repo <repository-url>"
echo ""
