# Submitted item poses

`MinETRO_items_poses.txt` is the original user submission from the offline editor v1.
Validated with `tools/item-pose-editor/core.mjs` and applied to the three existing
`assets/metroport/models/item/blackrazid_*.json` resources. The `minetro:` prefix
is the editor's project ID, not a replacement game resource namespace.

Only first-person right-hand poses differ from the previous resources:

| Item | Translation (1/16 block) | Rotation (degrees) | Scale |
| --- | --- | --- | --- |
| Flashlight | -0.85, 1.7, 0 | -15, 185.5, 41.5 | 2, 2, 2 |
| Flask | -3.35, 1, 0 | 0, 0, 0 | 2, 2, 2 |
| Dynamo | -11.8, 1, 0 | -87, 0, 178 | 4, 4, 4 |

Other exported contexts match their existing values. The editor's synthetic
identity GUI fallback is not written over the model's inherited GUI transform.
Meshes, textures, renderer code and launcher distribution are unchanged.
No pull request or automatic deployment requested. No built JAR or Minecraft
runtime verification is claimed; the editor camera and arm guides are approximate.

Checks: `python -m unittest discover -s tests -p test_item_pose_submission.py`
(1 passed); `node --test tools/item-pose-editor/core.test.mjs` (4 passed).
