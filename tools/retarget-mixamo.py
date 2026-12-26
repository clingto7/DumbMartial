"""Incremental Mixamo/BVH retargeter with X-axis Left<->Right mirroring for fighter_rig.glb.

Run from repo root:
    /Applications/Blender.app/Contents/MacOS/Blender --background --python tools/retarget-mixamo.py

Raw mocap FBX/BVH files live outside Git in:
    /Users/m1zu/Downloads/dumbmartial-mocap/

Reads manifest JSON at tools/mocap_manifest.json if present (list of entries:
    {"name": "Mixamo_LeftHook", "file": "Hook Punch.fbx", "mirror": false, "step": 2}
). Preserves ALL existing clips already baked into fighter_rig.glb!
"""

import json
import os
import struct
import bpy
from mathutils import Matrix, Vector

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
RIG_PATH = os.path.join(REPO_ROOT, "assets", "characters", "fighter_rig.glb")
OUT_PATH = RIG_PATH
MANIFEST_PATH = os.path.join(REPO_ROOT, "tools", "mocap_manifest.json")
MOCAP_DIR = os.path.expanduser("~/Downloads/dumbmartial-mocap")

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

# Target-rig L<->R bone mirror map (also mirrors any clip already inside fighter_rig.glb!)
MIRROR_TARGET_BONE = {
    "clavicle_l": "clavicle_r",
    "clavicle_r": "clavicle_l",
    "upperarm_l": "upperarm_r",
    "upperarm_r": "upperarm_l",
    "lowerarm_l": "lowerarm_r",
    "lowerarm_r": "lowerarm_l",
    "hand_l": "hand_r",
    "hand_r": "hand_l",
    "thigh_l": "thigh_r",
    "thigh_r": "thigh_l",
    "calf_l": "calf_r",
    "calf_r": "calf_l",
    "foot_l": "foot_r",
    "foot_r": "foot_l",
}

MIRROR_X = Matrix.Diagonal((-1.0, 1.0, 1.0))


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


def _mirror_delta_3x3(mat3):
    # Reflection across YZ plane (negate X axis): M * R * M preserves determinant +1!
    return (MIRROR_X @ mat3 @ MIRROR_X).normalized()


def _find_bone_name(arm_bones, canonical):
    if canonical in arm_bones:
        return canonical
    short = canonical.replace("mixamorig:", "")
    for name in arm_bones.keys():
        if name == short or name.endswith(":" + short) or name.lower() == short.lower():
            return name
    return None


def retarget_file(target_arm, clip_name, src_path, mirror=False, frame_step=2):
    before_objs = set(bpy.data.objects)
    ext = os.path.splitext(src_path)[1].lower()
    if ext == ".bvh":
        bpy.ops.import_anim.bvh(filepath=src_path)
    elif ext in (".glb", ".gltf"):
        bpy.ops.import_scene.gltf(filepath=src_path)
    else:
        bpy.ops.import_scene.fbx(filepath=src_path)

    src_objs = [o for o in bpy.data.objects if o not in before_objs]
    src_arm = next((o for o in src_objs if o.type == "ARMATURE"), None)
    if not src_arm or not src_arm.animation_data or not src_arm.animation_data.action:
        for o in src_objs:
            bpy.data.objects.remove(o, do_unlink=True)
        print("SKIP (no action):", clip_name, src_path)
        return None

    src_act = src_arm.animation_data.action
    f_start = int(round(src_act.frame_range[0]))
    f_end = int(round(src_act.frame_range[1]))

    bpy.context.view_layer.update()
    src_rest = {}
    tgt_rest = {}
    pairs = []
    for s_canon, t_name in BONE_MAP.items():
        s_real = _find_bone_name(src_arm.data.bones, s_canon)
        t_final = MIRROR_TARGET_BONE.get(t_name, t_name) if mirror else t_name
        if s_real and t_final in target_arm.data.bones:
            pairs.append((s_real, t_final))
            src_rest[s_real] = (src_arm.matrix_world @ src_arm.data.bones[s_real].matrix_local).to_3x3().normalized()
            tgt_rest[t_final] = (target_arm.matrix_world @ target_arm.data.bones[t_final].matrix_local).to_3x3().normalized()

    if clip_name in bpy.data.actions:
        bpy.data.actions.remove(bpy.data.actions[clip_name], do_unlink=True)

    new_act = bpy.data.actions.new(clip_name)
    new_act.use_fake_user = True
    target_arm.animation_data.action = new_act
    ensure_slot(target_arm, new_act)
    reset_pose(target_arm)

    tgt_arm_rot_inv = target_arm.matrix_world.to_3x3().normalized().inverted()
    step = max(1, int(frame_step))
    frames = list(range(f_start, f_end + 1, step))
    if frames[-1] != f_end:
        frames.append(f_end)

    src_hip_name = _find_bone_name(src_arm.data.bones, "mixamorig:Hips")
    src_hip_rest_z = (src_arm.matrix_world @ src_arm.data.bones[src_hip_name].matrix_local).translation.z if src_hip_name else 0.95
    tgt_pelvis_pb = target_arm.pose.bones.get("pelvis")
    tgt_pelvis_rest_z = (target_arm.matrix_world @ tgt_pelvis_pb.bone.matrix_local).translation.z if tgt_pelvis_pb else 0.95
    pelvis_basis_inv = (target_arm.matrix_world @ tgt_pelvis_pb.bone.matrix_local).to_3x3().inverted() if tgt_pelvis_pb else Matrix.Identity(3)
    hip_scale = tgt_pelvis_rest_z / max(abs(src_hip_rest_z), 0.1)

    for frame in frames:
        bpy.context.scene.frame_set(frame)
        bpy.context.view_layer.update()
        out_frame = frame - f_start
        # Retarget vertical pelvis height drop/jump (keeps horizontal root deterministic while giving ducks/jumps/knockdowns real gravity!)
        if src_hip_name and tgt_pelvis_pb:
            src_hip_cur_z = (src_arm.matrix_world @ src_arm.pose.bones[src_hip_name].matrix).translation.z
            dz_world = max(-0.92, min(0.68, (src_hip_cur_z - src_hip_rest_z) * hip_scale))
            tgt_pelvis_pb.location = pelvis_basis_inv @ Vector((0.0, 0.0, dz_world))
            tgt_pelvis_pb.keyframe_insert(data_path="location", frame=out_frame)
            bpy.context.view_layer.update()
        for s_real, t_final in pairs:
            src_pb = src_arm.pose.bones[s_real]
            tgt_pb = target_arm.pose.bones[t_final]
            src_cur = (src_arm.matrix_world @ src_pb.matrix).to_3x3().normalized()
            delta_world = src_cur @ src_rest[s_real].inverted()
            if mirror:
                delta_world = _mirror_delta_3x3(delta_world)
            desired_world = (delta_world @ tgt_rest[t_final]).normalized()

            if tgt_pb.parent:
                parent_world = (target_arm.matrix_world @ tgt_pb.parent.matrix).to_3x3().normalized()
                rest_local = tgt_pb.bone.matrix_local.to_3x3().normalized()
                parent_rest = tgt_pb.parent.bone.matrix_local.to_3x3().normalized()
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

    bpy.data.actions.remove(src_act, do_unlink=True)
    for o in src_objs:
        bpy.data.objects.remove(o, do_unlink=True)
    print("RETARGETED:", clip_name, "mirror=", mirror, "keys:", len(frames))
    return new_act


def mirror_existing_action(target_arm, src_act_name, dst_act_name, frame_step=2):
    if src_act_name not in bpy.data.actions:
        print("SKIP MIRROR (missing):", src_act_name)
        return None
    src_act = bpy.data.actions[src_act_name]
    f_start = int(round(src_act.frame_range[0]))
    f_end = int(round(src_act.frame_range[1]))
    target_arm.animation_data.action = src_act
    ensure_slot(target_arm, src_act)

    bone_names = [b for b in BONE_MAP.values() if b in target_arm.data.bones]
    rest_world = {
        b: (target_arm.matrix_world @ target_arm.data.bones[b].matrix_local).to_3x3().normalized()
        for b in bone_names
    }
    step = max(1, int(frame_step))
    frames = list(range(f_start, f_end + 1, step))
    if frames[-1] != f_end:
        frames.append(f_end)

    # Sample mirrored desired world rotations + pelvis vertical location while src_act is active
    sampled = {}
    sampled_pelvis_loc = {}
    for frame in frames:
        bpy.context.scene.frame_set(frame)
        bpy.context.view_layer.update()
        fmap = {}
        if "pelvis" in target_arm.pose.bones:
            sampled_pelvis_loc[frame] = target_arm.pose.bones["pelvis"].location.copy()
        for b in bone_names:
            pb = target_arm.pose.bones[b]
            cur_w = (target_arm.matrix_world @ pb.matrix).to_3x3().normalized()
            delta_w = _mirror_delta_3x3(cur_w @ rest_world[b].inverted())
            dst_b = MIRROR_TARGET_BONE.get(b, b)
            fmap[dst_b] = (delta_w @ rest_world[dst_b]).normalized()
        sampled[frame] = fmap

    if dst_act_name in bpy.data.actions:
        bpy.data.actions.remove(bpy.data.actions[dst_act_name], do_unlink=True)
    new_act = bpy.data.actions.new(dst_act_name)
    new_act.use_fake_user = True
    target_arm.animation_data.action = new_act
    ensure_slot(target_arm, new_act)
    reset_pose(target_arm)
    tgt_arm_rot_inv = target_arm.matrix_world.to_3x3().normalized().inverted()

    # Order bones top-down so parents update before children
    ordered = [b for b in bone_names]
    for frame in frames:
        out_frame = frame - f_start
        if frame in sampled_pelvis_loc and "pelvis" in target_arm.pose.bones:
            ppb = target_arm.pose.bones["pelvis"]
            ppb.location = sampled_pelvis_loc[frame]
            ppb.keyframe_insert(data_path="location", frame=out_frame)
            bpy.context.view_layer.update()
        fmap = sampled[frame]
        for b in ordered:
            if b not in fmap:
                continue
            pb = target_arm.pose.bones[b]
            desired_w = fmap[b]
            if pb.parent:
                parent_w = (target_arm.matrix_world @ pb.parent.matrix).to_3x3().normalized()
                rest_l = pb.bone.matrix_local.to_3x3().normalized()
                parent_r = pb.parent.bone.matrix_local.to_3x3().normalized()
                p_cur_l = (parent_w.inverted() @ desired_w).normalized()
                b_local = (parent_r.inverted() @ rest_l).normalized()
                local_q = (b_local.inverted() @ p_cur_l).to_quaternion().normalized()
            else:
                rest_m = pb.bone.matrix_local.to_3x3().normalized()
                local_q = (rest_m.inverted() @ tgt_arm_rot_inv @ desired_w).to_quaternion().normalized()
            pb.rotation_mode = "QUATERNION"
            pb.rotation_quaternion = local_q
            pb.keyframe_insert(data_path="rotation_quaternion", frame=out_frame)
            bpy.context.view_layer.update()

    print("MIRRORED:", src_act_name, "->", dst_act_name, "keys:", len(frames))
    return new_act


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=RIG_PATH)
    orig_fps = bpy.context.scene.render.fps
    target_arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    if not target_arm.animation_data:
        target_arm.animation_data_create()

    # INCREMENTAL: preserve ALL existing actions baked into fighter_rig.glb!
    existing = {}
    for act in list(bpy.data.actions):
        act.use_fake_user = True
        existing[act.name] = act

    manifest = []
    if os.path.exists(MANIFEST_PATH):
        with open(MANIFEST_PATH, "r", encoding="utf-8") as f:
            manifest = json.load(f)

    for entry in manifest:
        clip_name = entry["name"]
        if entry.get("mirror_from"):
            act = mirror_existing_action(target_arm, entry["mirror_from"], clip_name, entry.get("step", 2))
            if act:
                existing[clip_name] = act
            continue
        raw_file = entry["file"]
        src_path = raw_file if os.path.isabs(raw_file) else os.path.join(MOCAP_DIR, raw_file)
        if not os.path.exists(src_path):
            alt_path = os.path.expanduser(os.path.join("~/Downloads", raw_file))
            if os.path.exists(alt_path):
                src_path = alt_path
        if os.path.exists(src_path):
            act = retarget_file(target_arm, clip_name, src_path, bool(entry.get("mirror", False)), entry.get("step", 2))
            if act:
                existing[clip_name] = act
        else:
            print("MISSING (preserved existing if any):", clip_name, src_path)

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

    bpy.context.scene.render.fps = orig_fps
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
