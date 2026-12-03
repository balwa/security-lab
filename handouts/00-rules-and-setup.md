# Rules of engagement and setup

## What you may test

Only **your own** target, `10.20.1.20`, from your own attacker VM, or through
your own SSH tunnel (`localhost:3000` and `localhost:5001`).

Testing anything else is out of scope: other students' labs, AWS endpoints, the
instance metadata service, university systems and any public website.

## Never

- No denial-of-service or flooding of any kind. VAmPI contains a regular
  expression denial-of-service flaw: it is **out of scope**. Do not probe it.
- No password guessing, credential stuffing or key cracking.
- No loops or scripts that call AWS APIs.
- No command-and-control tooling.
- Do not put AWS credentials on either VM.
- Do not remove or raise the rate limits given in the handouts.

Breaking a rule scores zero for the challenge and may be treated as misconduct.

## Set up

1. Follow `README.md` to deploy the lab.
2. SSH to the attacker (`terraform output -raw ssh_attacker_command`).
3. Run `/opt/lab/check-lab.sh`. Every line should say `ok`.
4. For browser work, open the tunnel on your laptop
   (`terraform output -raw ssh_tunnel_command`) and leave it running.

On the attacker, `$TARGET` holds the target address and `~/lab/wordlist.txt` is
the only wordlist you need.

## Keep your evidence

Juice Shop **resets all its data every time it restarts**, including your
accounts. Save requests, responses, tool output and screenshots to your laptop
before each session ends:

```bash
scp -r -i ~/Downloads/labsuser.pem ubuntu@ATTACKER_PUBLIC_IP:lab ./evidence
```

## How you are graded

You are graded on your written deliverables and a short viva. Flags, scoreboard
badges and the number of findings earn nothing by themselves. In the viva you
will be asked to explain and adapt what you submitted. If you cannot explain a
result, it does not count.

State any help you received, including from AI tools.
