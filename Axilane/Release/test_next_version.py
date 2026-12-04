import unittest
from next_version import next_version
class IndependentVersions(unittest.TestCase):
    def test_independent(self):
        tags = ["v1.0.0.1", "ios-v1.0.0.2", "android-v1.0.0.1"]
        self.assertEqual(next_version("ios",tags),"1.0.0.3")
        self.assertEqual(next_version("android",tags),"1.0.0.2")
    def test_current(self):
        self.assertEqual(next_version("ios",["ios-v1.0.0.2"],current=True),"1.0.0.2")
        self.assertEqual(next_version("android",[],baseline="1.0.0.2",current=True),"1.0.0.2")
    def test_unrelated_tags(self):
        self.assertEqual(next_version("ios",["android-v9.0.0.9"]),"1.0.0.2")
        self.assertEqual(next_version("android",["v9.0.0.9"]),"1.0.0.2")
if __name__ == "__main__":
    unittest.main()
