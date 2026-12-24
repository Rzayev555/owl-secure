# Changelog

## 1.0.1 — 2026-12-25

- `owl-secure` scan: fixed an SQLi false positive. A bare `--` inside a request
  value (e.g. a legitimate dropdown placeholder like `-- Select --`) was treated
  as a SQL line comment. The rule now requires a quote, closing paren or digit
  immediately before `--` (real break-out context: `1'--`, `1 --`, `)--`), so
  plain text values with `--` are no longer flagged. Real quoted/numeric
  comment injection is still detected. Added regression tests for both.

## 1.0.0 — 2026-11-01

- `owl-secure`: scan / who / bruteforce / learn / report over HAProxy logs (CLF-like and httplog, captures in braces or quoted fields, .gz).
- `owl-patch`: numeric-parameter virtual patch with warning page; check / apply / remove / rollback, marker block, haproxy -c before and after write, latin-1 safe.
- Warning page shows client IP (Cloudflare `CF-Connecting-IP` validated with `ipmask`) and the first 8 sanitized chars of the session cookie.
- Tested against a real incident log (SQLi through a numeric query parameter) and a copy of a production haproxy.cfg (HAProxy 2.8).
