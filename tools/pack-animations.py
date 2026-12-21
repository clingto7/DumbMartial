"""Pack curated CC0 UAL1/UAL2 combat clips + custom martial-arts clips into assets/characters/fighter_rig.glb.

Run from repo root:
    /Applications/Blender.app/Contents/MacOS/Blender --background --python tools/pack-animations.py
"""

import json
import math
import os
import struct
import bpy
import mathutils

UAL1_PATH = "/tmp/dumbmartial-ual/UAL1_Standard.glb"
UAL2_PATH = "/tmp/dumbmartial-ual/UAL2_Standard.glb"
OUT_PATH = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "assets", "characters", "fighter_rig.glb"))

UAL1_KEEP = {
    "Idle_Loop",
    "Punch_Enter",
    "Punch_Jab",
    "Punch_Cross",
    "Hit_Chest",
    "Hit_Head",
    "Death01",
    "Crouch_Idle_Loop",
    "Jog_Fwd_Loop",
    "Roll",
}

UAL2_KEEP = {
    "Melee_Hook",
    "Idle_Shield_Loop",
    "Idle_Shield_Break",
    "Shield_Dash",
    "Hit_Knockback",
    "Slide_Start",
}


def get_fcurves(action):
    if hasattr(action, "layers") and len(action.layers) > 0:
        strip = action.layers[0].strips[0]
        if len(action.slots) > 0:
            return strip.channelbag(action.slots[0]).fcurves
    return getattr(action, "fcurves", [])


def clamp_pelvis_drift(action, max_xy=0.16):
    fcurves = get_fcurves(action)
    for fc in fcurves:
        if fc.data_path == 'pose.bones["pelvis"].location' and fc.array_index in (0, 1):
            pts = fc.keyframe_points
            if not pts:
                continue
            vals = [kp.co[1] for kp in pts]
            span = max(vals) - min(vals)
            if span > max_xy * 2.0:
                base = pts[0].co[1]
                scale = (max_xy * 2.0) / span
                for kp in pts:
                    kp.co[1] = base + (kp.co[1] - base) * scale
                    kp.handle_left[1] = base + (kp.handle_left[1] - base) * scale
                    kp.handle_right[1] = base + (kp.handle_right[1] - base) * scale


def capture_pose(arm):
    pose = {}
    for pb in arm.pose.bones:
        pose[pb.name] = (pb.location.copy(), pb.rotation_quaternion.copy())
    return pose


def apply_base_pose(arm, base_pose):
    for name, (loc, rot) in base_pose.items():
        pb = arm.pose.bones.get(name)
        if pb:
            pb.location = loc.copy()
            pb.rotation_quaternion = rot.copy()


def rot_bone(arm, name, rx=0.0, ry=0.0, rz=0.0):
    pb = arm.pose.bones.get(name)
    if not pb:
        return
    q = mathutils.Euler((math.radians(rx), math.radians(ry), math.radians(rz)), "XYZ").to_quaternion()
    pb.rotation_quaternion = pb.rotation_quaternion @ q


def key_all_major(arm, frame, bones):
    for name in bones:
        pb = arm.pose.bones.get(name)
        if pb:
            pb.keyframe_insert(data_path="rotation_quaternion", frame=frame)
            if name == "pelvis":
                pb.keyframe_insert(data_path="location", frame=frame)


KEYED_BONES = [
    "pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "Head",
    "clavicle_l", "upperarm_l", "lowerarm_l", "hand_l",
    "clavicle_r", "upperarm_r", "lowerarm_r", "hand_r",
    "thigh_l", "calf_l", "foot_l", "thigh_r", "calf_r", "foot_r",
]


def author_low_sweep(arm, base_pose):
    act = bpy.data.actions.new("Low_Sweep")
    act.use_fake_user = True
    arm.animation_data.action = act
    if hasattr(act, "slots") and len(act.slots) == 0:
        act.slots.new(id_type="OBJECT", name=arm.name)
    if hasattr(act, "slots") and len(act.slots) > 0:
        arm.animation_data.action_slot = act.slots[0]

    # Note: pelvis bone local +Y points world-up (+Z), local +Z points world-back (+Y).
    # thigh/calf local +X: -rx swings thigh FORWARD (-Y in Blender / +Z in glTF), +rx bends knee BACKWARD.
    # Frame 0: ready stance
    apply_base_pose(arm, base_pose)
    key_all_major(arm, 0, KEYED_BONES)

    # Frame 10: Telegraph — drop pelvis down, crouch left support leg, chamber right leg behind
    apply_base_pose(arm, base_pose)
    arm.pose.bones["pelvis"].location.y -= 0.34
    rot_bone(arm, "pelvis", rx=-14, ry=-28, rz=-12)
    rot_bone(arm, "spine_01", rx=-14, ry=-12)
    rot_bone(arm, "spine_02", rx=-10, ry=-10)
    rot_bone(arm, "Head", rx=18, ry=18)
    rot_bone(arm, "thigh_l", rx=-72, rz=-10)
    rot_bone(arm, "calf_l", rx=96)
    rot_bone(arm, "foot_l", rx=-24)
    rot_bone(arm, "thigh_r", rx=22, rz=-18)
    rot_bone(arm, "calf_r", rx=62)
    rot_bone(arm, "upperarm_l", rx=-20, rz=45)
    rot_bone(arm, "upperarm_r", rx=24, rz=-42)
    key_all_major(arm, 10, KEYED_BONES)

    # Frame 18: Peak contact — deep low sweep with right leg extended forward-across (+Z glTF)
    apply_base_pose(arm, base_pose)
    arm.pose.bones["pelvis"].location.y -= 0.42
    rot_bone(arm, "pelvis", rx=-18, ry=38, rz=14)
    rot_bone(arm, "spine_01", rx=-10, ry=-28)
    rot_bone(arm, "spine_02", rx=-8, ry=-22)
    rot_bone(arm, "Head", rx=16, ry=28)
    rot_bone(arm, "thigh_l", rx=-84, rz=-12)
    rot_bone(arm, "calf_l", rx=108)
    rot_bone(arm, "foot_l", rx=-24)
    rot_bone(arm, "thigh_r", rx=-78, rz=24)
    rot_bone(arm, "calf_r", rx=12)
    rot_bone(arm, "foot_r", rx=20)
    rot_bone(arm, "upperarm_l", rx=-32, rz=55)
    rot_bone(arm, "lowerarm_l", rx=-30)
    rot_bone(arm, "upperarm_r", rx=28, rz=-58)
    key_all_major(arm, 18, KEYED_BONES)

    # Frame 30: Recover toward balanced guard
    apply_base_pose(arm, base_pose)
    arm.pose.bones["pelvis"].location.y -= 0.08
    rot_bone(arm, "spine_01", rx=-6)
    key_all_major(arm, 30, KEYED_BONES)
    return act


def author_sidestep(arm, base_pose, direction):
    name = "Sidestep_Left" if direction < 0 else "Sidestep_Right"
    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    arm.animation_data.action = act
    if hasattr(act, "slots") and len(act.slots) == 0:
        act.slots.new(id_type="OBJECT", name=arm.name)
    if hasattr(act, "slots") and len(act.slots) > 0:
        arm.animation_data.action_slot = act.slots[0]

    # Frame 0: stance
    apply_base_pose(arm, base_pose)
    key_all_major(arm, 0, KEYED_BONES)

    # Frame 8: Telegraph dip & lateral weight load
    apply_base_pose(arm, base_pose)
    arm.pose.bones["pelvis"].location.y -= 0.14
    rot_bone(arm, "pelvis", rx=-8, rz=14 * direction)
    rot_bone(arm, "spine_01", rx=-10, rz=-12 * direction)
    rot_bone(arm, "thigh_l", rx=-30, rz=-10)
    rot_bone(arm, "calf_l", rx=46)
    rot_bone(arm, "thigh_r", rx=-30, rz=10)
    rot_bone(arm, "calf_r", rx=46)
    rot_bone(arm, "upperarm_l", rx=-25, rz=20)
    rot_bone(arm, "lowerarm_l", rx=-50)
    rot_bone(arm, "upperarm_r", rx=-25, rz=-20)
    rot_bone(arm, "lowerarm_r", rx=-50)
    key_all_major(arm, 8, KEYED_BONES)

    # Frame 16: Full lateral weave/step
    apply_base_pose(arm, base_pose)
    arm.pose.bones["pelvis"].location.y -= 0.18
    rot_bone(arm, "pelvis", rx=-12, ry=18 * direction, rz=22 * direction)
    rot_bone(arm, "spine_01", rx=-12, ry=-12 * direction, rz=-16 * direction)
    rot_bone(arm, "Head", rx=10, ry=-8 * direction)
    rot_bone(arm, "thigh_l", rx=-34, rz=-22)
    rot_bone(arm, "calf_l", rx=50)
    rot_bone(arm, "thigh_r", rx=-24, rz=22)
    rot_bone(arm, "calf_r", rx=38)
    rot_bone(arm, "upperarm_l", rx=-30, rz=15)
    rot_bone(arm, "lowerarm_l", rx=-65)
    rot_bone(arm, "upperarm_r", rx=-30, rz=-15)
    rot_bone(arm, "lowerarm_r", rx=-65)
    key_all_major(arm, 16, KEYED_BONES)

    # Frame 28: Plant & re-center
    apply_base_pose(arm, base_pose)
    key_all_major(arm, 28, KEYED_BONES)
    return act


def main():
    os.makedirs(os.path.dirname(OUT_PATH), exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)

    # 1. Import UAL1 for Armature + Mannequin + UAL1 clips
    bpy.ops.import_scene.gltf(filepath=UAL1_PATH)
    arm = bpy.data.objects["Armature"]
    mannequin = bpy.data.objects["Mannequin"]
    for obj in list(bpy.data.objects):
        if obj not in (arm, mannequin):
            bpy.data.objects.remove(obj, do_unlink=True)

    kept_actions = {}
    for act in list(bpy.data.actions):
        if act.name in UAL1_KEEP:
            act.use_fake_user = True
            clamp_pelvis_drift(act)
            kept_actions[act.name] = act
        else:
            bpy.data.actions.remove(act)

    # 2. Import UAL2 solely to merge its combat clips
    before_objs = set(bpy.data.objects)
    before_acts = set(bpy.data.actions)
    bpy.ops.import_scene.gltf(filepath=UAL2_PATH)
    for obj in list(bpy.data.objects):
        if obj not in before_objs:
            bpy.data.objects.remove(obj, do_unlink=True)

    for act in list(bpy.data.actions):
        if act in before_acts:
            continue
        if act.name in UAL2_KEEP:
            act.use_fake_user = True
            clamp_pelvis_drift(act)
            kept_actions[act.name] = act
        else:
            bpy.data.actions.remove(act)

    # 3. Capture Idle_Loop frame 0 as clean athletic base pose, then author missing moves
    bpy.context.view_layer.objects.active = arm
    if not arm.animation_data:
        arm.animation_data_create()
    idle_act = kept_actions["Idle_Loop"]
    arm.animation_data.action = idle_act
    if hasattr(idle_act, "slots") and len(idle_act.slots) > 0:
        arm.animation_data.action_slot = idle_act.slots[0]
    bpy.context.scene.frame_set(0)
    bpy.context.view_layer.update()
    base_pose = capture_pose(arm)

    kept_actions["Low_Sweep"] = author_low_sweep(arm, base_pose)
    kept_actions["Sidestep_Left"] = author_sidestep(arm, base_pose, -1.0)
    kept_actions["Sidestep_Right"] = author_sidestep(arm, base_pose, 1.0)

    # Reset pose & push NLA tracks so glTF exports every curated clip cleanly
    arm.animation_data.action = None
    for pb in arm.pose.bones:
        pb.location = (0.0, 0.0, 0.0)
        pb.rotation_quaternion = (1.0, 0.0, 0.0, 0.0)
        pb.scale = (1.0, 1.0, 1.0)

    for tr in list(arm.animation_data.nla_tracks):
        arm.animation_data.nla_tracks.remove(tr)

    for name in sorted(kept_actions):
        act = kept_actions[name]
        tr = arm.animation_data.nla_tracks.new()
        tr.name = name
        strip = tr.strips.new(name, 0, act)
        strip.name = name

    bpy.ops.outliner.orphans_purge(do_recursive=True)
    bpy.ops.export_scene.gltf(
        filepath=OUT_PATH,
        export_format="GLB",
        use_selection=False,
        export_animations=True,
        export_animation_mode="NLA_TRACKS",
        export_nla_strips_merged_animation_name="",
        export_optimize_animation_size=False,
    )

    with open(OUT_PATH, "rb") as f:
        header = f.read(20)
        magic, ver, total = struct.unpack("<4sII", header[:12])
        clen, ctype = struct.unpack("<I4s", header[12:20])
        meta = json.loads(f.read(clen))
    anims = sorted(a.get("name", "") for a in meta.get("animations", []))
    print("EXPORTED:", OUT_PATH, "bytes:", os.path.getsize(OUT_PATH))
    print("ANIMS (%d):" % len(anims), anims)


if __name__ == "__main__":
    main()
