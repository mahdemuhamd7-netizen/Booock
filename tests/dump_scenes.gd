extends SceneTree
## Writes down every value the scenes and resources hold, and that every other file opens, one to a line, for comparing the exported game with the project:
## godot --headless -s tests/dump_scenes.gd > a ; the exported game --headless -s tests/dump_scenes.gd > b ; diff a b

func _initialize() -> void:
	await process_frame
	_walk("res://")
	quit()

func _walk(dir: String) -> void:
	for f in ResourceLoader.list_directory(dir):
		var path := dir + f
		if f.ends_with("/"):
			if not f in ["tests/", "tools/", "docs/", "art_src/", "android/", "build/"] and not f.begins_with("."):
				_walk(path)
		elif f.ends_with(".tscn"):
			var st: SceneState = load(path).get_state()
			for i in st.get_node_count():
				for p in st.get_node_property_count(i):
					print("VALUE %s %s.%s = %s" % [path, st.get_node_path(i), st.get_node_property_name(i, p), _said(st.get_node_property_value(i, p))])
		elif f.ends_with(".tres"):
			var r := load(path)
			for p in r.get_property_list():
				if p.usage & PROPERTY_USAGE_STORAGE and not p.name in ["resource_path", "script"]:
					print("VALUE %s %s = %s" % [path, p.name, _said(r.get(p.name))])
		elif not f.ends_with(".csv"):      # its two translations are listed by themselves
			var r := load(path)
			print("VALUE %s is %s" % [path, r.get_class() if r else "BROKEN"])

func _said(v: Variant) -> String:
	if v is Object:
		return v.resource_path if v is Resource else v.get_class()
	if v is Array:
		return str(v.map(_said))
	return var_to_str(v).replace("\n", " ")
