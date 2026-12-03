# Challenge 1 (core): Reconnaissance

**Goal:** produce an accurate map of the services and endpoints on your target.

Read `00-rules-and-setup.md` first. Run these on the attacker VM.

## 1. Ports and services

```bash
mkdir -p ~/lab/01 && cd ~/lab/01
nmap -Pn -sT -T3 --max-rate 100 --max-retries 1 -p 1-10000 -oA ports "$TARGET"
```

This takes a few minutes. Then look closer at only the ports you found open
(replace the list):

```bash
nmap -Pn -sT -sV -T3 --max-rate 50 -p PORT,PORT -oX services.xml "$TARGET"
```

Explain the difference between `open`, `closed` and `filtered` in your results,
and what that suggests about the network in front of the target.

## 2. Endpoints

Run one scan per web service, changing the port and output name:

```bash
ffuf -u "http://$TARGET:3000/FUZZ" -w ~/lab/wordlist.txt \
  -t 2 -rate 10 -timeout 10 -ac -of json -o ffuf-3000.json
```

`-ac` calibrates away default responses. Work out why one of these services
needs it. Confirm each interesting hit with a single `curl -i` request.

Some applications describe their own API. Look for documentation among your
hits and read it.

**Warning:** an API description may list actions that change or reset data.
Read what an endpoint does before you request it.

## Deliverable (maximum 2 pages)

1. A service table: port, protocol, product and version, evidence.
2. An endpoint map: service, path, method, status, authentication needed,
   why it matters.
3. Your three highest-priority leads, each with a reason.
4. The exact commands you ran, and one thing your method could have missed.

## Rubric (20 marks)

| Criterion | Excellent | Adequate | Weak | Marks |
|---|---|---|---|---|
| Service table | All services, versions backed by evidence | Services found, thin evidence | Missing or guessed | 4 |
| Endpoint map | Accurate, false positives removed, auth noted | Mostly accurate | Raw tool output | 6 |
| Prioritisation | Leads tied to concrete risk | Plausible, weakly argued | Unsupported | 4 |
| Method and limits | Reproducible, honest limitation | Commands only | Not reproducible | 2 |
| Viva | Explains states, calibration and a result chosen by the marker | Partial | Cannot explain | 4 |
