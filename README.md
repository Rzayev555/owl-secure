<div align="center">

# 🦉 owl-secure

**Find out who attacked your app from the HAProxy log, and close the hole at the proxy in one command.**

![Python](https://img.shields.io/badge/python-3.8+-3776ab?logo=python&logoColor=white)
![HAProxy](https://img.shields.io/badge/haproxy-2.4+-106da9)
![deps](https://img.shields.io/badge/dependencies-none-brightgreen)
![License](https://img.shields.io/badge/license-MIT-green)

</div>

`owl-secure` reads the HAProxy access log and answers the questions you get at 1 a.m. when an alert fires:

- **Who** sent the SQLi / XSS / traversal / scanner requests? Which IP, and **which logged-in session**?
- **Did anything get through** the proxy to the application, or was all of it blocked?
- **Which account** was it? You get the login time and the session before and after login, so the app team can look up the user.
- **What can I block right now** without breaking real users?

`owl-patch` then installs a virtual patch in `haproxy.cfg` and shows a warning page to whoever trips it. It takes a backup, runs `haproxy -c` and can roll back.

Python 3 standard library only. The analysis commands only read the log.

## Why it exists

A web portal behind HAProxy had a SQL injection attempt from two **logged-in** accounts: `sleep(5)`, `ORDER BY 1..10 -- -`, `UNION SELECT` against a numeric query parameter. The existing proxy rule caught `sleep` and `UNION` and let the `ORDER BY` probes through. Eight of them reached the application.

Finding the requests, tying them to sessions and accounts, checking which parameters are safe to lock down and writing the rule took hours by hand. These are now five commands.

## Install

```sh
git clone git@github.com:Rzayev555/owl-secure.git && cd owl-secure
sudo ./install.sh                  # /usr/local/bin/{owl-secure,owl-patch}, /etc/owl-secure.conf
sudoedit /etc/owl-secure.conf
```

## owl-secure: forensics (read-only)

| command | answers |
|---|---|
| `owl-secure scan` | Attack-pattern requests grouped by IP (or `--by session`). Anything not answered 403/429 is marked **PASSED** |
| `owl-secure who <ip\|session>` | Full timeline: logins (login session → session after login), pages, attack attempts |
| `owl-secure bruteforce` | Many failed logins **followed by a success**, i.e. a password may have been guessed |
| `owl-secure learn <path>` | Which query parameters on that path are **always numeric** in normal traffic. Values sent by attacking IPs/sessions are counted separately |
| `owl-secure report <ip\|session> -o r.md` | Markdown incident report for the app team |

Common flags: `--log FILE` (repeatable, `.gz` ok), `--host HOST`, `--since HH:MM`, `--until HH:MM`.

```console
$ owl-secure --until 02:00 scan
203.0.113.20  attempts=8 passed=7  2026-11-01 01:18:20 .. 01:27:14  <-- PASSED THE PROXY
   kinds: {'SQLi': 8}   ips: 203.0.113.20   sessions: k3v9q2m8…
     01:20:32 200 PASSED GET app.example.edu /docs/download?doc_id=1025796 ORDER BY 1&term=7

$ owl-secure who k3v9q2m8x1r7t4w6z0b5n8c2fd
  IPs: 203.0.113.20, 203.0.113.21
  logins: 1 ok, 0 failed
     OK 2026-11-01 01:12:57 ip=203.0.113.21 login-session=p7d2s9ha… -> work-session=k3v9q2m8…
  attack attempts: 9 (8 passed)

$ owl-secure learn /docs/download
param        numeric/empty  other  attacker  verdict
doc_id                 799      0        23  NUMERIC -> safe to enforce
course_id              812      0         8  NUMERIC -> safe to enforce
owner_hash               4    671        85  mixed -- do not enforce
```

`bruteforce` on shared IPs (campus NAT, mobile CGNAT) also lists people who changed their password and then mistyped it. Run `who` before you call it an attack. It shows the password change and reset pages.

## owl-patch: virtual patch

On the configured hosts and path prefixes, every listed parameter must be **digits or empty**. Anything else gets **HTTP 403** and a warning page ([`share/owl-block.html`](share/owl-block.html), Azerbaijani by default, easy to translate). The page shows:
- the visitor's IP: Cloudflare `CF-Connecting-IP`, validated with `ipmask`, so a forged header prints nothing;
- the time;
- the first 8 characters of their session cookie, sanitized with `regsub`.

The visitor sees that the request is tied to their account. Nothing they send can be injected into the page.

```sh
owl-secure learn /docs/download     # 1. which params are always numeric
sudoedit /etc/owl-secure.conf       # 2. [patch] numeric_params = ...
sudo owl-patch check                # 3. haproxy -c on a temp copy; changes nothing
sudo owl-patch apply                # 4. backup -> insert block -> haproxy -c -> reload
sudo owl-patch rollback             #    newest owl-patch backup back
sudo owl-patch remove               #    take the block out
```

- The block sits between two marker comments after the frontend's last `bind`, so `apply` is idempotent and `remove` is exact.
- `haproxy.cfg` is read and written as latin-1, so non-UTF-8 bytes in old configs survive.
- If `haproxy -c` fails after the write, the backup is restored automatically.

> A virtual patch buys time. The fix is in the code: bind the value as a SQL parameter or cast it to int.

## Log format

`owl-secure` needs the real client IP and the session cookie in the log:

```haproxy
http-request capture req.hdr(Host) len 40
http-request capture req.hdr(X-Real-Client) len 46        # or CF-Connecting-IP
http-request capture req.cook(PHPSESSID) len 32
```

`[log] format = auto` understands:
- standard `option httplog` with `{Host|IP|Session}` captures;
- CLF-style lines that log the captures as separate quoted fields at the end.

## Layout

```
bin/owl-secure           forensics CLI (python3, stdlib)
bin/owl-patch            virtual patch installer for haproxy.cfg
share/owl-block.html     warning page (HAProxy lf-file; write %% for a literal %)
owl-secure.conf.example  -> /etc/owl-secure.conf
install.sh
```

## Limits

- Detection is regex-based. Arithmetic probes such as `id=5-1` are not flagged by `scan`, but the numeric patch from `learn` + `owl-patch` blocks them.
- The tool gives you session IDs, not user names. Your app maps a session to a user: PHP `sess_<id>` file, a Redis key or the login log.

## License

MIT
