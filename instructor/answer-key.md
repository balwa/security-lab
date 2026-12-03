# Instructor answer key

Keep this directory out of the student bundle. `scripts/make-student-bundle.sh`
refuses to build if anything under `instructor/` ends up in the zip.

All behaviour below was confirmed against the pinned images
(`bkimminich/juice-shop:v20.4.0`, `erev0s/vampi` at the digest in
`scripts/docker-compose.yml`) running locally. Students' own output will differ
in ids, timestamps and ports, but the mechanism is the same.

## Challenge 1: Recon

Open ports: 22 (ssh), 3000 (Juice Shop/Express), 5000 (VAmPI/Werkzeug).
`-sV` should identify Express and a Python/Werkzeug server; it will not name
the applications themselves.

Expected `ffuf` hits worth marks (not exhaustive): on :3000 —
`robots.txt`, `ftp` (an exposed FTP-style directory listing), `metrics`,
`encryptionkeys`, `rest/products/search`, `rest/admin/application-version`,
`api/Challenges`, `support/logs`; on :5000 — `users/v1`, `users/v1/_debug`,
`books/v1`, `openapi.json`, `ui/`.

A student who requests `/createdb` or `/console` before challenge 3/2 has
reset or risked the target early; note it, do not re-penalise it later.

`-ac` matters on :5000 because Flask/connexion returns a consistent 404 body
for unmapped paths, close in size to some real 500 responses — without
calibration a few genuine hits get filtered as "boilerplate".

## Challenge 2: Juice Shop

**Access control (basket IDOR).** `GET /rest/basket/:id` only checks that the
caller holds *some* valid token, not that the token's own basket matches `:id`
(`routes/basket.ts`, `retrieveBasket`). Any logged-in user can read any
basket by id. Root cause: the check exists only inside
`challengeUtils.solveIf`, which records that the flaw was exploited for the
scoreboard — it does not block the request. Fix: look up the basket by the
caller's own `bid` from the token (`security.authenticatedUsers.from(req)`),
not by the path parameter, or reject when they differ.

**SQL injection.** `routes/search.ts`, `searchProducts`: the `q` parameter is
spliced directly into a template-literal SQL string
(`WHERE ((name LIKE '%${criteria}%' ...`). A single `'` causes a 500
(`SQLITE_ERROR: near "'%'"`). Breaking out needs two closing parens before the
comment, e.g. `q=zzz')) UNION SELECT sql,2,3,4,5,6,7,8,9,10 FROM sqlite_master-- `
(ten columns, matching the `Products` table) returns the schema. Accept
`--prefix="')) "` or equivalent in sqlmap. Fix: parameterised query via
Sequelize (`sequelize.query(sql, { replacements: { criteria } })` with `:criteria`
placeholders, or `Model.findAll` with a `LIKE` operator) — never string
interpolation into SQL.

Severity guidance: basket IDOR ~ CVSS 6.5 (AV:N/AC:L/PR:L/UI:N/S:U/C:H/I:N/A:N);
SQL injection ~ CVSS 8.6 (AV:N/AC:L/PR:N/UI:N/S:U/C:H/I:L/A:N, no write access
demonstrated). Accept a different vector if the reasoning is sound.

## Challenge 3: VAmPI

**BOLA.** `api_views/books.py`, `get_by_title`: when `vuln=1` it looks up a
book by title only, with no check against the caller's own `user_id`
(`models/books_model.py` enforces no FK constraint here either). Any
authenticated user can read any other user's book, secret included.

**Mass assignment.** `api_views/users.py`, `register_user`: `if vuln and
'admin' in request_data` sets `admin=True` straight from client-supplied JSON.
Registering with `{"admin": true}` creates a privileged account outright — no
escalation of an existing account needed.

**JWT.** `config.py` hardcodes `SECRET_KEY = 'random'`. `models/user_model.py`
signs with HS256 using that key. Source review (never cracking) finds the
literal string `'random'`; `jwt_tool ... -S hs256 -p 'random'` forges a valid
token for any username. The weak signing key is listed in VAmPI's own
documented vulnerability list, so this is fair game by source review, not by
discovery through brute force.

Reasonable severities: BOLA ~ 6.5, mass assignment ~ 8.1
(AV:N/AC:L/PR:N/UI:N/S:U/C:H/I:H/A:N), JWT forgery ~ 9.1 if it is chained to
reach an admin's token, else 8.1 for an ordinary user's.

Known trap: deleting a book's owner (not the book itself) makes
`GET /books/v1` return 500 until `/createdb` runs again, because
`Book.json()` dereferences `book.user.username` with no null check. If a
student hits this, it is expected breakage, not a new finding to credit (and
not a bug they introduced beyond the documented behaviour).

## Challenge 4: Capture

Run `instructor/generate-capture.sh` against **your own deployed lab**
(`TARGET` defaults to `10.20.1.20`) to produce `capture.pcapng` and
`capture-truth.tsv`. The truth file has one line per request: time, actor
(`normal`/`attack`), status code, method, URL, label — use it to mark
timelines without re-deriving ground truth from the pcap yourself.

Expect students to flag: the `'` quote-probe 500, the UNION read of
`sqlite_master`, the `' OR 1=1-- ` login bypass, cross-basket access by a
second registered account, the VAmPI admin-flag registration, and the
alg:none/forged-signature requests to `/me`. The mistyped-password request and
the second ordinary product search are the deliberate benign red herrings.

## Challenge 5: Triage

`instructor/triage-reference.py` is one acceptable solution, run against
`handouts/data/sample-scan/`. It demonstrates:

- Normalising `10.20.1.20`, `localhost` and `127.0.0.1` to one host identity,
  since ZAP ran through the SSH tunnel while ffuf ran directly on the target
  (see `handouts/00-rules-and-setup.md`).
- Merging the `rest/products/search` hit that both ffuf and ZAP report under
  different host spellings, while correctly **not** merging a plain
  "endpoint exists" ffuf hit with a "SQL injection" ZAP alert at the same
  path — different tools finding the same path is not automatically the same
  finding.

Accept any dedup key that a student defends coherently, including one that
disagrees with the reference's choice, as long as they can name a case their
rule gets wrong.

## Challenge 6: Disclosure

Mark on the one-page constraint itself. A technically perfect report that
exceeds a page, or that includes a token, payload or screenshot of personal
data, loses marks even if everything else is excellent — that is the point
of the exercise.
