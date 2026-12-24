#!/usr/bin/env bash
# This repository is public: tracked files must hold no personal e-mail address or home folder.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
source "${PROJECT_ROOT}/tests/common.sh"
print_suite_header "Repository privacy"

# Example domains, git@ addresses, no-reply addresses, and the third-party lockfile are fine.
emails() {
  git -C "$1" grep -nIoE '[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}' -- . ':!*package-lock.json' \
    | grep -vE ':(git@|noreply@|[^:]*@([a-z0-9.-]+\.)?(example\.(com|org|net)|evil\.example)$|n@acp\.meta\.end$)' || true
}
# prmichaelsen is upstream's public account name, in a check that this path stays removed.
homes() {
  git -C "$1" grep -nIoE '(/Users/|/home/|[A-Z]:\\+Users\\+)[A-Za-z0-9][A-Za-z0-9._-]*|/private/(tmp|var)/[A-Za-z0-9]+|/var/folders/[a-z0-9]+' -- . \
    | grep -vE ':/home/(user|prmichaelsen)$|:/Users/(you|name|username)$' || true
}

print_test_header "The check itself works"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
git -C "$T" init -q
printf 'a jane.doe@%s b\nc /%s/jane/x\nok dev@example.com git@github.com /home/user\n' "mail.test" "Users" > "$T/a.md"
git -C "$T" add a.md
# Built from parts, so that this file does not trip its own check
assert_equals "a.md:1:jane.doe@""mail.test" "$(emails "$T")" "finds an address"
assert_equals "a.md:2:/Users""/jane" "$(homes "$T")" "finds a home folder"

print_test_header "Tracked files"
assert_equals "" "$(emails "$PROJECT_ROOT")" "no personal e-mail address"
assert_equals "" "$(homes "$PROJECT_ROOT")" "no personal folder path"
assert_equals "" "$(git -C "$PROJECT_ROOT" ls-files agent/team.local.yml)" "the local team file is not tracked"
git -C "$PROJECT_ROOT" check-ignore -q agent/team.local.yml
assert_equals "0" "$?" "the local team file is ignored"

print_suite_summary
