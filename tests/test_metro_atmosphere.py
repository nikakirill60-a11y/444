"""Package and optional desktop-GLSL validation, not a Minecraft render test."""
import hashlib
import importlib.util
import json
import os
from pathlib import Path
import re
import subprocess
import tempfile
import unittest
import zipfile
ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location('atmosphere', ROOT / 'tools/metro-atmosphere/build.py')
builder = importlib.util.module_from_spec(spec)
spec.loader.exec_module(builder)

class AtmosphereTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.paths = builder.build()

    def test_three_distinct_valid_packs(self):
        hashes = json.loads((builder.OUT / 'SHA256SUMS.json').read_text())
        self.assertEqual(len(set(hashes.values())), 3)
        for quality, path in enumerate(self.paths):
            self.assertEqual(hashlib.sha256(path.read_bytes()).hexdigest(), hashes[path.name])
            with zipfile.ZipFile(path) as z:
                self.assertIsNone(z.testzip())
                self.assertIn('shaders/final.fsh', z.namelist())
                text = z.read('shaders/final.fsh').decode()
                self.assertTrue(text.startswith('#version 120\n'))
                self.assertIn(f'#define QUALITY {quality}\n', text)
                self.assertNotIn('@QUALITY@', text)
                self.assertNotIn('@OVERWORLD@', text)
                for dimension in ('world-1', 'world1'):
                    self.assertIn('#define OVERWORLD 0', z.read(f'shaders/{dimension}/final.fsh').decode())
                self.assertIn('#define OVERWORLD 1', text)
                for language in ('ru_ru', 'en_us'):
                    self.assertIn('option.EXPOSURE=', z.read(f'shaders/lang/{language}.lang').decode())
                self.assertNotIn('shadowtex', text)
                options = z.read('shaders/shaders.properties').decode()
                for effect in ('BLOOM_STRENGTH', 'SUN_SHAFTS', 'SHARPNESS', 'AO_STRENGTH'):
                    self.assertEqual(effect in options, quality > 0)
                self.assertEqual('GRAIN' in options, quality == 2)

    def test_repeatable_bundle(self):
        bundle = builder.OUT / 'MinETRO_Atmosphere_All_v2.zip'
        before = bundle.read_bytes()
        builder.build()
        self.assertEqual(before, bundle.read_bytes())
        with zipfile.ZipFile(bundle) as z:
            for path in self.paths:
                self.assertEqual(z.read(path.name), path.read_bytes())

    @unittest.skipUnless(os.environ.get('GLSLANG_VALIDATOR'), 'Set GLSLANG_VALIDATOR for GLSL compile/link')
    def test_glsl120_compile_and_link_default_and_option_extremes(self):
        for path in self.paths:
            with zipfile.ZipFile(path) as z, tempfile.TemporaryDirectory() as td:
                vertex = Path(td) / 'final.vert'
                fragment = Path(td) / 'final.frag'
                vertex.write_bytes(z.read('shaders/final.vsh'))
                for shader in ('shaders/final.fsh', 'shaders/world-1/final.fsh', 'shaders/world1/final.fsh'):
                    original = z.read(shader).decode()
                    for mode in ('default', 'min', 'max'):
                        def replace(match):
                            values = match.group(3).split()
                            value = values[0 if mode == 'min' else -1]
                            return f'#define {match.group(1)} {value} // [{match.group(3)}]'
                        source = original if mode == 'default' else re.sub(r'^#define (\w+) ([\d.]+) // \[([^\]]+)\]', replace, original, flags=re.M)
                        fragment.write_text(source)
                        result = subprocess.run([os.environ['GLSLANG_VALIDATOR'], '-l', str(vertex), str(fragment)], capture_output=True, text=True)
                        self.assertEqual(result.returncode, 0, f'{path.name} {mode}\n{result.stdout}\n{result.stderr}')


    @unittest.skipUnless(os.environ.get('GLSLANG_VALIDATOR'), 'Set GLSLANG_VALIDATOR for preprocessing')
    def test_lite_and_dimensions_remove_expensive_features(self):
        for quality, path in enumerate(self.paths):
            with zipfile.ZipFile(path) as z, tempfile.TemporaryDirectory() as td:
                fragment = Path(td) / 'final.frag'
                for shader in ('shaders/final.fsh', 'shaders/world-1/final.fsh', 'shaders/world1/final.fsh'):
                    fragment.write_bytes(z.read(shader))
                    result = subprocess.run([os.environ['GLSLANG_VALIDATOR'], '-E', str(fragment)], capture_output=True, text=True)
                    self.assertEqual(result.returncode, 0, result.stderr)
                    self.assertEqual('float ray =' in result.stdout, quality > 0 and shader == 'shaders/final.fsh')
                    self.assertEqual('vec3 bloom =' in result.stdout, quality > 0)
                    self.assertEqual('float occ =' in result.stdout, quality > 0)
                    self.assertEqual('float noise =' in result.stdout, quality == 2)

if __name__ == '__main__':
    unittest.main()
