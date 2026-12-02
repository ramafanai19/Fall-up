extends RigidBody2D

signal bounces_changed(left)
signal out_of_bounces
@export var max_bounces := 10
var bounces_left := 0
@export var start_bounces:= 10
var falling = false

@onready var mono : Label = $Monologue
var mono_tween : Tween

var launch_power = 0.0

@onready var c_shake : Camera2D = get_tree().get_first_node_in_group("shake")
#sounds
@onready var landing : AudioStreamPlayer2D = $Landing


@export var friction := 1500.0
@export var max_speed := 300.0
@export var acceleration:= 1000.0
@onready var ui = $CanvasLayer2/Control/VBoxContainer


func _ready() -> void:
	
	mono.top_level = true
	
	if OS.has_feature("Android") or DisplayServer.is_touchscreen_available():
		$MobileControl.show()
	else:
		$MobileControl.hide()
	
	$Sprite2D.texture = load(GameData.BALL_SKINS[GameData.selected_ball])
	
	ui.hide()
	contact_monitor = true
	max_contacts_reported = 4
	physics_material_override = physics_material_override.duplicate()
	body_entered.connect(_on_body_entered)
	reset_bounces()
	if GameData.pending_line != "":
		say(GameData.pending_line)
		GameData.pending_line = ""
	
	
func launch(power: float):
	launch_power = power
	
func _process(_delta: float) -> void:
	mono.global_position = global_position + Vector2(-mono.size.x/2, -mono.size.y-50)
	
	
	
func _on_body_entered(body):
	if not body.is_in_group("platform") or bounces_left <= 0:
		return
	bounces_left -= 1
	landing.play()
	
	if absf(linear_velocity.y) > 180.0:
		c_shake.trigger_shake()
	if linear_velocity.y < 0:
		linear_velocity.y -= GameData.bounces_boost
	bounces_changed.emit(bounces_left)
	if bounces_left == 0:
		physics_material_override.bounce = 0.0
		out_of_bounces.emit()
	
	
func say(text: String):
	if mono_tween and mono_tween.is_valid():
		mono_tween.kill()
	mono.text = text
	mono.visible_ratio = 0.0
	mono.modulate.a = 1.0
	mono_tween = create_tween()
	mono_tween.tween_property(mono, "visible_ratio", 1.0, 0.04 * text.length())
	mono_tween.tween_interval(1.8)
	mono_tween.tween_property(mono, "modulate:a", 0.0, 0.6)
	
	
func reset_bounces():
	bounces_left = start_bounces
	physics_material_override.bounce = 1.0
	bounces_changed.emit(bounces_left)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	var dir = Input.get_axis("ui_left", "ui_right")
	var vx = state.linear_velocity.x
	if dir != 0:
		vx = move_toward(vx, dir * max_speed, acceleration* state.step)
	else:
		vx = move_toward(vx, 0, friction * state.step)
	state.linear_velocity.x = vx
	
	if launch_power > 0.0:
		state.linear_velocity.y = -launch_power
		launch_power = 0.0


func _on_pause_pressed() -> void:
	ui.show()
	get_tree().paused = true


func _on_continue_pressed() -> void:
	ui.hide()
	get_tree().paused = false
	


func _on_fall_body_entered(body: Node2D) -> void:
	if body.is_in_group("ball"):
		falling = true
		GameData.bounces_boost = minf(GameData.bounces_boost + 10.0, 40.0)
		GameData.retries += 2
		GameData.falls +=1
		get_tree().call_deferred("reload_current_scene")


func _on_restart_pressed() -> void:
	GameData.bounces_boost = 0.0
	GameData.retries = 0
	ui.hide()
	get_tree().call_deferred("reload_current_scene")
	get_tree().paused = false
	GameData.pending_line = GameData.RESTART_LINE.pick_random()


func _on_main_menu_pressed() -> void:
	get_tree().change_scene_to_file("res://lvlSelection/LevelSelection.tscn")
	GameData.retries = 0
	GameData.bounces_boost = 0.0
	GameData.falls = false
