extends SceneTree
# Validador: carrega todos os scripts do projeto e reporta erros de compilação.

func _init() -> void:
	var erros := 0
	var carregados := 0
	var paths := []
	paths.append_array(_listar("res://scripts"))
	paths.append_array(_listar("res://autoload"))
	for p in paths:
		var s = load(p)
		if s == null:
			push_error("FALHOU AO CARREGAR: " + p)
			erros += 1
		else:
			carregados += 1
	print("[VALIDATE] scripts=%d erros=%d" % [carregados, erros])
	quit(1 if erros > 0 else 0)

func _listar(dir_path: String) -> Array:
	var out := []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return out
	dir.list_dir_begin()
	var f := dir.get_next()
	while f != "":
		var completo := dir_path + "/" + f
		if dir.current_is_dir():
			out.append_array(_listar(completo))
		elif f.ends_with(".gd"):
			out.append(completo)
		f = dir.get_next()
	return out
