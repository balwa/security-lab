# Challenge 4 (take-home): Find the attack in a capture

**Goal:** from `data/capture.pcapng`, separate the attack from normal use, list
indicators of compromise (IOCs) and reconstruct a timeline.

The capture was recorded on a lab network of the same design as yours. The
target is `10.20.1.20`. Analyse the file offline: do **not** replay anything in
it. Use `tshark`, on the attacker VM or your laptop.

## Starting points

```bash
tshark -r capture.pcapng -q -z conv,ip
tshark -r capture.pcapng -q -z http,tree
tshark -r capture.pcapng -Y http.request \
  -T fields -e frame.time_utc -e ip.src -e tcp.dstport \
  -e http.request.method -e http.request.uri -e http.user_agent
tshark -r capture.pcapng -q -z follow,tcp,ascii,0
```

If a service port is not decoded as HTTP, add
`-d tcp.port==3000,http -d tcp.port==5000,http`.

## Deliverable (maximum 3 pages)

1. **Timeline** in UTC: time, source, action, result, evidence (frame number).
2. **IOCs:** addresses, user agents, request patterns, accounts and tokens.
   Mark each as high or low confidence.
3. **Success or attempt:** for every attack step, say whether it worked and
   which response proves it.
4. **One benign event that looks suspicious**, and why you ruled it out.
5. **Two detection rules** in plain words or as `tshark` filters, with the
   false positives you expect.

## Rubric (25 marks)

| Criterion | Excellent | Adequate | Weak | Marks |
|---|---|---|---|---|
| Timeline | Complete, ordered, frame numbers cited | Main steps only | Unordered or uncited | 8 |
| IOCs | Specific, confidence justified | List without confidence | Generic | 5 |
| Success analysis | Based on responses | Based on requests | Missing | 4 |
| Benign and detection | Sound reasoning, realistic false positives | Superficial | Missing | 4 |
| Viva | Reproduces a finding live with a filter | Partial | Cannot | 4 |
