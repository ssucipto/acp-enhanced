#!/usr/bin/env bash
# acp.psscriptanalyzer.sh — optional PSScriptAnalyzer checks for PowerShell, and its installation (M106, ADR-23)
#
# Detection is consent: false disables; auto/true use the module when it is installed.
# This is a sourced helper library and intentionally does NOT enable strict shell options in callers.
# Usage: acp.psscriptanalyzer.sh {available|active|install [--yes]}

_ACP_PSA_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=acp.preferences.sh
source "${_ACP_PSA_DIR}/acp.preferences.sh"
ACP_PSA_VERSION="1.25.0"

# PowerShell 7 first. Windows also has 5.1; elsewhere "powershell" can be something else.
psa_hosts() {
  ! command -v pwsh >/dev/null 2>&1 || echo pwsh
  case "${OSTYPE:-}" in
    msys*|cygwin*) ! command -v powershell.exe >/dev/null 2>&1 || echo powershell.exe ;;
  esac
}

psa_enabled() {
  local root pref
  [[ "${ACP_PSSCRIPTANALYZER:-}" != "false" ]] || return 1
  root="$(git rev-parse --show-toplevel 2>/dev/null || echo .)"
  pref="$( ( cd "$root" 2>/dev/null && get_preference_or "acp" "integrations.psscriptanalyzer.enabled" "auto" ) || echo auto)"
  [[ "$pref" != "false" ]]
}

_psa_path() {
  if command -v cygpath >/dev/null 2>&1; then cygpath -w "$1"; else printf '%s\n' "$1"; fi
}

_psa_run() {
  POWERSHELL_TELEMETRY_OPTOUT=1 POWERSHELL_UPDATECHECK=Off "$1" -NoProfile -NonInteractive -ExecutionPolicy Bypass "${@:2}" </dev/null
}

# First host that has the module, or nothing.
psa_find() {
  local host
  while IFS= read -r host; do
    [[ -n "$host" ]] || continue
    if _psa_run "$host" -Command 'if (Get-Module -ListAvailable PSScriptAnalyzer) { exit 0 } else { exit 4 }' >/dev/null 2>&1; then
      echo "$host"
      return 0
    fi
  done < <(psa_hosts)
  return 1
}

# File paths on stdin. Prints: file, line, rule, message, severity (tab separated).
# Returns 4 when the module is not installed, and another code when it failed.
psa_scan() {
  local work host rc=4 index line rule severity message id files=()
  work="$(mktemp -d)" || return 3
  while IFS= read -r line; do files+=("$line"); done
  printf '%s\n' ${files[@]+"${files[@]}"} | acp_native_paths > "$work/list"
  while IFS= read -r host; do
    [[ -n "$host" ]] || continue
    rc=0
    _psa_run "$host" -File "$(_psa_path "${_ACP_PSA_DIR}/acp.psscriptanalyzer.ps1")" \
      "$(_psa_path "$work/list")" "$(_psa_path "$work/out")" > "$work/log" 2>&1 || rc=$?
    [[ "$rc" -eq 4 ]] || break
  done < <(psa_hosts)
  if [[ "$rc" -ne 0 || ! -f "$work/out" ]]; then
    [[ "$rc" -eq 4 ]] || { [[ "$rc" -ne 0 ]] || rc=3; sed 's/^/  /' "$work/log" 2>/dev/null | tail -5 >&2; }
    rm -rf "$work"
    return "$rc"
  fi
  while IFS=$'\t' read -r index line rule severity message; do
    message="${message%$'\r'}"
    [[ "$index" =~ ^[0-9]+$ && "$index" -ge 1 && "$index" -le "${#files[@]}" ]] || continue
    [[ "$line" =~ ^[0-9]+$ && "$line" -gt 0 ]] || line=1
    case "$rule" in
      SKIPPED)
        echo "[ACP] PSScriptAnalyzer left out ${files[$((index - 1))]}: reading it would load modules it names. The built-in rules checked it." >&2
        continue ;;
      PSAvoidUsingInvokeExpression) id=PS-01 ;;
      PSAvoidUsingEmptyCatchBlock) id=PS-05 ;;
      PSPossibleIncorrectComparisonWithNull) id=PS-08 ;;
      *) id=PS-11 ;;
    esac
    case "$severity" in
      ParseError) id=PS-10; severity=HIGH; message="does not parse: $message" ;;
      ParseError51) id=PS-10; severity=MEDIUM; message="does not parse in Windows PowerShell 5.1: $message" ;;
      *) severity=MEDIUM; message="$rule: $message" ;;
    esac
    printf '%s\t%s\t%s\t%s\t%s\n' "${files[$((index - 1))]}" "$line" "$id" "$message" "$severity"
  done < "$work/out"
  rm -rf "$work"
}

psa_install() {
  local yes="$1" host answer=""
  if host="$(psa_find)"; then
    echo "[ACP] PSScriptAnalyzer is already installed (${host})." >&2
    return 0
  fi
  host="$(psa_hosts | head -1)"
  if [[ -z "$host" ]]; then
    echo "[ACP] PowerShell was not found. Install it first: https://aka.ms/install-powershell" >&2
    return 1
  fi
  echo "[ACP] This installs PSScriptAnalyzer ${ACP_PSA_VERSION}, Microsoft's PowerShell checker, from the PowerShell Gallery for your user account (${host})." >&2
  if [[ "$yes" != "true" ]]; then
    if [[ ! -t 0 ]]; then
      echo "[ACP] Nothing installed. Run it again with --yes to confirm." >&2
      return 1
    fi
    read -r -p "Proceed? (y/N) " answer
    [[ "$answer" =~ ^[Yy]$ ]] || { echo "[ACP] Nothing installed." >&2; return 1; }
  fi
  # shellcheck disable=SC2016 # PowerShell variables
  _psa_run "$host" -Command '$ErrorActionPreference = "Stop"
    if ($PSVersionTable.PSVersion.Major -lt 6) {
      [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
      if (-not (Get-PackageProvider -ListAvailable -Name NuGet -ErrorAction SilentlyContinue)) {
        Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Scope CurrentUser -Force | Out-Null
      }
    }
    Install-Module PSScriptAnalyzer -RequiredVersion '"${ACP_PSA_VERSION}"' -Repository PSGallery -Scope CurrentUser -Force' >&2 \
    || { echo "[ACP] The installation failed." >&2; return 1; }
  psa_find >/dev/null || { echo "[ACP] PSScriptAnalyzer is still not found after the installation." >&2; return 1; }
  echo "[ACP] PSScriptAnalyzer ${ACP_PSA_VERSION} is installed. /acp-review uses it from now on." >&2
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  case "${1:-}" in
    available) if psa_find >/dev/null; then echo available; else echo unavailable; exit 1; fi ;;
    active) if psa_enabled && psa_find >/dev/null; then echo active; else echo inactive; exit 1; fi ;;
    install)
      case "${2:-}" in
        --yes|-y) psa_install true ;;
        "") psa_install false ;;
        *) echo "Usage: $0 install [--yes]" >&2; exit 2 ;;
      esac ;;
    *) echo "Usage: $0 {available|active|install [--yes]}" >&2; exit 2 ;;
  esac
fi
