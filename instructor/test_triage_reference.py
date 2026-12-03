#!/usr/bin/env python3
"""Tests for triage-reference.py. Run: python3 -m unittest instructor.test_triage_reference
from the repo root, or directly from this directory."""
import importlib.util
import sys
import unittest
from pathlib import Path

spec = importlib.util.spec_from_file_location(
    "triage_reference", Path(__file__).with_name("triage-reference.py")
)
triage_reference = importlib.util.module_from_spec(spec)
spec.loader.exec_module(triage_reference)
sys.modules["triage_reference"] = triage_reference

Finding = triage_reference.Finding


class TestNormalise(unittest.TestCase):
    def test_host_aliases_collapse(self):
        self.assertEqual(triage_reference.normalise_host("10.20.1.20"), "target")
        self.assertEqual(triage_reference.normalise_host("localhost"), "target")
        self.assertEqual(triage_reference.normalise_host("127.0.0.1"), "target")
        self.assertEqual(triage_reference.normalise_host("evil.example"), "evil.example")

    def test_path_strips_query_and_slashes(self):
        self.assertEqual(triage_reference.normalise_path("/Rest/Products/Search/?q=1"), "rest/products/search")
        self.assertEqual(triage_reference.normalise_path(""), "")


class TestMerge(unittest.TestCase):
    def test_same_key_merges_sources_and_keeps_worse_severity(self):
        a = Finding("target", 3000, "support/logs", "", "info-disclosure", "low", {"ffuf:200"}, 1)
        b = Finding("target", 3000, "support/logs", "", "info-disclosure", "medium", {"zap:x"}, 1)
        merged = triage_reference.merge([a, b])
        self.assertEqual(len(merged), 1)
        self.assertEqual(merged[0].sources, {"ffuf:200", "zap:x"})
        self.assertEqual(merged[0].evidence_count, 2)
        self.assertEqual(merged[0].severity, "medium")  # medium outranks low

    def test_different_issue_type_same_path_is_not_merged(self):
        # The documented limitation: an ffuf "it exists" hit and a ZAP
        # "it's injectable" alert at the same path are related, not
        # duplicates, under this key.
        a = Finding("target", 3000, "rest/products/search", "", "exposed-endpoint", "info", {"ffuf:200"}, 1)
        b = Finding("target", 3000, "rest/products/search", "q", "sql-injection", "high", {"zap:x"}, 1)
        merged = triage_reference.merge([a, b])
        self.assertEqual(len(merged), 2)

    def test_sort_is_stable_by_severity_then_port_then_path(self):
        low = Finding("target", 3000, "b", "", "t", "low", set(), 0)
        high = Finding("target", 3000, "a", "", "t", "high", set(), 0)
        merged = triage_reference.merge([low, high])
        self.assertEqual([f.severity for f in merged], ["high", "low"])


class TestParsers(unittest.TestCase):
    SCAN_DIR = Path(__file__).parent.parent / "handouts" / "data" / "sample-scan"

    def test_fixtures_parse_without_crashing(self):
        findings = triage_reference.run(self.SCAN_DIR)
        self.assertGreater(len(findings), 0)

    def test_cross_tool_alias_merge_happens(self):
        findings = triage_reference.run(self.SCAN_DIR)
        info_disclosure = [f for f in findings if f.issue_type == "info-disclosure" and f.path == "support/logs"]
        self.assertEqual(len(info_disclosure), 1)
        sources = info_disclosure[0].sources
        self.assertTrue(any(s.startswith("ffuf:") for s in sources))
        self.assertTrue(any(s.startswith("zap:") for s in sources))

    def test_sql_injection_and_bare_endpoint_hit_stay_separate(self):
        findings = triage_reference.run(self.SCAN_DIR)
        at_search_path = [f for f in findings if f.path == "rest/products/search"]
        issue_types = {f.issue_type for f in at_search_path}
        self.assertIn("sql-injection", issue_types)
        self.assertIn("exposed-endpoint", issue_types)

    def test_unrecognised_file_is_skipped_not_fatal(self):
        import tempfile

        with tempfile.TemporaryDirectory() as tmp:
            tmp_path = Path(tmp)
            (tmp_path / "unknown.txt").write_text("not a scan file")
            findings = triage_reference.run(tmp_path)
            self.assertEqual(findings, [])


if __name__ == "__main__":
    unittest.main()
