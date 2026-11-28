extends Node3D
## Orquestra a partida. Monta o mundo por codigo: ambiente, mapa, zona,
## aviao, player, bots e HUD.

const QTD_BOTS := 6

var player: CharacterBody3D

func _ready() -> void:
        _criar_ambiente()
        criar_zona()
        criar_aviao()
        player = criar_player()
        var cenario := criar_cenario()
        criar_bots(cenario)
        criar_hud()

func _criar_ambiente() -> void:
        var env := Environment.new()
        env.background_mode = Environment.BG_SKY
        var sky := Sky.new()
        var mat := ProceduralSkyMaterial.new()
        mat.sky_top_color = Color(0.25, 0.5, 0.85)
        mat.sky_horizon_color = Color(0.72, 0.8, 0.9)
        mat.ground_bottom_color = Color(0.24, 0.33, 0.22)
        mat.ground_horizon_color = Color(0.55, 0.62, 0.52)
        sky.sky_material = mat
        env.sky = sky
        env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
        env.ambient_light_energy = 1.1
        var we := WorldEnvironment.new()
        we.environment = env
        add_child(we)
        var sol := DirectionalLight3D.new()
        sol.rotation = Vector3(-0.9, 0.5, 0.0)
        sol.light_energy = 1.2
        sol.shadow_enabled = false
        add_child(sol)

func _com_script(no: Node, caminho: String) -> Node:
        no.set_script(load(caminho))
        return no

func criar_cenario() -> Node3D:
        var c := Node3D.new()
        c.name = "Cenario"
        _com_script(c, "res://scripts/cenario.gd")
        add_child(c)
        return c

func criar_zona() -> void:
        var z := Node3D.new()
        z.name = "Zona"
        _com_script(z, "res://scripts/zona.gd")
        var cil := MeshInstance3D.new()
        cil.name = "Cilindro"
        var mesh := CylinderMesh.new()
        mesh.top_radius = 0.5
        mesh.bottom_radius = 0.5
        mesh.height = 1.0
        mesh.radial_segments = 48
        cil.mesh = mesh
        var mat := StandardMaterial3D.new()
        mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        mat.albedo_color = Color(0.3, 0.65, 1.0, 0.16)
        mat.cull_mode = BaseMaterial3D.CULL_DISABLED
        mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        cil.material_override = mat
        z.add_child(cil)
        add_child(z)

func criar_aviao() -> void:
        var a := Node3D.new()
        a.name = "Aviao"
        _com_script(a, "res://scripts/aviao.gd")
        var corpo := Node3D.new()
        corpo.name = "Corpo"
        ## fuselagem
        var fus := MeshInstance3D.new()
        fus.name = "Fuselagem"
        var cm := CapsuleMesh.new()
        cm.radius = 1.6
        cm.height = 9.0
        fus.mesh = cm
        fus.rotation.x = PI / 2.0
        var mat := StandardMaterial3D.new()
        mat.albedo_color = Color(0.9, 0.92, 0.95)
        fus.material_override = mat
        corpo.add_child(fus)
        ## asas
        var asas := MeshInstance3D.new()
        asas.name = "Asas"
        var bm := BoxMesh.new()
        bm.size = Vector3(16.0, 0.3, 3.0)
        asas.mesh = bm
        asas.position = Vector3(0, 0.4, 0)
        asas.material_override = mat
        corpo.add_child(asas)
        ## cauda
        var cauda := MeshInstance3D.new()
        cauda.name = "Cauda"
        var bm2 := BoxMesh.new()
        bm2.size = Vector3(5.0, 0.25, 1.6)
        cauda.mesh = bm2
        cauda.position = Vector3(0, 0.6, 4.0)
        cauda.material_override = mat
        corpo.add_child(cauda)
        var leme := MeshInstance3D.new()
        var bm3 := BoxMesh.new()
        bm3.size = Vector3(0.25, 2.2, 1.6)
        leme.mesh = bm3
        leme.position = Vector3(0, 1.4, 4.2)
        leme.material_override = mat
        corpo.add_child(leme)
        ## helice
        var hel := MeshInstance3D.new()
        hel.name = "Helice"
        var bm4 := BoxMesh.new()
        bm4.size = Vector3(5.0, 0.18, 0.3)
        hel.mesh = bm4
        hel.position = Vector3(0, 0, -4.6)
        var mat2 := StandardMaterial3D.new()
        mat2.albedo_color = Color(0.25, 0.27, 0.3)
        hel.material_override = mat2
        corpo.add_child(hel)
        a.add_child(corpo)
        add_child(a)

func criar_player() -> CharacterBody3D:
        var p := CharacterBody3D.new()
        p.name = "Player"
        _com_script(p, "res://scripts/player.gd")
        var cs := CollisionShape3D.new()
        var cap := CapsuleShape3D.new()
        cap.radius = 0.4
        cap.height = 1.7
        cs.shape = cap
        cs.position = Vector3(0, 0.85, 0)
        p.add_child(cs)
        var cam := Camera3D.new()
        cam.name = "Camera3D"
        cam.fov = 75.0
        p.add_child(cam)
        var malha := Node3D.new()
        malha.name = "Malha"
        var aponto := Node3D.new()
        aponto.name = "ArmaPonto"
        malha.add_child(aponto)
        p.add_child(malha)
        var pq := Node3D.new()
        pq.name = "Paraquedas"
        var canopy := MeshInstance3D.new()
        var shm := SphereMesh.new()
        shm.radius = 1.8
        shm.height = 1.6
        canopy.mesh = shm
        canopy.position = Vector3(0, 3.0, 0)
        var mat3 := StandardMaterial3D.new()
        mat3.albedo_color = Color(0.9, 0.3, 0.3)
        canopy.material_override = mat3
        pq.add_child(canopy)
        pq.visible = false
        p.add_child(pq)
        p.position = Vector3(-190.0, 61.0, 0.0)
        add_child(p)
        return p

func criar_bots(cenario: Node3D) -> void:
        for i in range(QTD_BOTS):
                var b := CharacterBody3D.new()
                b.name = "Bot%d" % i
                _com_script(b, "res://scripts/bot.gd")
                var cs := CollisionShape3D.new()
                var cap := CapsuleShape3D.new()
                cap.radius = 0.4
                cap.height = 1.7
                cs.shape = cap
                cs.position = Vector3(0, 0.85, 0)
                b.add_child(cs)
                var malha := Node3D.new()
                malha.name = "Malha"
                b.add_child(malha)
                var pos := Vector3(randf_range(-120, 120), 1.5, randf_range(-120, 120))
                if cenario != null and cenario.has_method("ponto_de_interesse"):
                        pos = cenario.ponto_de_interesse() + Vector3(0, 1.5, 0)
                b.position = pos
                add_child(b)

func criar_hud() -> void:
        var h := CanvasLayer.new()
        h.name = "HUD"
        _com_script(h, "res://scripts/hud.gd")
        add_child(h)

func _physics_process(_delta: float) -> void:
        if Controle.estado == 3:
                return
        ## saltar do aviao
        if Controle.fase == 0 and Controle.saltar:
                Controle.saltar = false
                Controle.fase = 1
                var frente := Vector3(-sin(Controle.cam_yaw), 0.0, -cos(Controle.cam_yaw))
                player.global_position += frente * 4.0
        ## vitoria
        if Controle.estado == 0:
                var bots := get_tree().get_nodes_in_group("bots")
                var vivos := 0
                for b in bots:
                        if not b.get("morto"):
                                vivos += 1
                if vivos == 0 and bots.size() > 0:
                        Controle.estado = 1
