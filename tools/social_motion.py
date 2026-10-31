"""Small authored social motions layered onto the existing Mixamo rigs.
Targets are metres relative to hips. Originals and walking cycles stay untouched.
"""
import math

def frame_range(spec, original):
    start,end=map(float,spec.get('source_range',original))
    if not all(map(math.isfinite,(start,end))) or start<original[0] or end>original[1] or end<=start:
        raise ValueError('Source trim lies outside animation: '+str((start,end,original)))
    return start,end

def arm_targets(kind,t):
    t=max(0.,min(1.,t))
    pulse=math.sin(math.pi*t)**2
    if kind=='read':
        # One gentle page turn, followed by a pause with both hands on the book.
        turn=math.sin(math.pi*max(0,min(1,(t-.45)/.35)))**2
        return {'Left':(.14,-.23,.19),'Right':(-.14+.25*turn,-.23-.025*turn,.19+.05*turn)}
    if kind=='give': return {'Right':(-.15,-.18-.25*pulse,.14+.07*pulse)}
    if kind=='receive': return {'Right':(-.15,-.38+.20*pulse,.20-.06*pulse),'Left':(.13,-.30+.12*pulse,.16)}
    if kind=='clean':
        sweep=math.sin(2*math.pi*t)
        return {'Left':(.08+.07*sweep,-.22,.22),'Right':(-.07+.12*sweep,-.34,.03)}
    return {}

def apply(arm,kind,t):
    """Analytical two-bone arm posing; bend elbows outwards, never stretch bones."""
    if not kind:return
    import bpy
    from mathutils import Vector,Matrix
    def bone(name): return next(b for b in arm.pose.bones if b.name.endswith(name))
    def world(b): return arm.matrix_world@b.head
    def point_bone(b,target):
        origin=world(b);direction=(target-origin).normalized()
        local=(arm.matrix_world.inverted().to_3x3()@direction).normalized()
        mat=b.matrix.copy();rot=mat.to_quaternion();correction=(rot@Vector((0,1,0))).rotation_difference(local)
        b.matrix=Matrix.LocRotScale(mat.translation,correction@rot,mat.to_scale())
        bpy.context.view_layer.update()
    hips=world(bone('Hips'))
    for side,offset in arm_targets(kind,t).items():
        upper,fore,hand=(bone(side+x) for x in ['Arm','ForeArm','Hand'])
        shoulder=world(upper);target=hips+Vector(offset)
        l1=(world(fore)-shoulder).length;l2=(world(hand)-world(fore)).length
        axis=(target-shoulder).normalized();dist=min((target-shoulder).length,l1+l2-.002)
        dist=max(abs(l1-l2)+.002,dist);target=shoulder+axis*dist
        along=(l1*l1-l2*l2+dist*dist)/(2*dist)
        height=math.sqrt(max(0,l1*l1-along*along))
        pole=Vector((1 if side=='Left' else -1,.15,-.5));bend=(pole-axis*pole.dot(axis)).normalized()
        elbow=shoulder+axis*along+bend*height
        point_bone(upper,elbow);point_bone(fore,target)
        # Keep the wrist aligned with the forearm; avoid source talking wrist flips.
        point_bone(hand,target+Vector((0,-.10,.02)))
    if kind=='read':
        head=bone('Head');mat=head.matrix.copy()
        from mathutils import Quaternion
        head.matrix=Matrix.LocRotScale(mat.translation,Quaternion((1,0,0),math.radians(10))@mat.to_quaternion(),mat.to_scale())
        bpy.context.view_layer.update()


def upright(arm):
    """Compensate the cross-legged hip tilt when combining a seated source torso."""
    import bpy
    from mathutils import Vector,Matrix
    b=next(b for b in arm.pose.bones if b.name.endswith('Spine'))
    mat=b.matrix.copy();rot=mat.to_quaternion()
    local=(arm.matrix_world.inverted().to_3x3()@Vector((0,-.08,1))).normalized()
    correction=(rot@Vector((0,1,0))).rotation_difference(local)
    b.matrix=Matrix.LocRotScale(mat.translation,correction@rot,mat.to_scale())
    bpy.context.view_layer.update()
