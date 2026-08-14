extends Node2D

@onready var _start: Start = $Start
@onready var _main: Main = $Main
@onready var _level_selector: LevelSelector = $LevelSelector
@onready var _stats: Stats = $Stats
@onready var _help: Node2D = $Help
@onready var _pause: Node2D = $Pause
@onready var _scores: Scores = $Scores
@onready var _winner: Node2D = $Winner

@export var random_seed: int = 0
@export var speed_run: String = ""
@export var print_valid_moves: bool = false
@export var max_score: int = 101

const OPTIONS_FILE := "user://options.cfg"
var _vs_mode: int = 0  # 0=HH, 1=HA, 2=AIH, 3=AA

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	seed(random_seed if random_seed != 0 else Time.get_ticks_usec())

	_help.max_score = max_score
	_scores.max_score = max_score

	var platform := OS.get_name()
	if platform == "Android" or platform == "iOS":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		Engine.print_to_stdout = false

	if !_main.save_stats.is_connected(save_config):
		_main.save_stats.connect(save_config)

	var levels: Array[Player.AI_Level] = [
		Player.AI_Level.Human,
		Player.AI_Level.Level_1,
		Player.AI_Level.Level_2,
		]

	if speed_run != "":
		levels = _parse_speed_run(speed_run)
		
	for i in _main._players.size():
		_main._players[i].ai_level = levels[i]

	if speed_run != "":
		for i in AudioServer.bus_count:
			AudioServer.set_bus_mute(i, true)
		Animator._speed = 0
		#RenderingServer.render_loop_enabled = false
		#Engine.print_to_stdout = false
		_main.game_won.disconnect(_on_main_game_won)
		_main.save_stats.disconnect(save_config)
		_main.init_players(42, max_score, true)
		_start.hide()
		_main.show()
	else:
		load_config()


func save_config() -> void:
	var config = ConfigFile.new()
	for i in _main._players.size():
		config.set_value("AI_Level", "P" + str(i), _main._players[i].ai_level)
	config.set_value("Gameplay", "speed", _level_selector._speed_level.level)
	config.set_value("Gameplay", "totals_and_wins", _stats._totals_and_wins)
	config.save(OPTIONS_FILE)


func load_config() -> bool:
	var config = ConfigFile.new()
	var err = config.load(OPTIONS_FILE)

	# If the file didn't load, ignore it.
	if err != OK:
		return false

	for i in _main._players.size():
		var ai_level = config.get_value("AI_Level", "P" + str(i))
		if ai_level != null:
			_main._players[i].ai_level = ai_level

	var speed = clamp(config.get_value("Gameplay", "speed"), SpeedLevel._min_speed, SpeedLevel._max_speed)
	_level_selector.set_levels(_main._players, speed)
	_stats._totals_and_wins = config.get_value("Gameplay", "totals_and_wins", [])
	if _stats._totals_and_wins == []:
		_stats._on_reset_button_pressed()
	return true


func _on_level_selector_levels_changed(levels: Array[Player.AI_Level], speed: int) -> void:
	for i in _main._players.size():
		_main._players[i].ai_level = levels[i]
	Animator._speed = pow(2, speed)
	vs_mode = _derive_vs_mode(levels)
	save_config()
	_start.show()


func _on_main_menu_pressed() -> void:
	_main.get_tree().paused = true
	_main.hide()
	_pause.show()


func prepare_main() -> void:
	"""Check for saved game — load it or start fresh."""
	_main.init_players(random_seed if random_seed != 0 else Time.get_ticks_usec(), max_score, false, _vs_mode)
	_main.show()
	if FileAccess.file_exists(Main.SAVE_PATH):
		_main._load_game()
		_main._start_turn()
	else:
		_main._new_game()

func _on_start_play_pressed() -> void:
	prepare_main()

func _derive_vs_mode(levels: Array[Player.AI_Level]) -> int:
	var p0_human := levels[0] == Player.AI_Level.Human
	var p1_human := levels[1] == Player.AI_Level.Human
	if p0_human and p1_human:
		return 0
	if p0_human and not p1_human:
		return 1
	if not p0_human and p1_human:
		return 2
	return 3


func _on_start_settings_pressed() -> void:
	_level_selector.show()
	pass


func _on_pause_resume_pressed() -> void:
	_main.get_tree().paused = false
	_main.show()


func _on_pause_scores_pressed() -> void:
	_pause.hide()
	_scores.set_values(_main._show_scores())
	_scores.show()


func _on_pause_exit_pressed() -> void:
	# Delete autosave before leaving — no lingering save for next session
	if FileAccess.file_exists(Main.SAVE_PATH):
		DirAccess.remove_absolute(Main.SAVE_PATH)
	_main.interrupted = true
	Animator.kill_tweens()
	_main.get_tree().paused = false
	_start.show()


func _on_start_stats_pressed() -> void:
	_stats.invoker = _start
	_stats.update_labels()
	_stats.show()
	pass


func _on_stats_back_pressed() -> void:
	_stats.invoker.show()
	pass


func _on_pause_stats_pressed() -> void:
	_stats.invoker = _pause
	_stats.update_labels()
	_stats.show()
	pass


func _on_start_help_pressed() -> void:
	_help.invoker = _start
	_help.show()


func _on_help_back_pressed() -> void:
	_help.invoker.show()


func _on_pause_help_pressed() -> void:
	_help.invoker = _pause
	_help.show()


func _on_pause_mode_changed(mode: int) -> void:
	# mode: 0=HH, 1=HA, 2=AIH, 3=AA
	var levels: Array[Player.AI_Level] = [
		Player.AI_Level.Human, Player.AI_Level.Human,
	]
	if mode == 1:
		levels = [Player.AI_Level.Human, Player.AI_Level.Level_2]
	elif mode == 2:
		levels = [Player.AI_Level.Level_2, Player.AI_Level.Human]
	elif mode == 3:
		levels = [Player.AI_Level.Level_2, Player.AI_Level.Level_2]
	for i in levels.size():
		_main._players[i].ai_level = levels[i]
	_main._players[2].ai_level = Player.AI_Level.Disabled
	_main._players[3].ai_level = Player.AI_Level.Disabled
	_pause.hide()
	_main.get_tree().paused = false
	_main.show()


func _on_scores_back_pressed() -> void:
	_scores.hide()
	_main.get_tree().paused = false
	_main.show()


func _on_round_won(level: Player.AI_Level) -> void:
	_stats._totals_and_wins[2 * level] = clampi(_stats._totals_and_wins[2 * level] + 1, 0, 99999)


func _on_round_finished(p: Player) -> void:
	_stats._totals_and_wins[2 * p.ai_level + 1] = clampi(_stats._totals_and_wins[2 * p.ai_level + 1] + 1, 0, 99999)

# ─── Speed run parser ───────────────────────────────────────────────────────

static func _parse_speed_run(speed_run: String) -> Array[Player.AI_Level]:
	var result: Array[Player.AI_Level] = []
	for part in speed_run.split(",", false):
		var trimmed := part.strip_edges()
		assert(trimmed != "", "Empty level in speed_run: '" + speed_run + "'")
		var level := int(trimmed)
		assert(level >= 1 and level <= 4, "Invalid speed_run level '" + trimmed + "' — must be 1-4")
		result.append(level)
	assert(result.size() >= 2 and result.size() <= 3, "speed_run must specify 2-3 players, got " + str(result.size()))
	# Pad remaining slots to 4 with Disabled
	while result.size() < 4:
		result.append(Player.AI_Level.Disabled)
	return result


func _on_main_game_won(player_idx: int, scores: Array[int], players: Array[Player]) -> void:
	# Update totals_and_wins: [games_played, wins] per level (H1234)
	for p in players:
		if p.ai_level == Player.AI_Level.Disabled:
			continue
		_stats._totals_and_wins[2 * p.ai_level] += 1
		if p.idx == player_idx:
			_stats._totals_and_wins[2 * p.ai_level + 1] += 1
	_stats.update_labels()
	save_config()
	_winner.set_values(player_idx, scores, players)
	_winner.show()


func _on_winner_exited() -> void:
	_winner.hide()
	_start.show()
