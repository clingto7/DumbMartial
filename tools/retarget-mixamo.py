"""Retarget downloaded Mixamo martial-arts FBX clips onto assets/characters/fighter_rig.glb.

Run from repo root:
    /Applications/Blender.app/Contents/MacOS/Blender --background --python tools/retarget-mixamo.py
"""

import json
import os
import struct
import bpy

RIG_PATH = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "assets", "characters", "fighter_rig.glb"))
OUT_PATH = RIG_PATH

MIXAMO_CLIPS = [
    ("Mixamo_Roundhouse", "/Users/m1zu/Downloads/Roundhouse Kick.fbx"),
    ("Mixamo_Elbow", "/Users/m1zu/Downloads/Elbow Punch.fbx"),
    ("Mixamo_PunchCombo", "/Users/m1zu/Downloads/Punch Combo.fbx"),
    ("Mixamo_StomachHit", "/Users/m1zu/Downloads/Stomach Hit.fbx"),
    ("Mixamo_ShovedSpin", "/Users/m1zu/Downloads/Shoved Reaction With Spin.fbx"),
]

# Mixamo bone -> fighter_rig bone
BONE_MAP = {
    "mixamorig:Hips": "pelvis",
    "mixamorig:Spine": "spine_01",
    "mixamorig:Spine1": "spine_02",
    "mixamorig:Spine2": "spine_03",
    "mixamorig:Neck": "neck_01",
    "mixamorig:Head": "Head",
    "mixamorig:LeftShoulder": "clavicle_l",
    "mixamorig:LeftArm": "upperarm_l",
    "mixamorig:LeftForeArm": "lowerarm_l",
    "mixamorig:LeftHand": "hand_l",
    "mixamorig:RightShoulder": "clavicle_r",
    "mixamorig:RightArm": "upperarm_r",
    "mixamorig:RightForeArm": "lowerarm_r",
    "mixamorig:RightHand": "hand_r",
    "mixamorig:LeftUpLeg": "thigh_l",
    "mixamorig:LeftLeg": "calf_l",
    "mixamorig:LeftFoot": "foot_l",
    "mixamorig:RightUpLeg": "thigh_r",
    "mixamorig:RightLeg": "calf_r",
    "mixamorig:RightFoot": "foot_r",
}


def ensure_slot(arm, act):
    if hasattr(act, "slots") and len(act.slots) == 0:
        act.slots.new(id_type="OBJECT", name=arm.name)
    if hasattr(act, "slots") and len(act.slots) > 0:
        arm.animation_data.action_slot = act.slots[0]


def reset_pose(arm):
    for pb in arm.pose.bones:
        pb.location = (0.0, 0.0, 0.0)
        pb.rotation_quaternion = (1.0, 0.0, 0.0, 0.0)
        pb.scale = (1.0, 1.0, 1.0)


def retarget_fbx(target_arm, clip_name, fbx_path):
    before_objs = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=fbx_path)
    src_objs = [o for o in bpy.data.objects if o not in before_objs]
    src_arm = next((o for o in src_objs if o.type == "ARMATURE"), None)
    if not src_arm or not src_arm.animation_data or not src_arm.animation_data.action:
        for o in src_objs:
            bpy.data.objects.remove(o, do_unlink=True)
        print("SKIP (no action):", clip_name)
        return None

    src_act = src_arm.animation_data.action
    f_start = int(round(src_act.frame_range[0]))
    f_end = int(round(src_act.frame_range[1]))

    # Cache rest matrices in world space
    bpy.context.view_layer.update()
    src_rest = {}
    tgt_rest = {}
    pairs = []
    for s_name, t_name in BONE_MAP.items():
        if s_name in src_arm.data.bones and t_name in target_arm.data.bones:
            pairs.append((s_name, t_name))
            src_rest[s_name] = (src_arm.matrix_world @ src_arm.data.bones[s_name].matrix_local).to_3x3().normalized()
            tgt_rest[t_name] = (target_arm.matrix_world @ target_arm.data.bones[t_name].matrix_local).to_3x3().normalized()

    new_act = bpy.data.actions.new(clip_name)
    new_act.use_fake_user = True
    target_arm.animation_data.action = new_act
    ensure_slot(target_arm, new_act)
    reset_pose(target_arm)

    tgt_arm_rot_inv = target_arm.matrix_world.to_3x3().normalized().inverted()

    for frame in range(f_start, f_end + 1):
        bpy.context.scene.frame_set(frame)
        bpy.context.view_layer.update()
        out_frame = frame - f_start
        for s_name, t_name in pairs:
            src_pb = src_arm.pose.bones[s_name]
            tgt_pb = target_arm.pose.bones[t_name]
            src_cur = (src_arm.matrix_world @ src_pb.matrix).to_3x3().normalized()
            delta_world = src_cur @ src_rest[s_name].inverted()
            desired_world = (delta_world @ tgt_rest[t_name]).normalized()

            if tgt_pb.parent:
                parent_world = (target_arm.matrix_world @ tgt_pb.parent.matrix).to_3x3().normalized()
                rest_local = tgt_pb.bone.matrix_local.to_3x3().normalized()
                parent_rest = tgt_pb.parent.bone.matrix_local.to_3x3().normalized()
                ref_world = (target_arm.matrix_world.to_3x3().normalized() @ parent_rest @ parent_rest.inverted() @ rest_local).normalized()
                parent_cur_local_rot = (parent_world.inverted() @ desired_world).normalized()
                base_local_rot = (parent_rest.inverted() @ rest_local).normalized()
                local_q = (base_local_rot.inverted() @ parent_cur_local_rot).to_quaternion().normalized()
            else:
                rest_mat = tgt_pb.bone.matrix_local.to_3x3().normalized()
                local_q = (rest_mat.inverted() @ tgt_arm_rot_inv @ desired_world).to_quaternion().normalized()

            tgt_pb.rotation_mode = "QUATERNION"
            tgt_pb.rotation_quaternion = local_q
            tgt_pb.keyframe_insert(data_path="rotation_quaternion", frame=out_frame)
            bpy.context.view_layer.update()

    # Remove temporary Mixamo objects & action
    bpy.data.actions.remove(src_act, do_unlink=True)
    for o in src_objs:
        bpy.data.objects.remove(o, do_unlink=True)
    print("RETARGETED:", clip_name, "frames:", f_end - f_start + 1)
    return new_act


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=RIG_PATH)
    target_arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    if not target_arm.animation_data:
        target_arm.animation_data_create()

    existing = {}
    for act in list(bpy.data.actions):
        if act.name.startswith("Mixamo_"):
            bpy.data.actions.remove(act)
            continue
        act.use_fake_user = True
        existing[act.name] = act

    for clip_name, fbx_path in MIXAMO_CLIPS:
        if os.path.exists(fbx_path):
            new_act = retarget_fbx(target_arm, clip_name, fbx_path)
            if new_act:
                existing[clip_name] = new_act
        else:
            print("MISSING:", fbx_path)

    target_arm.animation_data.action = None
    reset_pose(target_arm)
    for tr in list(target_arm.animation_data.nla_tracks):
        target_arm.animation_data.nla_tracks.remove(tr)

    for name in sorted(existing):
        act = existing[name]
        tr = target_arm.animation_data.nla_tracks.new()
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
