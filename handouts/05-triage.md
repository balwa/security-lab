# Challenge 5 (take-home): Triage scan output with Python

**Goal:** turn overlapping scanner output into one deduplicated list of
findings.

## Input

`data/sample-scan/` holds **synthetic** output, written for this exercise, in
three formats:

| File | Format |
|---|---|
| `nmap.xml` | nmap `-oX` |
| `ffuf-3000.json`, `ffuf-5000.json` | ffuf `-of json` |
| `zap.json` | ZAP "traditional JSON" report |

The same issue can appear more than once, in different tools and under
different spellings of the same address. Remember how you reached the target:
`localhost` ports on your laptop are tunnels.

## Task

Write `triage.py` using only the Python standard library:

```text
python3 triage.py data/sample-scan --out findings.json
```

- Parse all files and normalise them into one record shape: host, port, path,
  parameter, issue type, severity, sources, evidence count.
- Merge duplicates. **Document your rule** for "the same finding" and defend
  the cases it gets wrong.
- Sort by severity, then by port and path, so output is stable between runs.
- Do not fail on a missing field or an unknown file; report it and continue.
- Make no network requests.

Then run it on your own output from challenges 1 and 2 and comment on what
broke.

## Deliverable

`triage.py`, tests (`unittest`) for normalisation and merging, `findings.json`,
and a note of at most 1 page.

## Rubric (25 marks)

| Criterion | Excellent | Adequate | Weak | Marks |
|---|---|---|---|---|
| Parsing | All formats, tolerant of gaps | Fails on edge cases | Hard-coded | 6 |
| Deduplication | Clear key, aliases handled, nothing wrongly merged | Some duplicates or over-merging | Exact string match only | 8 |
| Tests and code quality | Meaningful tests, readable | Few tests | None | 4 |
| Note | Honest about failure cases | Describes code only | Missing | 2 |
| Viva | Predicts the effect of a changed input | Partial | Cannot | 5 |
