import unittest
from next_version import next_version, build_code

class IndependentVersions(unittest.TestCase):
    def test_legacy_migration(self):
        tags=["ios-v1.0.0.3","android-v1.0.0.2","v1.0.0.1"]
        self.assertEqual(next_version("ios",tags),"1.0.1")
        self.assertEqual(next_version("android",tags),"1.0.1")
    def test_independent(self):
        tags=["ios-v1.0.1","android-v1.0.2"]
        self.assertEqual(next_version("ios",tags),"1.0.2")
        self.assertEqual(next_version("android",tags),"1.0.3")
    def test_current(self):
        self.assertEqual(next_version("ios",["ios-v1.0.2"],current=True),"1.0.2")
        self.assertEqual(next_version("android",[],current=True),"1.0.1")
    def test_unrelated(self):
        self.assertEqual(next_version("ios",["android-v9.0.0.9"]),"1.0.1")
        self.assertEqual(next_version("android",["v9.0.0.9"]),"1.0.1")
    def test_numeric_and_rollover(self):
        self.assertEqual(next_version("ios",["ios-v1.0.9","ios-v1.0.10"]),"1.0.11")
        self.assertEqual(next_version("ios",["ios-v1.0.999"]),"1.1.0")
        self.assertGreater(build_code("1.1.0"),build_code("1.0.999"))
        self.assertGreater(build_code("2.0.0"),build_code("1.999.999"))
    def test_build(self):
        self.assertEqual(build_code("1.0.1"),101)
        self.assertGreater(build_code("1.0.1"),3)
        for invalid in ["1.0.0.3","1.0.01","1.0.1000"]:
            with self.assertRaises(ValueError): build_code(invalid)

if __name__=="__main__":
    unittest.main()
