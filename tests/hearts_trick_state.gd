extends SceneTree

const HeartsGameScript = preload("res://scripts/hearts_game.gd")
const HeartsScreenScript = preload("res://scripts/hearts_screen.gd")

var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var game = HeartsGameScript.new()
	var cards: Array[Dictionary] = [
		{"suit": "C", "rank": 2},
		{"suit": "C", "rank": 3},
		{"suit": "C", "rank": 4},
		{"suit": "C", "rank": 5}
	]
	game.passing_phase = false
	game.current_player = 0
	game.tricks_played = 0
	game.trick.clear()
	game.hands = [[cards[0]], [cards[1]], [cards[2]], [cards[3]]]
	var screen = HeartsScreenScript.new()
	screen.game = game

	for player in 3:
		var result: Dictionary = screen.call("_play_card", cards[player])
		_check(result["played"] and not result["trick_complete"], "Incomplete plays are accepted without creating a completed snapshot.")
		_check(screen.last_completed_trick.is_empty(), "The trick snapshot stays empty before the fourth card.")
	var final_result: Dictionary = screen.call("_play_card", cards[3])
	_check(final_result["trick_complete"], "The fourth play completes the trick.")
	_check(game.trick.is_empty(), "The engine clears the active trick after scoring it.")
	_check(screen.last_completed_trick.size() == 4, "The UI preserves all four plays after the engine clears its trick.")
	_check(screen.last_completed_trick[3]["card"] == cards[3], "The snapshot includes the final play.")
	screen.free()

	if failures.is_empty():
		print("Hearts trick-state tests passed.")
		quit(0)
	else:
		push_error("%d Hearts trick-state test(s) failed." % failures.size())
		quit(1)

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)
