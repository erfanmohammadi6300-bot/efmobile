extends Node3D

var car: Node3D
var camera: Camera3D
var speed := 0.0
var steering := 0.0
var throttle := false
var braking := false
var left_pressed := false
var right_pressed := false
var nitro := false
var distance := 0.0
var speed_label: Label
var distance_label: Label

const MAX_SPEED := 62.0
const ACCEL := 24.0
const TURN_RATE := 1.65

func _ready() -> void:
    _make_world()
    _make_road()
    _make_car()
    _make_camera()
    _make_ui()

func _process(delta: float) -> void:
    var target := 0.0
    if left_pressed: target -= 1.0
    if right_pressed: target += 1.0
    steering = move_toward(steering, target, delta * 4.0)

    if throttle:
        speed = move_toward(speed, MAX_SPEED * (1.35 if nitro else 1.0), ACCEL * delta * (1.7 if nitro else 1.0))
    elif braking:
        speed = move_toward(speed, 0.0, 42.0 * delta)
    else:
        speed = move_toward(speed, 0.0, 5.0 * delta)

    car.position.z -= speed * delta * 0.22
    car.position.x += steering * speed * delta * 0.018
    car.position.x = clamp(car.position.x, -7.0, 7.0)
    car.rotation.y = lerp_angle(car.rotation.y, -steering * 0.22, delta * 4.0)
    distance += speed * delta * 0.04

    camera.global_position = camera.global_position.lerp(
        Vector3(car.position.x * 0.55, 5.2, car.position.z + 10.5), delta * 3.0)
    camera.look_at(car.global_position + Vector3(0, 1.0, -5.0), Vector3.UP)

    speed_label.text = "SPEED  %03d km/h" % int(speed * 3.2)
    distance_label.text = "DISTANCE  %.1f km" % distance

func _make_world() -> void:
    var env := WorldEnvironment.new()
    var e := Environment.new()
    e.background_mode = Environment.BG_SKY
    e.sky = Sky.new()
    e.sky.sky_material = ProceduralSkyMaterial.new()
    e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color = Color(0.72, 0.78, 0.9)
    e.ambient_light_energy = 0.65
    e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.environment = e
    add_child(env)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -30, 0)
    sun.light_energy = 1.25
    sun.shadow_enabled = true
    add_child(sun)

func _mat(color: Color, metallic := 0.0, rough := 0.65) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.metallic = metallic
    m.roughness = rough
    return m

func _box(parent: Node3D, size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
    var mesh := BoxMesh.new()
    mesh.size = size
    var inst := MeshInstance3D.new()
    inst.mesh = mesh
    inst.position = pos
    inst.material_override = material
    parent.add_child(inst)
    return inst

func _make_road() -> void:
    var asphalt := _mat(Color(0.075, 0.085, 0.10), 0.05, 0.92)
    var ground := _mat(Color(0.16, 0.28, 0.18), 0.0, 1.0)
    var line := _mat(Color(0.92, 0.9, 0.78), 0.0, 0.7)
    _box(self, Vector3(200, 0.2, 500), Vector3(0, -0.22, -210), ground)
    _box(self, Vector3(18, 0.12, 500), Vector3(0, -0.08, -210), asphalt)
    for z in range(-450, 40, 12):
        _box(self, Vector3(0.16, 0.025, 5.0), Vector3(0, 0.0, z), line)
    for side in [-1, 1]:
        _box(self, Vector3(0.22, 0.12, 500), Vector3(side * 9.2, 0.0, -210), line)
        for i in range(24):
            var b := _box(self, Vector3(randf_range(3, 7), randf_range(5, 17), randf_range(4, 9)),
                Vector3(side * randf_range(15, 34), randf_range(2.5, 8.5), -i * 19.0 - 8), _mat(Color(0.22 + randf()*0.13, 0.25 + randf()*0.12, 0.32 + randf()*0.15), 0.05, 0.85))
            b.rotation.y = randf_range(-0.08, 0.08)

func _make_car() -> void:
    car = Node3D.new()
    car.position = Vector3(0, 0.65, 0)
    add_child(car)
    var blue := _mat(Color(0.015, 0.16, 0.82), 0.82, 0.22)
    var glass := _mat(Color(0.025, 0.055, 0.085), 0.45, 0.12)
    var black := _mat(Color(0.012, 0.015, 0.022), 0.15, 0.5)
    var chrome := _mat(Color(0.55, 0.62, 0.72), 0.9, 0.18)
    _box(car, Vector3(2.05, 0.55, 4.2), Vector3(0, 0.05, 0), blue)
    _box(car, Vector3(1.65, 0.62, 1.85), Vector3(0, 0.58, -0.15), glass)
    _box(car, Vector3(2.12, 0.13, 0.42), Vector3(0, 0.33, -2.05), blue)
    _box(car, Vector3(1.95, 0.12, 0.42), Vector3(0, 0.33, 2.05), blue)
    _box(car, Vector3(2.0, 0.12, 0.18), Vector3(0, 0.52, 2.22), black)
    _box(car, Vector3(1.9, 0.08, 0.12), Vector3(0, 0.95, -1.02), chrome)
    for x in [-1.08, 1.08]:
        for z in [-1.35, 1.35]:
            var wheel := MeshInstance3D.new()
            var cyl := CylinderMesh.new()
            cyl.top_radius = 0.42
            cyl.bottom_radius = 0.42
            cyl.height = 0.28
            wheel.mesh = cyl
            wheel.material_override = black
            wheel.rotation.z = PI / 2
            wheel.position = Vector3(x, -0.15, z)
            car.add_child(wheel)
            var hub := MeshInstance3D.new()
            var hc := CylinderMesh.new()
            hc.top_radius = 0.22
            hc.bottom_radius = 0.22
            hc.height = 0.295
            hub.mesh = hc
            hub.material_override = chrome
            hub.rotation.z = PI / 2
            hub.position = Vector3(x * 1.01, -0.15, z)
            car.add_child(hub)
    for x in [-0.72, 0.72]:
        var lamp := _box(car, Vector3(0.42, 0.12, 0.08), Vector3(x, 0.18, -2.13), _mat(Color(0.8, 0.92, 1.0), 0.1, 0.15))
        lamp.material_override.emission_enabled = true
        lamp.material_override.emission = Color(0.45, 0.65, 1.0)

func _make_camera() -> void:
    camera = Camera3D.new()
    camera.position = Vector3(0, 5.2, 10.5)
    camera.fov = 72
    add_child(camera)
    camera.current = true
    camera.look_at(Vector3(0, 1, -5), Vector3.UP)

func _make_ui() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    var panel := PanelContainer.new()
    panel.position = Vector2(18, 16)
    panel.custom_minimum_size = Vector2(250, 76)
    layer.add_child(panel)
    var vb := VBoxContainer.new()
    panel.add_child(vb)
    speed_label = Label.new()
    speed_label.text = "SPEED  000 km/h"
    speed_label.add_theme_font_size_override("font_size", 22)
    vb.add_child(speed_label)
    distance_label = Label.new()
    distance_label.text = "DISTANCE  0.0 km"
    vb.add_child(distance_label)
    _add_control(layer, "◀", Vector2(24, -110), "left")
    _add_control(layer, "▶", Vector2(112, -110), "right")
    _add_control(layer, "BRAKE", Vector2(-210, -110), "brake")
    _add_control(layer, "GAS", Vector2(-110, -110), "gas")
    _add_control(layer, "NITRO", Vector2(-110, -190), "nitro")

func _add_control(layer: CanvasLayer, caption: String, offset: Vector2, action: String) -> void:
    var b := Button.new()
    b.text = caption
    b.custom_minimum_size = Vector2(82, 68)
    b.anchor_left = 0.0 if offset.x >= 0 else 1.0
    b.anchor_right = 0.0 if offset.x >= 0 else 1.0
    b.anchor_top = 1.0
    b.anchor_bottom = 1.0
    b.position = offset
    b.add_theme_font_size_override("font_size", 17)
    layer.add_child(b)
    b.button_down.connect(func(): _set_action(action, true))
    b.button_up.connect(func(): _set_action(action, false))

func _set_action(action: String, value: bool) -> void:
    match action:
        "left": left_pressed = value
        "right": right_pressed = value
        "gas": throttle = value
        "brake": braking = value
        "nitro": nitro = value
