# Security practice lab

A self-contained offensive/defensive lab for an undergraduate security course,
built on AWS Academy Learner Lab. Each student deploys their own copy in their
own lab account. One attacker VM and one target VM, pre-loaded with tools and
two intentionally vulnerable applications (OWASP Juice Shop and VAmPI).

Read `handouts/00-rules-and-setup.md` before touching anything — it sets the
rules of engagement (your own target only, no flooding, no cracking) that the
rest of this lab assumes.

## What gets built

- A VPC with one public subnet, in `us-east-1`.
- **attacker** (`t3.small`): nmap, ffuf, sqlmap, jwt_tool, tshark, tcpdump,
  curl, jq, python3, a wordlist. Reachable by SSH from your address only.
- **target** (`t3.medium`): Docker Compose running Juice Shop and VAmPI.
  Reachable only from the attacker; nothing else can reach it, and it cannot
  reach anything on the internet beyond 80/443.
- Both VMs: Ubuntu 22.04, fixed private IPs, IMDSv2 required, no AWS
  credentials anywhere, no IAM resources.

## Prerequisites

- An AWS Academy Learner Lab session, started, with its lab region set to
  `us-east-1`.
- [Terraform](https://developer.hashicorp.com/terraform/install) ≥ 1.6.
- Your lab's SSH key pair, `vockey` — Learner Lab creates this automatically.
  Download its private key once from **AWS Details > SSH Key** in the Learner
  Lab UI and save it, e.g. to `~/Downloads/labsuser.pem`. Run
  `chmod 400 ~/Downloads/labsuser.pem`.

## Setup

1. In the Learner Lab UI, click **AWS Details**, then **Show** next to
   `AWS CLI`. Copy the block (it includes a session token) into
   `~/.aws/credentials`. **This expires in a few hours** — repeat this step
   whenever a command fails with an expired-token error.

2. Find your own public IPv4 address:

   ```bash
   curl -s https://checkip.amazonaws.com
   ```

3. In `terraform/`, copy `terraform.tfvars.example` to `terraform.tfvars` and
   set `student_cidr` to that address as a `/32`.

4. Deploy:

   ```bash
   cd terraform
   terraform init
   terraform plan
   terraform apply
   ```

   Setup finishes a few minutes after the instances are running — Docker has
   to install and pull two images. Check with:

   ```bash
   ssh -i ~/Downloads/labsuser.pem ubuntu@"$(terraform output -raw attacker_public_ip)" \
     '/opt/lab/check-lab.sh'
   ```

   Every line should say `ok`. If a line fails right after `apply`, wait a
   couple of minutes and run it again before assuming something is wrong.

5. Open the SSH tunnel on your laptop for ZAP and your browser (leave it
   running in its own terminal):

   ```bash
   terraform output -raw ssh_tunnel_command
   # paste and run the printed command
   ```

   Juice Shop: <http://localhost:3000>. VAmPI: <http://localhost:5001>.

6. Start the challenges at `handouts/00-rules-and-setup.md`.

## Restarting a session

Learner Lab sessions run out after about four hours and AWS stops your
instances. On your next session:

```bash
cd terraform
terraform apply -refresh-only   # picks up the new public IP after the restart
terraform output                # see the new ssh commands
```

If the instances show as stopped, start them from the EC2 console (Learner
Lab's IAM policy for the console is more reliable here than scripting it).
The Docker containers and firewall rules come back on their own — they are
started by systemd units that are already enabled, not by anything that only
runs once at first boot. Give it a minute, then re-run `check-lab.sh`.

**Juice Shop resets all of its data on every restart.** Save your evidence
before you stop for the day — see `handouts/00-rules-and-setup.md`.

## Refreshing outputs

Outputs like the attacker's public IP change after every stop/start cycle.
Refresh them without changing anything in AWS:

```bash
terraform apply -refresh-only
terraform output
```

If your own public IP changed too (a new network, a new day), update
`student_cidr` in `terraform.tfvars` and run `terraform apply` again — this
only touches the security group rule, not the instances.

## Destroying the lab

When you are done for good:

```bash
cd terraform
terraform destroy
```

This deletes both instances, the VPC and everything in it. It does not touch
your AWS Academy account itself. Local Terraform state
(`terraform/terraform.tfstate*`) is the only record of what was built — do not
delete it before running `destroy`, and do not commit it (see `.gitignore`).

## Repository layout

```text
terraform/    the infrastructure above
scripts/      user_data scripts, Docker Compose file, firewall rules, systemd units
handouts/     student-facing challenge sheets and fixture data
instructor/   answer key, viva questions, capture generator — not for students
```

`scripts/make-student-bundle.sh` builds `dist/student-bundle.zip` containing
only `README.md`, `terraform/`, `scripts/` and `handouts/` — it refuses to run
if anything from `instructor/` would end up inside.

## Known limitations

- `handouts/data/capture.pcapng` for Challenge 4 is not included in this
  repository. Generate it once, after deploying your own lab, with
  `instructor/generate-capture.sh`, then copy it into
  `handouts/data/capture.pcapng` before building the student bundle.
- The `DOCKER-USER` firewall rules block containers from opening new outbound
  connections and from reaching the host, but not DNS lookups made through
  Docker's embedded resolver on the host's behalf. This is documented in
  `scripts/docker-user-rules.sh`.
- VAmPI's regex email-update endpoint has a known denial-of-service flaw.
  It is intentionally excluded from every handout; do not test it.
