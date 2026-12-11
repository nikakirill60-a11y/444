"""User-supplied editor poses must reach item display without touching assets."""
import json
import unittest
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]

class SubmittedPosesTest(unittest.TestCase):
    def test_submitted_display(self):
        data = json.loads((ROOT / 'docs/item-poses/MinETRO_items_poses.txt').read_text())
        self.assertEqual(data['format'], 'minetro-item-poses')
        self.assertEqual(len(data['items']), 3)
        for item, entry in data['items'].items():
            name = item.split(':')[1]
            model = json.loads((ROOT / f'src/main/resources/assets/metroport/models/item/{name}.json').read_text())
            self.assertEqual(model['parent'], 'item/handheld')
            for context, pose in entry['display'].items():
                if context == 'gui' and context not in model['display']:
                    self.assertEqual(pose, dict(translation=[0,0,0], rotation=[0,0,0], scale=[1,1,1]))
                else:
                    self.assertEqual(model['display'][context], pose, (name, context))

if __name__ == '__main__':
    unittest.main()
