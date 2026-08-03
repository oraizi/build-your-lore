extends Node

const SCENES: Dictionary = {
	"main_menu":  "res://scenes/main_menu/MainMenu.tscn",
	"onboarding": "res://scenes/onboarding/Onboarding.tscn",
	"hub":        "res://scenes/hub/Hub.tscn",
	"battle":     "res://scenes/battle/Battle.tscn",
	"post_battle":"res://scenes/post_battle/PostBattle.tscn",
}

func _ready() -> void:
	EventBus.scene_requested.connect(_go)
	EventBus.game_over.connect(_on_game_over)

func _go(scene_id: String) -> void:
	if not SCENES.has(scene_id):
		push_error("SceneManager: scène inconnue '%s'" % scene_id)
		return
	get_tree().change_scene_to_file.call_deferred(SCENES[scene_id])

func _on_game_over(winner: String) -> void:
	# Délai visuel avant de passer au post-bataille
	await get_tree().create_timer(1.8).timeout
	_go("post_battle")
