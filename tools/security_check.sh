#!/usr/bin/env bash
# Static checks: no secrets or private keys in the repo, no service-role usage in client code,
# no keystore files. Exits non-zero on any finding.
set -u
cd "$(dirname "$0")/.."
fail=0
# Secret values are searched in every tracked file, documentation included. Only this script is left out,
# because it contains the patterns themselves.
files() { git ls-files | grep -v -E '^tools/security_check.sh$'; }
# The word "service_role" alone is not a secret. Documentation may explain the rule, and tests/suite_online.gd
# names it to assert that it is never sent. Everywhere else (code, config, SQL, workflows) it is a finding.
code_files() { files | grep -v -E '(\.md$|^tests/suite_online\.gd$|^tests/security_check_test\.sh$)'; }
check() {  # description, regex, file list function (default: files)
  local hits
  hits="$("${3:-files}" | xargs -r -d '\n' grep -I -n -E -e "$2" -- 2>/dev/null || true)"
  if [ -n "$hits" ]; then echo "FOUND: $1"; echo "$hits" | head -5; fail=1; fi
}
check "private key block" '-----BEGIN ([A-Z ]*)PRIVATE KEY-----'
check "AWS access key" 'AKIA[0-9A-Z]{16}'
check "GitHub token" 'gh[pousr]_[A-Za-z0-9]{30,}|github_pat_[A-Za-z0-9_]{30,}'
check "JWT-like token" 'eyJ[A-Za-z0-9_-]{15,}\.[A-Za-z0-9_-]{15,}\.[A-Za-z0-9_-]{10,}'
check "Supabase secret key" 'sb_secret_[A-Za-z0-9_-]{20,}'
check "service role key in client or config" 'service_role|SERVICE_ROLE' code_files
if git ls-files | grep -E '\.(jks|keystore|p12|p8|pem|mobileprovision)$'; then echo "FOUND: key or certificate file tracked"; fail=1; fi
if grep -n "|| true" .github/workflows/*.yml; then echo "FOUND: error suppression in workflow"; fail=1; fi
[ "$fail" = 0 ] && echo "security check: no findings"
exit "$fail"
