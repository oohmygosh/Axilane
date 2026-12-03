#!/usr/bin/env python3
import os
import subprocess
import tempfile
import unittest
from pathlib import Path
from mirror import snapshot, tree, PREFIX, REVISION

class MirrorIsolation(unittest.TestCase):
    def test_product_unchanged(self):
        previous = Path.cwd()
        with tempfile.TemporaryDirectory() as work:
            try:
                os.chdir(work)
                def git(*args):
                    return subprocess.check_output(["git", *args], text=True).strip()
                git("init", "-q")
                git("config", "user.email", "test@example.invalid")
                git("config", "user.name", "Test")
                Path("android").mkdir()
                Path("android/model.kt").write_text("upstream original")
                git("add", "."); git("commit", "-qm", "upstream")
                upstream = git("rev-parse", "HEAD")
                Path("android/model.kt").write_text("Axilane independent")
                Path("App").mkdir(); Path("App/Receiver.swift").write_text("Axilane iOS")
                git("add", "."); git("commit", "-qm", "product")
                base = git("rev-parse", "HEAD")
                candidate = snapshot(base, upstream)
                self.assertEqual({p:e for p,e in tree(candidate).items() if not p.startswith(PREFIX) and p != REVISION}, tree(base))
                self.assertEqual(git("show", candidate+":Upstream/CarWithin/android/model.kt"), "upstream original")
                self.assertEqual(snapshot(candidate, upstream), candidate)
            finally:
                os.chdir(previous)

if __name__ == "__main__":
    unittest.main()
