class_name Zone extends Node3D
# Zona segura que encolhe em fases (círculo branco como no FF).

signal aviso(msg: String)

var center := Vector3.ZERO
var radius := 185.0
var target_radius := 185.0
var target_center := Vector3.ZERO
var ativa := false
var idx := -1
var estado := "espera"
var timer := 8.0
var rng: RandomNumberGenerator

var fases := [
        {"espera": 20.0, "dur": 25.0, "r": 135.0, "dps": 1.5},
        {"espera": 18.0, "dur": 22.0, "r": 95.0, "dps": 3.0},
        {"espera": 15.0, "dur": 20.0, "r": 60.0, "dps": 5.0},
        {"espera": 12.0, "dur": 18.0, "r": 32.0, "dps": 8.0},
        {"espera": 10.0, "dur": 15.0, "r": 10.0, "dps": 12.0},
]

var _parede: MeshInstance3D
var _anel: MeshInstance3D

func _ready() -> void:
        # Parede translúcida
        _parede = MeshInstance3D.new()
        var cm := CylinderMesh.new()
        cm.top_radius = 1.0
        cm.bottom_radius = 1.0
        cm.height = 150.0
        cm.cap_top = false
        cm.cap_bottom = false
        cm.radial_segments = 48
        _parede.mesh = cm
        var m := StandardMaterial3D.new()
        m.albedo_color = Color(0.85, 0.92, 1.0, 0.10)
        m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        m.cull_mode = BaseMaterial3D.CULL_DISABLED
        m.no_depth_test = false
        _parede.material_override = m
        _parede.position = Vector3(0, 75, 0)
        _parede.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        add_child(_parede)
        # Anel mostrando a próxima zona
        _anel = MeshInstance3D.new()
        var cm2 := CylinderMesh.new()
        cm2.top_radius = 1.0
        cm2.bottom_radius = 1.0
        cm2.height = 0.8
        cm2.cap_top = false
        cm2.cap_bottom = false
        cm2.radial_segments = 48
        _anel.mesh = cm2
        var m2 := StandardMaterial3D.new()
        m2.albedo_color = Color(1, 1, 1, 0.35)
        m2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        m2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        m2.cull_mode = BaseMaterial3D.CULL_DISABLED
        _anel.material_override = m2
        _anel.position = Vector3(0, 0.6, 0)
        _anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        add_child(_anel)
        _anel.visible = false
        _parede.visible = false

func iniciar(rng_ref: RandomNumberGenerator) -> void:
        rng = rng_ref
        center = Vector3(rng.randf_range(-45, 45), 0, rng.randf_range(-45, 45))
        target_center = center
        radius = 185.0
        target_radius = 185.0
        timer = 10.0
        estado = "espera"
        ativa = true

func dps_atual() -> float:
        if idx < 0:
                return 1.0
        return float(fases[idx]["dps"])

func fora_da_zona(pos: Vector3) -> bool:
        var d := Vector2(pos.x - center.x, pos.z - center.z).length()
        return d > radius

func update_zona(delta: float) -> void:
        if not ativa:
                return
        timer -= delta
        if estado == "espera":
                if timer <= 0.0:
                        idx += 1
                        if idx >= fases.size():
                                ativa = false
                                return
                        estado = "encolhendo"
                        save_inicio()
                        timer = float(fases[idx]["dur"])
                        target_radius = float(fases[idx]["r"])
                        var max_off := maxf(radius - target_radius, 4.0) * 0.55
                        var ang := rng.randf_range(0, TAU)
                        var off := Vector3(cos(ang) * rng.randf_range(0, max_off), 0, sin(ang) * rng.randf_range(0, max_off))
                        target_center = center + off
                        _anel.visible = true
                        aviso.emit("A ZONA ESTÁ ENCOLHENDO!")
                        Game.play_ui("zona", -4.0)
        else:
                var dur := float(fases[idx]["dur"])
                var k := clampf(1.0 - timer / maxf(dur, 0.01), 0.0, 1.0)
                radius = lerpf(_r_inicial(), target_radius, k)
                center = _c_inicial().lerp(target_center, k)
                if timer <= 0.0:
                        radius = target_radius
                        center = target_center
                        estado = "espera"
                        if idx < fases.size() - 1:
                                timer = float(fases[idx + 1]["espera"])
                                aviso.emit("ZONA SEGURA — mova-se para dentro do círculo")
                        else:
                                timer = 9999.0
                                _anel.visible = false
        # Visual
        _parede.visible = ativa
        _parede.global_position = Vector3(center.x, 75, center.z)
        _parede.scale = Vector3(radius, 1, radius)
        _anel.global_position = Vector3(target_center.x, 0.7, target_center.z)
        _anel.scale = Vector3(target_radius, 1, target_radius)

var _r0 := 0.0
var _c0 := Vector3.ZERO

func _r_inicial() -> float:
        return _r0

func _c_inicial() -> Vector3:
        return _c0

# Guarda valores no início da contração
func save_inicio() -> void:
        _r0 = radius
        _c0 = center

func texto_timer() -> String:
        if not ativa:
                return ""
        if estado == "espera":
                return "PRÓXIMA ZONA EM %ds" % int(maxf(timer, 0.0))
        return "ZONA ENCOLHENDO..."
