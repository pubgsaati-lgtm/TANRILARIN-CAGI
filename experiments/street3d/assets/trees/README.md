# Village tree source

Source: user-provided `jacaranda_tree_4k.blend.zip` from Downloads. The original archive remains unchanged and is not committed. Preserve the source asset licensing terms when redistributing.

The runtime GLB includes the separate trunk, branching mesh and complete sampled leaf cards. Generic decimation is only applied to wood; leaf UV silhouettes are retained. Textures are embedded, foliage uses alpha masking and double-sided rendering. The model is grounded and uniformly normalized; runtime instances vary only scale and rotation.

Rebuild with Blender in background mode using `experiments/street3d/tools/export_village_tree.py -- path/to/jacaranda_tree_4k.blend`, followed by `python experiments/street3d/tools/optimize_tree_glb.py`. No game window is needed.

Runtime uses shared meshes/materials and spatial MultiMesh batches. Village roads, building footprints and entrances exclude tree placement.
