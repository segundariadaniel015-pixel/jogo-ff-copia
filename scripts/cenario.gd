extends Node3D
# Cenário — espalha prédios e árvores COM COLISÃO + textura do chão
# Na v1 os modelos do mapa não tinham colisão: player e bots atravessavam
# prédios, e os tiros passavam por dentro deles.

# posições fixas dos prédios
var predios := [
    Vector3(-38.0, 0.0, -30.0), Vector3(32.0, 0.0, -42.0),
    Vector3(-26.0, 0.0, 22.0), Vector3(36.0, 0.0, 26.0),
    Vector3(0.0, 0.0, -48.0), Vector3(46.0, 0.0, 0.0),
    Vector3(-48.0, 0.0, 8.0), Vector3(16.0, 0.0, 44.0),
    Vector3(-14.0, 0.0, -14.0), Vector3(22.0, 0.0, -12.0),
]

# posições fixas das árvores
var arvores := [
    Vector3(-52.0, 0.0, -18.0), Vector3(-44.0, 0.0, 30.0),
    Vector3(-30.0, 0.0, -36.0), Vector3(-20.0, 0.0, 8.0),
    Vector3(-8.0, 0.0, 30.0), Vector3(-34.0, 0.0, -6.0),
    Vector3(6.0, 0.0, -30.0), Vector3(10.0, 0.0, 18.0),
    Vector3(26.0, 0.0, -22.0), Vector3(30.0, 0.0, 40.0),
    Vector3(40.0, 0.0, -30.0), Vector3(44.0, 0.0, 14.0),
    Vector3(52.0, 0.0, 34.0), Vector3(-56.0, 0.0, 0.0),
]

func _ready() -> void:
    _textura_chao()
    var glbs := Modelos.listar("mapa_glb", ".glb")
    var nomes_predio: Array = []
    var idx_arvore := glbs.find("arvore_a.glb")
    for n in glbs:
        if n.begins_with("predio"):
            nomes_predio.append(n)
    for i in range(predios.size()):
        var nome: String = nomes_predio[i % maxi(nomes_predio.size(), 1)] if not nomes_predio.is_empty() else ""
        if nome == "":
            break
        var mi := MeshInstance3D.new()
        add_child(mi)
        var inst := Modelos.aplicar(mi, "mapa_glb", glbs.find(nome), 8.0)
        mi.position = predios[i]
        if inst != null:
            Modelos.adicionar_colisao(inst)
    if idx_arvore >= 0:
        for i in range(arvores.size()):
            var mi2 := MeshInstance3D.new()
            add_child(mi2)
            var inst2 := Modelos.aplicar(mi2, "mapa_glb", idx_arvore, 3.5)
            mi2.position = arvores[i]
            if inst2 != null:
                Modelos.adicionar_colisao(inst2)

func _textura_chao() -> void:
    var chao := get_node_or_null("../Chao")
    if chao == null:
        return
    var tex := load("res://assets/texturas/grama.png") as Texture2D
    if tex == null:
        return
    var mat := StandardMaterial3D.new()
    mat.albedo_texture = tex
    mat.uv1_scale = Vector3(24.0, 24.0, 1.0)
    mat.roughness = 1.0
    (chao as MeshInstance3D).material_override = mat
