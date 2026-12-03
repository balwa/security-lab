# Challenge 3 (core): VAmPI, BOLA, mass assignment and JWT

**Goal:** show three API authorisation failures with a request trace and rate
the severity of each.

Work on the attacker VM with `curl` and `jwt_tool`, one request at a time.
The service is at `http://$TARGET:5000`; its API description is at `/ui/`.

```bash
mkdir -p ~/lab/03 && cd ~/lab/03
BASE="http://$TARGET:5000"
curl -si "$BASE/users/v1" | tee users.txt
```

**Out of scope:** requesting `/createdb` (it erases the data), the email update
endpoint's pattern matching (denial of service), the `/console` debugger
(do not try any PIN), and password guessing.

## Part A: Broken object level authorisation (BOLA)

Register two users of your own, log in as each, and have each add a book with a
secret. Then, as user A, obtain user B's secret.

```bash
curl -si -X POST "$BASE/users/v1/register" -H 'Content-Type: application/json' \
  -d '{"username":"alice_you","password":"MADE_UP","email":"alice@example.test"}'
```

Keep the `auth_token` from logging in. Tokens last one hour.

## Part B: Mass assignment

Compare the fields the registration endpoint documents with the fields a user
record actually has. Find a way to give a **new account of yours** a privilege
it should not get. Prove the privilege with a read-only request. If you use it
to delete anything, delete only a user you created **who has no books**;
deleting a book owner breaks the book list until the database is reset.

## Part C: JSON Web Token

1. Decode your token: `jwt_tool "$TOKEN"`. Describe each claim.
2. Test whether an unsigned token is accepted (`jwt_tool "$TOKEN" -X a`, then
   send the result once). Record the outcome, whether or not it works.
3. VAmPI is open source: <https://github.com/erev0s/VAmPI>. Review how tokens
   are signed and verified. **Do not crack the key.**
4. Using what the review tells you, create a token that acts as **your user B**
   without knowing B's password:

```bash
jwt_tool "$TOKEN_A" -I -pc sub -pv YOUR_USER_B -S hs256 -p 'KEY_FROM_REVIEW'
```

Prove it with a single request to `/me`.

## Deliverable (maximum 3 pages)

For each of the three parts:

- **Request trace:** numbered requests and responses in order, with tokens
  shortened, so a marker can replay it.
- **Severity:** a CVSS 3.1 vector and score, plus two sentences justifying the
  choices that are open to argument.
- **Fix:** the server-side change and where it belongs.

## Rubric (30 marks)

| Criterion | Excellent | Adequate | Weak | Marks |
|---|---|---|---|---|
| BOLA trace | Replayable, shows both identities | Gaps in trace | Not shown | 6 |
| Mass assignment | Privilege proven safely | Asserted, weakly proven | Not shown | 5 |
| JWT | Claims explained, negative result recorded, forgery proven | Forgery only | Not shown | 7 |
| Severity and fixes | Defensible vectors, correct server-side fixes | Some unsupported | Scores with no reasoning | 6 |
| Viva | Distinguishes authentication from authorisation using own trace | Partial | Cannot explain | 6 |
