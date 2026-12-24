#!/usr/bin/env bash
# E2E Workflow Tests for Project Registry System
# Tests complete workflows: create → list → set → info → update → sync → remove
# Note: Not using set -euo pipefail due to YAML parser AST cleanup issues

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

# Source test utilities
source "${PROJECT_ROOT}/tests/common.sh"

# Source YAML parser and common functions
source "${PROJECT_ROOT}/agent/scripts/acp.common.sh"
source_yaml_parser

# Test counter
TESTS_RUN=0
TESTS_PASSED=0

# Setup test environment
setup_test_env() {
  # Create temporary test directory
  TEST_DIR=$(mktemp -d)
  export HOME="$TEST_DIR"
  
  # Create .acp directory
  mkdir -p "${TEST_DIR}/.acp"
  mkdir -p "${TEST_DIR}/.acp/projects"
  
  # Initialize empty registry
  init_projects_registry
}

# Cleanup test environment
cleanup_test_env() {
  if [ -n "${TEST_DIR:-}" ] && [ -d "$TEST_DIR" ]; then
    rm -rf "$TEST_DIR"
  fi
}

# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
# Workflow Test 1: Complete Project Lifecycle
# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

test_complete_project_lifecycle() {
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo "Workflow Test 1: Complete Project Lifecycle"
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo ""
  
  setup_test_env
  
  # Step 1: Create projects manually (simulating /acp-project-create)
  echo "Step 1: Creating test projects..."
  
  local project1_dir="${TEST_DIR}/.acp/projects/test-mcp-server"
  local project2_dir="${TEST_DIR}/.acp/projects/test-web-app"
  local project3_dir="${TEST_DIR}/.acp/projects/test-cli-tool"
  
  mkdir -p "$project1_dir/agent"
  mkdir -p "$project2_dir/agent"
  mkdir -p "$project3_dir/agent"
  
  # Create progress.yaml files
  cat > "$project1_dir/agent/progress.yaml" << EOF
project:
  name: test-mcp-server
  type: mcp-server
  description: Test MCP server project
  version: 1.0.0
EOF
  
  cat > "$project2_dir/agent/progress.yaml" << EOF
project:
  name: test-web-app
  type: web-app
  description: Test web application
  version: 2.0.0
EOF
  
  cat > "$project3_dir/agent/progress.yaml" << EOF
project:
  name: test-cli-tool
  type: cli-tool
  description: Test CLI tool
  version: 0.5.0
EOF
  
  echo "✓ Created 3 test projects"
  echo ""
  
  # Step 2: Register projects
  echo "Step 2: Registering projects..."
  
  register_project "test-mcp-server" "$project1_dir" "mcp-server" "Test MCP server project"
  register_project "test-web-app" "$project2_dir" "web-app" "Test web application"
  
  echo "✓ Registered 2 projects (1 unregistered for sync test)"
  echo ""
  
  # Step 3: List projects
  echo "Step 3: Testing /acp-project-list..."
  
  local list_output
  list_output=$(bash "${PROJECT_ROOT}/agent/scripts/acp.project-list.sh" 2>&1)
  
  assert_contains "$list_output" "test-mcp-server" "Should list test-mcp-server"
  assert_contains "$list_output" "test-web-app" "Should list test-web-app"
  assert_not_contains "$list_output" "test-cli-tool" "Should NOT list unregistered project"
  
  echo ""
  
  # Step 4: Set current project
  echo "Step 4: Testing /acp-project-set..."
  
  local set_output
  set_output=$(bash "${PROJECT_ROOT}/agent/scripts/acp.project-set.sh" test-mcp-server 2>&1)
  
  assert_contains "$set_output" "✓ Switched to project: test-mcp-server" "Should switch successfully"
  
  # Verify current project
  yaml_parse "${TEST_DIR}/.acp/projects.yaml"
  local current_project=$(yaml_query ".current_project")
  assert_equals "test-mcp-server" "$current_project" "Current project should be set"
  
  echo ""
  
  # Step 5: Get project info
  echo "Step 5: Testing /acp-project-info..."
  
  local info_output
  info_output=$(bash "${PROJECT_ROOT}/agent/scripts/acp.project-info.sh" test-mcp-server 2>&1)
  
  assert_contains "$info_output" "test-mcp-server" "Should show project name"
  assert_contains "$info_output" "mcp-server" "Should show project type"
  assert_contains "$info_output" "Test MCP server project" "Should show description"
  assert_contains "$info_output" "⭐" "Should mark as current project"
  
  echo ""
  
  # Step 6: Update project metadata
  echo "Step 6: Testing /acp-project-update..."
  
  local update_output
  update_output=$(bash "${PROJECT_ROOT}/agent/scripts/acp.project-update.sh" test-mcp-server --status archived 2>&1)
  
  assert_contains "$update_output" "✓ Updated status: archived" "Should update successfully"
  
  # Verify status updated
  yaml_parse "${TEST_DIR}/.acp/projects.yaml"
  local status=$(yaml_query ".projects.test-mcp-server.status")
  assert_equals "archived" "$status" "Status should be updated"
  
  echo ""
  
  # Step 7: Sync unregistered projects (skip - requires interactive input)
  echo "Step 7: Testing /acp-projects-sync (manual registration)..."
  
  # Manually register the third project instead of using sync
  register_project "test-cli-tool" "$project3_dir" "cli-tool" "Test CLI tool"
  
  echo "✓ Manually registered test-cli-tool (sync requires interactive input)"
  
  # Verify project was registered
  yaml_parse "${TEST_DIR}/.acp/projects.yaml"
  local cli_tool_exists=$(yaml_query ".projects.test-cli-tool.path" 2>/dev/null || echo "")
  assert_not_empty "$cli_tool_exists" "test-cli-tool should be registered"
  
  echo ""
  
  # Step 8: List all projects (should now show 3)
  echo "Step 8: Verifying all projects listed..."
  
  list_output=$(bash "${PROJECT_ROOT}/agent/scripts/acp.project-list.sh" 2>&1)
  
  assert_contains "$list_output" "test-mcp-server" "Should list test-mcp-server"
  assert_contains "$list_output" "test-web-app" "Should list test-web-app"
  assert_contains "$list_output" "test-cli-tool" "Should list test-cli-tool (now registered)"
  
  echo ""
  
  # Step 9: Remove a project
  echo "Step 9: Testing /acp-project-remove..."
  
  local remove_output
  remove_output=$(bash "${PROJECT_ROOT}/agent/scripts/acp.project-remove.sh" test-web-app -y 2>&1)
  
  assert_contains "$remove_output" "✅ Project Removed" "Should remove successfully"
  
  # Verify project removed from registry
  yaml_parse "${TEST_DIR}/.acp/projects.yaml"
  local web_app_exists=$(yaml_query ".projects.test-web-app.path" 2>/dev/null || echo "")
  assert_empty "$web_app_exists" "test-web-app should be removed from registry"
  
  echo ""
  
  # Step 10: Verify final state
  echo "Step 10: Verifying final registry state..."
  
  list_output=$(bash "${PROJECT_ROOT}/agent/scripts/acp.project-list.sh" 2>&1)
  
  assert_contains "$list_output" "test-mcp-server" "Should still list test-mcp-server"
  assert_not_contains "$list_output" "test-web-app" "Should NOT list removed project"
  assert_contains "$list_output" "test-cli-tool" "Should still list test-cli-tool"
  
  # Verify current project still set
  yaml_parse "${TEST_DIR}/.acp/projects.yaml"
  current_project=$(yaml_query ".current_project")
  assert_equals "test-mcp-server" "$current_project" "Current project should still be set"
  
  echo ""
  echo "✅ Complete lifecycle test passed!"
  echo ""
  
  cleanup_test_env
}

# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
# Run All Workflow Tests
# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

main() {
  echo ""
  echo "╔════════════════════════════════════════════════════╗"
  echo "║  Project Registry E2E Workflow Tests              ║"
  echo "╚════════════════════════════════════════════════════╝"
  echo ""
  
  test_complete_project_lifecycle
  
  echo ""
  echo "╔════════════════════════════════════════════════════╗"
  echo "║  All Workflow Tests Complete                      ║"
  echo "╚════════════════════════════════════════════════════╝"
  echo ""
  
  print_test_summary
}

# Run tests
main
exit $?
