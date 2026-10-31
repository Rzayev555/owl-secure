#!/bin/sh
# smoke tests against tests/sample.log (fabricated, documentation IP ranges only)
set -e
cd "$(dirname "$0")/.."
O="${PYTHON:-python3} bin/owl-secure -c /nonexistent --log tests/sample.log"
fail() { echo "FAIL: $1"; exit 1; }
out=$($O scan);                   echo "$out" | grep -q "203.0.113.21  attempts=3 passed=2" || fail "scan passed count"
echo "$out" | grep -q "198.51.100.99" || fail "scan secret file"
out=$($O who worksessBBBB);       echo "$out" | grep -q "login-session=loginsessAAAA -> work-session=worksessBBBB" || fail "who login link"
out=$($O bruteforce);             echo "$out" | grep -q "203.0.113.77 .* 12 " || fail "bruteforce"
out=$($O learn /docs/download);   echo "$out" | grep -qE "^doc_id +60 +0 +3 +NUMERIC" || fail "learn doc_id"
$O report worksessBBBB -o tests/.report.md >/dev/null && grep -q "PASSED" tests/.report.md || fail "report"
${PYTHON:-python3} -m py_compile bin/owl-secure bin/owl-patch
echo "all tests passed"
