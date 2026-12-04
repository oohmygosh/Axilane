import unittest
from next_version import allocation

class IndependentVersions(unittest.TestCase):
    def test_legacy(self):
        tags = ["v1.0.0.9", "ios-v1.0.0.2", "android-v1.0.0.4"]
        self.assertEqual(allocation("ios", tags), ("1.0.1", 10))
        self.assertEqual(allocation("android", tags), ("1.0.1", 5))
    def test_modern(self):
        tags = ["android-v1.0.0.4", "android-v1.0.1", "android-v1.0.2"]
        self.assertEqual(allocation("android", tags), ("1.0.3", 7))
        self.assertEqual(allocation("android", tags, current=True), ("1.0.2", 6))
    def test_unrelated(self):
        self.assertEqual(allocation("ios", ["android-v9.0.0.9"]), ("1.0.1", 3))
        self.assertEqual(allocation("android", ["v9.0.0.9"]), ("1.0.1", 3))

if __name__ == "__main__":
    unittest.main()
