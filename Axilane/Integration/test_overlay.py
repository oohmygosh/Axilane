#!/usr/bin/env python3
import unittest
from overlay import merge_text, token_merge, merge_value, scalar, Overlap, product_owned, control

class OverlayTests(unittest.TestCase):
    def test_disjoint_lines(self):
        self.assertEqual(merge_text(b"a\nb\nc\n", b"A\nb\nc\n", b"a\nb\nC\n"), b"A\nb\nC\n")
    def test_disjoint_tokens(self):
        self.assertEqual(token_merge(b"let a = 1, b = 2\n", b"let a = 3, b = 2\n", b"let a = 1, b = 4\n"), b"let a = 3, b = 4\n")
        self.assertEqual(merge_text(b"let a = 1, b = 2\n", b"let a = 3, b = 2\n", b"let a = 1, b = 4\n"), b"let a = 3, b = 4\n")
    def test_overlapping_token_rejected(self):
        with self.assertRaises(Overlap):
            merge_text(b"let value = 1\n", b"let value = 2\n", b"let value = 3\n")
    def test_binary_rejected(self):
        with self.assertRaises(Overlap):
            merge_text(b"\0a", b"\0b", b"\0c")
    def test_structured_merge(self):
        self.assertEqual(merge_value({"a":1,"b":2}, {"a":3,"b":2}, {"a":1,"b":4}), {"a":3,"b":4})
    def test_owned_config(self):
        self.assertEqual(merge_value({"version":"1","api":1},{"version":"local","api":1},{"version":"2","api":2}, own_keys={"version"}), {"version":"local","api":2})
    def test_no_silent_conflict(self):
        with self.assertRaises(Overlap):
            scalar(1, 2, 3, "test")
    def test_control_boundaries(self):
        self.assertTrue(control("Upstream/CarWithin/App/Info.plist"))
        self.assertTrue(control(".github/workflows/example.yml"))
        self.assertTrue(product_owned("Axilane/Features/Handlebar/HandlebarControl.swift"))
        self.assertFalse(product_owned("App/ReceiverViewController.swift"))

if __name__ == "__main__":
    unittest.main()
