extends SceneTree
## The hand skeletons on the museum rig: every bone, its parent, and the length of the segment between them.
## For anything that needs the hand as geometry (the hand canvas slices it with sheets of glass).
##   godot --headless --path . --xr-mode off --script res://tools/probes/hand_bones_dump.gd

func _initialize() -> void:
	var rig: Node = (load("res://commons/player/museum_rig.tscn") as PackedScene).instantiate()
	root.add_child(rig)
	for i in 20:
		await process_frame
	for sk in rig.find_children("*", "Skeleton3D", true, false):
		var s := sk as Skeleton3D
		print("SKELETON ", s.get_path(), " bones ", s.get_bone_count())
		for i in s.get_bone_count():
			var p := s.get_bone_parent(i)
			var length := 0.0
			if p >= 0:length = (s.get_bone_global_pose(i).origin - s.get_bone_global_pose(p).origin).length()
			print("  %2d %-24s parent %-24s %.3f m" % [i, s.get_bone_name(i), s.get_bone_name(p) if p >= 0 else "-", length])
	quit()
