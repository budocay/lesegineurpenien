extends SceneTree
## Outil : écrit une vraie sauvegarde au début de chaque chapitre (2 à 7), dans l'emplacement qui
## porte le numéro du chapitre (chapitre 2 -> emplacement 2, ... chapitre 7 -> emplacement 7).
## Les parties viennent de data/chapter_starts.json, comme « Choisir un chapitre » à l'écran titre.
##   Godot --headless --path . -s tools/sauvegardes_chapitres.gd
##   Godot --headless --path . -s tools/sauvegardes_chapitres.gd -- remplacer
## Un emplacement déjà occupé n'est jamais touché, sauf avec « remplacer » ; l'emplacement 1 et les
## sauvegardes automatiques ne sont jamais touchés. À relancer après une évolution du jeu : une
## sauvegarde est figée, alors que la description du chapitre suit le jeu.
var _done := false


func _process(_delta: float) -> bool:
	if _done:
		return true
	_done = true
	# chargé ici et non par preload : lancé par -s, le script se compile avant les autoloads
	var ChapterStart: GDScript = load("res://src/core/chapter_start.gd")
	var replace := OS.get_cmdline_user_args().has("remplacer")
	var gs: Node = root.get_node("GameState")
	var saves: Node = root.get_node("SaveManager")
	var written := 0
	for e: Dictionary in ChapterStart.entries():
		var id := str(e.get("id", ""))
		if bool(e.get("new_game", false)):
			continue
		var slot := "m%d" % int(id.get_slice("_", 1))
		if not (slot in saves.manual_ids()) or slot == "m1":
			print("IGNORE  %s : pas d'emplacement à son numéro" % id)
			continue
		if not replace and not saves.read_slot(slot).is_empty():
			print("OCCUPE  %s : %s garde sa partie (relancer avec « remplacer » pour l'écraser)" % [id, saves.slot_label(slot)])
			continue
		if not ChapterStart.apply(gs, id):
			print("ECHEC   %s : début de chapitre inconnu" % id)
			continue
		var data: Dictionary = gs.to_dict()
		data["saved_at"] = Time.get_datetime_string_from_system(false, true)
		# horodatage croissant : dans la liste, les chapitres restent rangés dans l'ordre
		data["saved_unix"] = Time.get_unix_time_from_system() + written
		if not saves._write_file(saves.slot_path(slot), data) or saves.read_slot(slot).is_empty():
			print("ECHEC   %s : écriture ou relecture impossible" % id)
			continue
		var d: Dictionary = saves.describe(saves.read_slot(slot))
		print("ECRIT   %s : %s, %s, niveau %d" % [saves.slot_label(slot), str(e.get("title", id)), str(d["map_name"]), int(d["level"])])
		written += 1
	print("SAUVEGARDES : %d écrite(s) dans %s" % [written, ProjectSettings.globalize_path(str(saves.save_path).get_base_dir())])
	return true
