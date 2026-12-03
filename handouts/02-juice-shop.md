# Challenge 2 (core): Juice Shop access control and injection

**Goal:** find one access control flaw and one SQL injection flaw, prove each
with minimal impact, and propose a fix a developer could apply.

## Setup

1. Open the SSH tunnel on your laptop and browse to <http://localhost:3000>.
2. In OWASP ZAP, use **Manual Explore** to open that URL.
3. Create a context containing only `http://localhost:3000.*` and switch ZAP to
   **Protected** mode.
4. In **Options > Active Scan**, set threads per host to **1** and delay
   between requests to at least **200 ms**.
5. Do not use the AJAX spider or "Attack" mode, and do not scan the whole site.

Register **two** accounts of your own (A and B) with made-up details. Never
reuse a real password.

## Part A: Access control

Use ZAP's history to see which requests carry an object identifier. Using
account A's token, try to read something belonging to account B. Use the
request editor and change one value at a time. Do not walk through ranges of
identifiers.

## Part B: SQL injection

1. In ZAP, find a request that passes your input into a search. By hand, work
   out how your input is being placed inside the query.
2. If you use ZAP's active scanner, run it on **that one request only**, with
   only SQL injection rules enabled and time-based rules disabled.
3. Confirm with `sqlmap` on the attacker VM. Supply the query boundary you
   worked out. First check by hand that with your prefix, a true condition
   returns the same results as a normal search and a false one returns none.
   The run can take 30 minutes at this rate; start it early.

```bash
mkdir -p ~/lab/02 && cd ~/lab/02
sqlmap -u "http://$TARGET:3000/rest/products/search?q=apple" -p q \
  --dbms=SQLite --technique=BU --level=2 --risk=1 \
  --prefix="YOUR_PREFIX" --suffix="-- " \
  --threads=1 --delay=0.5 --timeout=15 --retries=1 \
  --batch --output-dir="$PWD/sqlmap" --tables
```

You may read the table list and the **column names** of one table. Do not dump
the database, do not use time-based techniques (`T`), do not use `--os-shell`,
`--file-*` or `--crawl`, and do not crack anything you retrieve.

## Part C: Fix

For each flaw, show the vulnerable behaviour in the
[Juice Shop source](https://github.com/juice-shop/juice-shop/tree/v20.4.0)
(tag `v20.4.0`), write corrected code, and describe a test that fails before
your fix and passes after it. You do not need to rebuild the application.

## Deliverable (maximum 3 pages)

For each flaw: summary, exact request and response (redact tokens), impact,
root cause with file and line, fix, regression test, severity with reasoning.

## Rubric (30 marks)

| Criterion | Excellent | Adequate | Weak | Marks |
|---|---|---|---|---|
| Access control proof | Minimal, uses own two accounts, clearly shows the boundary crossed | Works but unclear | Not shown | 6 |
| Injection proof | Manual reasoning about the boundary, confirmed by tool | Tool output only | Not shown | 6 |
| Root cause | Correct file and mechanism for both | One correct | Generic | 5 |
| Fixes and tests | Server-side, complete, testable | Partial | Input blocklist or client-side | 7 |
| Viva | Explains why the fix works and what it misses | Partial | Cannot explain | 6 |
