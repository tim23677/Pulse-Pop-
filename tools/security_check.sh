#!/usr/bin/env bash
# Static checks: no secrets or private keys in the repo, no service-role usage in client code,
# no keystore files. Exits non-zero on any finding.
set -u
cd "$(dirname "$0")/.."
fail=0
# tests/suite_online.gd mentions the string only to assert that it is never sent
files() { git ls-files | grep -v -E '^(tools/security_check.sh|docs/|tests/suite_online.gd)'; }
check() {  # description, regex
  local hits
  hits="$(files | xargs -r grep -I -n -E "$2" 2>/dev/null || true)"
  if [ -n "$hits" ]; then echo "FOUND: $1"; echo "$hits" | head -5; fail=1; fi
}
check "private key block" '-----BEGIN ([A-Z ]*)PRIVATE KEY-----'
check "AWS access key" 'AKIA[0-9A-Z]{16}'
check "GitHub token" 'gh[pousr]_[A-Za-z0-9]{30,}'
check "JWT-like token" 'eyJ[A-Za-z0-9_-]{15,}\.[A-Za-z0-9_-]{15,}\.[A-Za-z0-9_-]{10,}'
check "service role key in client or config" 'service_role|SERVICE_ROLE'
if git ls-files | grep -E '\.(jks|keystore|p12|p8|pem|mobileprovision)$'; then echo "FOUND: key or certificate file tracked"; fail=1; fi
if grep -n "|| true" .github/workflows/*.yml; then echo "FOUND: error suppression in workflow"; fail=1; fi
[ "$fail" = 0 ] && echo "security check: no findings"
exit "$fail"
