"""Lock the pelvis/legs while retaining source upper-body animation."""
import bpy
from mathutils import Vector, Matrix

def lower_bones(arm):
    return [b for b in arm.pose.bones if b.name.endswith('Hips') or any(part in b.name for part in ('UpLeg','Leg','Foot','ToeBase'))]

def capture(arm, pose):
    bpy.context.view_layer.update()
    basis={b.name:b.matrix_basis.copy() for b in arm.pose.bones}
    arm.animation_data.action=None
    for name,matrix in basis.items(): arm.pose.bones[name].matrix_basis=matrix
    bpy.context.view_layer.update()
    if pose == 'kneel':
        hips=next(b for b in arm.pose.bones if b.name.endswith('Hips'))
        matrix=hips.matrix.copy()
        point=arm.matrix_world@matrix.translation
        point.z=.30
        matrix.translation=arm.matrix_world.inverted()@point
        hips.matrix=matrix
        bpy.context.view_layer.update()
        # Knees forward/down, shins folded back along the floor; both feet stay low.
        for suffix, direction in [('UpLeg',(0,-.48,-.877)),('Leg',(0,.985,-.173)),('Foot',(0,.995,.1)),('ToeBase',(0,.995,.1))]:
            for side in ['Left','Right']:
                bone=next((b for b in arm.pose.bones if b.name.endswith(side+suffix)),None)
                if bone is None: continue
                world_direction=Vector(direction).normalized()
                local_direction=(arm.matrix_world.inverted().to_3x3()@world_direction).normalized()
                matrix=bone.matrix.copy()
                rotation=matrix.to_quaternion()
                correction=(rotation@Vector((0,1,0))).rotation_difference(local_direction)
                bone.matrix=Matrix.LocRotScale(matrix.translation,correction@rotation,matrix.to_scale())
                bpy.context.view_layer.update()
    return {b.name:b.matrix_basis.copy() for b in lower_bones(arm)}

def apply(arm, transforms):
    for name,matrix in transforms.items(): arm.pose.bones[name].matrix_basis=matrix
    bpy.context.view_layer.update()


def strip_lower_channels(action, names):
    collections=[]
    if hasattr(action,'layers'):
        for layer in action.layers:
            for strip in layer.strips:
                if hasattr(strip,'channelbag'):
                    for slot in action.slots:
                        bag=strip.channelbag(slot)
                        if bag: collections.append(bag.fcurves)
    elif hasattr(action,'fcurves'): collections.append(action.fcurves)
    for curves in collections:
        for curve in list(curves):
            if any(('pose.bones["'+name+'"]') in curve.data_path for name in names): curves.remove(curve)

def curves(action):
    if hasattr(action,'layers'):
        for layer in action.layers:
            for strip in layer.strips:
                if hasattr(strip,'channelbag'):
                    for slot in action.slots:
                        bag=strip.channelbag(slot)
                        if bag:
                            yield from bag.fcurves
    elif hasattr(action,'fcurves'):
        yield from action.fcurves
