#!/usr/bin/env python3
"""Reference solution for handouts/05-triage.md. One acceptable approach, not
the only one — see instructor/answer-key.md for the dedup cases it accepts
and the one it deliberately refuses to merge.

Standard library only. No network access.

    python3 triage-reference.py SCAN_DIR --out findings.json
"""
from __future__ import annotations

import argparse
import json
import sys
import xml.etree.ElementTree as ET
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any, Iterable

# Addresses that name the same lab target. See handouts/00-rules-and-setup.md:
# ffuf ran directly against the target; ZAP ran through the SSH tunnel.
HOST_ALIASES = {
    "10.20.1.20": "target",
    "localhost": "target",
    "127.0.0.1": "target",
}

SEVERITY_ORDER = {"critical": 0, "high": 1, "medium": 2, "low": 3, "info": 4}

# ZAP risk code -> our severity scale.
ZAP_RISK_TO_SEVERITY = {"3": "high", "2": "medium", "1": "low", "0": "info"}

# Path fragments that make an otherwise plain "endpoint exists" ffuf hit
# worth flagging as information disclosure rather than mere discovery.
# Deliberately short and literal: a keyword list is a judgement call, not a
# ground truth, and it is meant to be argued with.
INFO_DISCLOSURE_HINTS = ("logs", "debug", "encryptionkeys", "metrics", "ftp")


@dataclass
class Finding:
    host: str  # normalised, e.g. "target"
    port: int
    path: str  # normalised: lowercase, no leading slash, no trailing slash
    parameter: str  # "" if none
    issue_type: str
    severity: str
    sources: set[str] = field(default_factory=set)
    evidence_count: int = 0

    def key(self) -> tuple[str, int, str, str, str]:
        # The merge rule: same normalised location, same parameter, same
        # issue type. Two tools reporting different issue types at the same
        # path (e.g. ffuf's "an endpoint exists" vs ZAP's "it's injectable")
        # are related, not duplicates, so they are kept apart on purpose.
        return (self.host, self.port, self.path, self.parameter, self.issue_type)

    def to_dict(self) -> dict[str, Any]:
        d = dict(self.__dict__)
        d["sources"] = sorted(self.sources)
        return d


def normalise_host(raw: str) -> str:
    return HOST_ALIASES.get(raw.strip().lower(), raw.strip().lower())


def normalise_path(raw: str) -> str:
    path = raw.split("?", 1)[0].split("#", 1)[0]
    return path.strip().strip("/").lower()


def classify_ffuf_issue(path: str, status: int) -> str:
    if status in (401, 403):
        return "auth-required-endpoint"
    if status >= 500:
        return "server-error"
    if any(hint in path for hint in INFO_DISCLOSURE_HINTS):
        return "info-disclosure"
    return "exposed-endpoint"


def classify_zap_issue(alert_name: str) -> str:
    name = alert_name.lower()
    if "sql injection" in name:
        return "sql-injection"
    if "information disclosure" in name:
        return "info-disclosure"
    if "csrf" in name:
        return "missing-csrf-protection"
    if "cookie" in name:
        return "cookie-scoping"
    # Fall back to a slug of the alert name rather than dropping it.
    return "-".join(name.split()) or "unclassified"


def skip(path: Path, reason: str) -> None:
    print(f"skipping {path.name}: {reason}", file=sys.stderr)


def parse_nmap(path: Path) -> Iterable[Finding]:
    try:
        tree = ET.parse(path)
    except ET.ParseError as exc:
        skip(path, f"not valid XML ({exc})")
        return
    for host_el in tree.getroot().findall("host"):
        addr_el = host_el.find("address")
        if addr_el is None:
            continue
        host = normalise_host(addr_el.get("addr", ""))
        for port_el in host_el.findall(".//port"):
            state_el = port_el.find("state")
            if state_el is None or state_el.get("state") != "open":
                continue
            try:
                port = int(port_el.get("portid", ""))
            except ValueError:
                continue
            svc_el = port_el.find("service")
            product = (svc_el.get("product", "") if svc_el is not None else "") or "unknown"
            yield Finding(
                host=host,
                port=port,
                path="",
                parameter="",
                issue_type="open-port",
                severity="info",
                sources={f"nmap:{product}"},
                evidence_count=1,
            )


def parse_ffuf(path: Path) -> Iterable[Finding]:
    try:
        data = json.loads(path.read_text())
    except (json.JSONDecodeError, OSError) as exc:
        skip(path, f"could not read JSON ({exc})")
        return
    for result in data.get("results", []):
        try:
            host_raw, port_raw = result["host"].rsplit(":", 1)
            status = int(result["status"])
            port = int(port_raw)
        except (KeyError, ValueError):
            skip(path, f"malformed result {result!r}")
            continue
        fuzz_path = normalise_path(result.get("input", {}).get("FUZZ", ""))
        yield Finding(
            host=normalise_host(host_raw),
            port=port,
            path=fuzz_path,
            parameter="",
            issue_type=classify_ffuf_issue(fuzz_path, status),
            severity="info" if status < 400 else "low",
            sources={f"ffuf:{status}"},
            evidence_count=1,
        )


def parse_zap(path: Path) -> Iterable[Finding]:
    try:
        data = json.loads(path.read_text())
    except (json.JSONDecodeError, OSError) as exc:
        skip(path, f"could not read JSON ({exc})")
        return
    for site in data.get("site", []):
        for alert in site.get("alerts", []):
            issue_type = classify_zap_issue(alert.get("name", ""))
            severity = ZAP_RISK_TO_SEVERITY.get(alert.get("riskcode", ""), "info")
            for instance in alert.get("instances", []) or [{}]:
                uri = instance.get("uri", "")
                if "://" not in uri:
                    skip(path, f"instance with no URI for {alert.get('name')!r}")
                    continue
                _, _, rest = uri.partition("://")
                host_port, _, url_path = rest.partition("/")
                host_raw, _, port_raw = host_port.partition(":")
                port = int(port_raw) if port_raw.isdigit() else (443 if uri.startswith("https") else 80)
                yield Finding(
                    host=normalise_host(host_raw),
                    port=port,
                    path=normalise_path(url_path),
                    parameter=instance.get("param", "") or "",
                    issue_type=issue_type,
                    severity=severity,
                    sources={f"zap:{alert.get('alert', 'alert')}"},
                    evidence_count=1,
                )


PARSERS = {
    "nmap.xml": parse_nmap,
}


def parse_file(path: Path) -> Iterable[Finding]:
    if path.name in PARSERS:
        return PARSERS[path.name](path)
    if path.name.startswith("ffuf") and path.suffix == ".json":
        return parse_ffuf(path)
    if path.name == "zap.json":
        return parse_zap(path)
    skip(path, "unrecognised filename, not parsed")
    return []


def merge(findings: Iterable[Finding]) -> list[Finding]:
    merged: dict[tuple, Finding] = {}
    for finding in findings:
        key = finding.key()
        if key in merged:
            existing = merged[key]
            existing.sources |= finding.sources
            existing.evidence_count += finding.evidence_count
            if SEVERITY_ORDER[finding.severity] < SEVERITY_ORDER[existing.severity]:
                existing.severity = finding.severity
        else:
            merged[key] = finding
    return sorted(
        merged.values(),
        key=lambda f: (SEVERITY_ORDER.get(f.severity, 9), f.port, f.path),
    )


def run(scan_dir: Path) -> list[Finding]:
    all_findings: list[Finding] = []
    for path in sorted(scan_dir.iterdir()):
        if path.is_file():
            all_findings.extend(parse_file(path))
    return merge(all_findings)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("scan_dir", type=Path)
    parser.add_argument("--out", type=Path, default=Path("findings.json"))
    args = parser.parse_args()

    if not args.scan_dir.is_dir():
        parser.error(f"{args.scan_dir} is not a directory")

    findings = run(args.scan_dir)
    args.out.write_text(json.dumps([f.to_dict() for f in findings], indent=2) + "\n")
    print(f"{len(findings)} deduplicated finding(s) written to {args.out}")


if __name__ == "__main__":
    main()
