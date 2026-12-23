extends GdUnitTestSuite

const Beat = preload("res://beat.gd")


func test_fighters_mount_real_skeleton_and_combat_clips() -> void:
	var runner := scene_runner("res://main.tscn")
	var game := runner.scene()
	await get_tree().process_frame
	for i in 2:
		var fighter: Node3D = game.fighters[i]
		assert_object(fighter.skeleton).is_not_null()
		assert_object(fighter.anim_player).is_not_null()
		assert_int(fighter.skeleton.get_bone_count()).is_greater_equal(60)
		for clip in ["Idle", "Punch_Jab", "Low_Sweep", "Idle_Shield", "Idle_Shield_Break", "Hit_Head", "Hit_Chest", "Hit_Knockback", "Jog_Fwd", "Sidestep_Left", "Sidestep_Right", "Mixamo_Roundhouse", "Mixamo_Elbow", "Mixamo_PunchCombo", "Mixamo_StomachHit", "Mixamo_ShovedSpin"]:
			assert_bool(fighter.anim_player.has_animation(clip)).is_true()


func test_beat_scrubbing_drives_real_bone_poses() -> void:
	var runner := scene_runner("res://main.tscn")
	var game := runner.scene()
	await get_tree().process_frame
	var fighter: Node3D = game.fighters[1]
	var sk: Skeleton3D = fighter.skeleton
	var hand_l := sk.find_bone("hand_l")
	var foot_r := sk.find_bone("foot_r")
	assert_int(hand_l).is_greater_equal(0)
	assert_int(foot_r).is_greater_equal(0)

	# Telegraph windup vs Jab peak extension
	fighter.pose(Beat.JAB, "Stable", 0.72, "")
	var jab_windup_pos: Vector3 = sk.get_bone_global_pose(hand_l).origin
	fighter.pose(Beat.JAB, "Stable", 18.0, "")
	var jab_peak_pos: Vector3 = sk.get_bone_global_pose(hand_l).origin
	assert_float(jab_peak_pos.distance_to(jab_windup_pos)).is_greater(0.25)

	# Telegraph windup vs Low Sweep peak extension
	fighter.pose(Beat.SWEEP, "Stable", 0.72, "")
	var sweep_windup_foot: Vector3 = sk.get_bone_global_pose(foot_r).origin
	fighter.pose(Beat.SWEEP, "Stable", 26.0, "")
	var sweep_peak_foot: Vector3 = sk.get_bone_global_pose(foot_r).origin
	assert_float(sweep_peak_foot.distance_to(sweep_windup_foot)).is_greater(0.35)
