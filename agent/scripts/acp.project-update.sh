#!/usr/bin/env bash
# acp.project-update.sh - Update project metadata in registry
# Part of Agent Context Protocol (ACP)
# Usage: ./acp.project-update.sh <project-name> [options]

set -euo pipefail
trap 'echo "[acp.project-update] Error on line $LINENO" >&2; exit 1' ERR
trap 'echo "ERROR: $(basename "$0") failed at line $LINENO -- check output above for details." >&2; exit 1' ERR

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Source common utilities
source "${SCRIPT_DIR}/acp.common.sh"

# Source YAML parser
source_yaml_parser

# Parse command line arguments
parse_args() {
  PROJECT_NAME=""
  UPDATE_STATUS=""
  UPDATE_DESCRIPTION=""
  UPDATE_TYPE=""
  UPDATE_GIT_ORIGIN=""
  UPDATE_GIT_BRANCH=""
  ADD_TAGS=()
  REMOVE_TAGS=()
  ADD_RELATED=()
  REMOVE_RELATED=()

  while [[ $# -gt 0 ]]; do
    case $1 in
      --status)
        UPDATE_STATUS="${2?--status needs a value}"
        shift 2
        ;;
      --description)
        UPDATE_DESCRIPTION="${2?--description needs a value}"
        shift 2
        ;;
      --type)
        UPDATE_TYPE="${2?--type needs a value}"
        shift 2
        ;;
      --git-origin)
        UPDATE_GIT_ORIGIN="${2?--git-origin needs a value}"
        shift 2
        ;;
      --git-branch)
        UPDATE_GIT_BRANCH="${2?--git-branch needs a value}"
        shift 2
        ;;
      --add-tag)
        ADD_TAGS+=("$2")
        shift 2
        ;;
      --remove-tag)
        REMOVE_TAGS+=("$2")
        shift 2
        ;;
      --add-related)
        ADD_RELATED+=("$2")
        shift 2
        ;;
      --remove-related)
        REMOVE_RELATED+=("$2")
        shift 2
        ;;
      -*)
        echo "Error: Unknown option: $1"
        return 1
        ;;
      *)
        if [ -z "$PROJECT_NAME" ]; then
          PROJECT_NAME="$1"
        else
          echo "Error: Multiple project names provided"
          return 1
        fi
        shift
        ;;
    esac
  done
}

# Add a value to one of the project's lists, creating the list if needed
list_add() {
  local path=".projects.${PROJECT_NAME}.$1" value="$2" current
  current=$(yaml_query "$path" 2>/dev/null || echo "")
  if printf '%s\n' "$current" | grep -Fx -- "$value" >/dev/null; then
    echo "⊘ $3 already exists: ${value}"
    return 0
  fi
  if [ -z "$current" ] || [ "$current" = "null" ]; then
    yaml_set "$path" "[]"
  fi
  yaml_array_append "$path" "$value" >/dev/null
  echo "✓ Added $4: ${value}"
  updates_made=$((updates_made + 1))
}

# Remove a value from one of the project's lists
list_remove() {
  local path=".projects.${PROJECT_NAME}.$1" value="$2" current entry
  current=$(yaml_query "$path" 2>/dev/null || echo "")
  if ! printf '%s\n' "$current" | grep -Fx -- "$value" >/dev/null; then
    echo "⊘ $3 not found: ${value}"
    return 0
  fi
  yaml_set "$path" "[]"
  while IFS= read -r entry; do
    if [ -n "$entry" ] && [ "$entry" != "$value" ]; then
      yaml_array_append "$path" "$entry" >/dev/null
    fi
  done <<< "$current"
  echo "✓ Removed $4: ${value}"
  updates_made=$((updates_made + 1))
}

# Main function
main() {
  # Parse arguments
  parse_args "$@"
  
  # Validate project name
  if [ -z "$PROJECT_NAME" ]; then
    echo "Error: Project name required"
    echo ""
    echo "Usage: $0 <project-name> [options]"
    echo ""
    echo "Options:"
    echo "  --status <status>           Update project status (active|archived|paused)"
    echo "  --description <text>        Update project description"
    echo "  --type <type>               Update project type"
    echo "  --git-origin <url>          Set git remote origin URL"
    echo "  --git-branch <branch>       Set git branch name"
    echo "  --add-tag <tag>             Add a tag (can be used multiple times)"
    echo "  --remove-tag <tag>          Remove a tag (can be used multiple times)"
    echo "  --add-related <project>     Add related project (can be used multiple times)"
    echo "  --remove-related <project>  Remove related project (can be used multiple times)"
    echo ""
    echo "Examples:"
    echo "  $0 my-project --status archived"
    echo "  $0 my-project --add-tag production --add-tag critical"
    echo "  $0 my-project --description 'Updated description'"
    return 1
  fi
  
  # Check if any updates specified
  if [ -z "$UPDATE_STATUS" ] && [ -z "$UPDATE_DESCRIPTION" ] && [ -z "$UPDATE_TYPE" ] && \
     [ -z "$UPDATE_GIT_ORIGIN" ] && [ -z "$UPDATE_GIT_BRANCH" ] && \
     [ ${#ADD_TAGS[@]} -eq 0 ] && [ ${#REMOVE_TAGS[@]} -eq 0 ] && \
     [ ${#ADD_RELATED[@]} -eq 0 ] && [ ${#REMOVE_RELATED[@]} -eq 0 ]; then
    echo "Error: No updates specified"
    echo ""
    echo "Provide at least one update option (--status, --description, --type, --add-tag, etc.)"
    echo "Run '$0 --help' for usage information"
    return 1
  fi
  
  # Get registry path
  local registry_path
  registry_path=$(get_projects_registry_path)
  
  # Check if registry exists
  if [ ! -f "$registry_path" ]; then
    echo "Error: Project registry not found at: $registry_path"
    return 1
  fi
  
  # Parse registry
  yaml_parse "$registry_path" || {
    echo "Error: Failed to parse registry"
    return 1
  }
  
  # Check if project exists by trying to query it
  local project_type_check
  project_type_check=$(YAML_PLAIN=1 yaml_query ".projects.${PROJECT_NAME}.type" 2>/dev/null || echo "")
  
  if [ -z "$project_type_check" ] || [ "$project_type_check" = "null" ]; then
    echo "Error: Project '${PROJECT_NAME}' not found in registry"
    echo ""
    echo "Run 'acp.project-list.sh' to see available projects"
    return 1
  fi
  
  echo ""
  echo "Updating project: ${PROJECT_NAME}"
  echo ""
  
  # Track what was updated
  local updates_made=0
  
  # Update status
  if [ -n "$UPDATE_STATUS" ]; then
    # Validate status value
    if [[ ! "$UPDATE_STATUS" =~ ^(active|archived|paused)$ ]]; then
      echo "Error: Invalid status '${UPDATE_STATUS}'"
      echo "Valid values: active, archived, paused"
      return 1
    fi
    
    yaml_set ".projects.${PROJECT_NAME}.status" "$UPDATE_STATUS"
    echo "✓ Updated status: ${UPDATE_STATUS}"
    updates_made=$((updates_made + 1))
  fi
  
  # Update description
  if [ -n "$UPDATE_DESCRIPTION" ]; then
    yaml_set ".projects.${PROJECT_NAME}.description" "$(yaml_text "$UPDATE_DESCRIPTION")"
    echo "✓ Updated description"
    updates_made=$((updates_made + 1))
  fi
  
  # Update type
  if [ -n "$UPDATE_TYPE" ]; then
    yaml_set ".projects.${PROJECT_NAME}.type" "$UPDATE_TYPE"
    echo "✓ Updated type: ${UPDATE_TYPE}"
    updates_made=$((updates_made + 1))
  fi

  # Update git origin
  if [ -n "$UPDATE_GIT_ORIGIN" ]; then
    yaml_set "projects.${PROJECT_NAME}.git_origin" "$UPDATE_GIT_ORIGIN"
    echo "✓ Updated git_origin: ${UPDATE_GIT_ORIGIN}"
    updates_made=$((updates_made + 1))
  fi

  # Update git branch
  if [ -n "$UPDATE_GIT_BRANCH" ]; then
    yaml_set "projects.${PROJECT_NAME}.git_branch" "$UPDATE_GIT_BRANCH"
    echo "✓ Updated git_branch: ${UPDATE_GIT_BRANCH}"
    updates_made=$((updates_made + 1))
  fi

  # Tags and related projects are both plain lists
  local item
  for item in ${ADD_TAGS[@]+"${ADD_TAGS[@]}"}; do list_add tags "$item" "Tag" "tag"; done
  for item in ${REMOVE_TAGS[@]+"${REMOVE_TAGS[@]}"}; do list_remove tags "$item" "Tag" "tag"; done
  for item in ${ADD_RELATED[@]+"${ADD_RELATED[@]}"}; do list_add related_projects "$item" "Related project" "related project"; done
  for item in ${REMOVE_RELATED[@]+"${REMOVE_RELATED[@]}"}; do list_remove related_projects "$item" "Related project" "related project"; done

  # Update last_modified timestamp
  local timestamp
  timestamp=$(date -u +%Y-%m-%dT%H:%M:%SZ)
  yaml_set ".projects.${PROJECT_NAME}.last_modified" "$timestamp"
  
  # Update registry last_updated timestamp
  yaml_set ".last_updated" "$timestamp"
  
  # Write changes back to registry
  yaml_write "$registry_path"
  
  echo ""
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo ""
  echo "✅ Project updated successfully!"
  echo "   Updates applied: ${updates_made}"
  echo "   Registry: ${registry_path}"
  echo ""
  echo "Run 'acp.project-info.sh ${PROJECT_NAME}' to see updated information"
  echo ""
}

# Execute main function
main "$@"
