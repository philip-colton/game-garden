class_name HeartsGame
extends RefCounted

const PLAYER_COUNT := 4
const TARGET_SCORE := 100
const PASS_DIRECTIONS := ["left", "right", "across", "hold"]

var player_names: Array[String] = ["You", "Juniper", "Moss", "Rowan"]
var hands: Array = []
var scores: Array[int] = [0, 0, 0, 0]
var round_scores: Array[int] = [0, 0, 0, 0]
var tricks_won: Array[int] = [0, 0, 0, 0]
var trick: Array[Dictionary] = []
var current_player := 0
var tricks_played := 0
var hearts_broken := false
var round_over := false
var match_over := false
var match_winner := -1
var dealer := -1
var rounds_dealt := 0
var passing_phase := false
var pass_direction := "left"

func _init() -> void:
	deal_round()

func deal_round() -> void:
	dealer = (dealer + 1) % PLAYER_COUNT
	hands.clear()
	for _player in PLAYER_COUNT:
		hands.append([])
	trick.clear()
	round_scores = [0, 0, 0, 0]
	tricks_won = [0, 0, 0, 0]
	tricks_played = 0
	hearts_broken = false
	round_over = false
	match_over = false
	match_winner = -1
	pass_direction = PASS_DIRECTIONS[rounds_dealt % PASS_DIRECTIONS.size()]
	rounds_dealt += 1
	passing_phase = pass_direction != "hold"

	var deck: Array[Dictionary] = []
	for suit in ["C", "D", "S", "H"]:
		for rank in range(2, 15):
			deck.append({"suit": suit, "rank": rank})
	deck.shuffle()
	for i in deck.size():
		hands[i % PLAYER_COUNT].append(deck[i])
	for hand in hands:
		hand.sort_custom(_card_less)
	current_player = _find_card_owner("C", 2) if not passing_phase else -1

func cards_for(player: int) -> Array:
	return hands[player]

func legal_cards(player: int) -> Array:
	if round_over or passing_phase or player != current_player:
		return []
	var hand: Array = hands[player]
	if trick.is_empty():
		if tricks_played == 0:
			for card in hand:
				if card["suit"] == "C" and card["rank"] == 2:
					return [card]
		if not hearts_broken and _has_non_hearts(hand):
			hand = hand.filter(func(card): return card["suit"] != "H")
	else:
		var lead_suit: String = trick[0]["card"]["suit"]
		var following_suit: Array = hand.filter(func(card): return card["suit"] == lead_suit)
		if not following_suit.is_empty():
			hand = following_suit

	if tricks_played == 0 and not trick.is_empty():
		var allowed_first_trick: Array = hand.filter(
			func(card): return card["suit"] != "H" and not (card["suit"] == "S" and card["rank"] == 12)
		)
		if not allowed_first_trick.is_empty():
			hand = allowed_first_trick
	return hand.duplicate()

func complete_passing(selected_cards: Array) -> bool:
	if not passing_phase or selected_cards.size() != 3:
		return false
	var player_hand: Array = hands[0]
	for card in selected_cards:
		if not player_hand.has(card):
			return false
	var unique_cards: Array = []
	for card in selected_cards:
		if unique_cards.has(card):
			return false
		unique_cards.append(card)

	var outgoing: Array = [selected_cards.duplicate(), [], [], []]
	for player in range(1, PLAYER_COUNT):
		outgoing[player] = _choose_bot_pass_cards(hands[player])

	for player in PLAYER_COUNT:
		var recipient := _pass_recipient(player)
		for card in outgoing[player]:
			hands[player].erase(card)
		for card in outgoing[player]:
			hands[recipient].append(card)
	for hand in hands:
		hand.sort_custom(_card_less)

	passing_phase = false
	current_player = _find_card_owner("C", 2)
	return true

func play_card(card: Dictionary) -> Dictionary:
	var result := {"played": false, "trick_complete": false, "round_complete": false}
	var available := legal_cards(current_player)
	if not available.has(card):
		return result

	var player := current_player
	hands[player].erase(card)
	trick.append({"player": player, "card": card})
	if card["suit"] == "H":
		hearts_broken = true
	result["played"] = true
	result["player"] = player
	result["card"] = card

	if trick.size() == PLAYER_COUNT:
		var winning_play: Dictionary = trick[0]
		var points := 0
		for play in trick:
			if play["card"]["suit"] == "H":
				points += 1
			elif play["card"]["suit"] == "S" and play["card"]["rank"] == 12:
				points += 13
			if play["card"]["suit"] == winning_play["card"]["suit"] and play["card"]["rank"] > winning_play["card"]["rank"]:
				winning_play = play

		var winner: int = winning_play["player"]
		round_scores[winner] += points
		tricks_won[winner] += 1
		tricks_played += 1
		result["trick_complete"] = true
		result["trick_winner"] = winner
		result["points"] = points
		trick.clear()
		if tricks_played == 13:
			var moon_player := round_scores.find(26)
			if moon_player >= 0:
				for i in PLAYER_COUNT:
					round_scores[i] = 0 if i == moon_player else 26
			for i in PLAYER_COUNT:
				scores[i] += round_scores[i]
			round_over = true
			match_over = scores.max() >= TARGET_SCORE
			if match_over:
				match_winner = scores.find(scores.min())
			result["round_complete"] = true
			result["moon_player"] = moon_player
		else:
			current_player = winner
	else:
		current_player = (current_player + 1) % PLAYER_COUNT
	return result

func choose_bot_card() -> Dictionary:
	var choices := legal_cards(current_player)
	if choices.is_empty():
		return {}
	var lead_suit := ""
	if not trick.is_empty():
		lead_suit = trick[0]["card"]["suit"]
	var winning_rank := -1
	for play in trick:
		if play["card"]["suit"] == lead_suit:
			winning_rank = maxi(winning_rank, play["card"]["rank"])

	choices.sort_custom(func(a, b):
		var a_cost: int = a["rank"]
		var b_cost: int = b["rank"]
		if not trick.is_empty() and a["suit"] == lead_suit and a["rank"] > winning_rank:
			a_cost += 20
		if not trick.is_empty() and b["suit"] == lead_suit and b["rank"] > winning_rank:
			b_cost += 20
		return a_cost < b_cost
	)
	return choices[0]

func _choose_bot_pass_cards(hand: Array) -> Array:
	var choices: Array = hand.duplicate()
	choices.sort_custom(func(a, b): return _pass_card_cost(a) > _pass_card_cost(b))
	return choices.slice(0, 3)

func _pass_card_cost(card: Dictionary) -> int:
	if card["suit"] == "S" and card["rank"] == 12:
		return 1000
	if card["suit"] == "S":
		return 100 + card["rank"]
	if card["suit"] == "H":
		return 40 + card["rank"]
	return card["rank"]

func _pass_recipient(player: int) -> int:
	match pass_direction:
		"left":
			return (player + 1) % PLAYER_COUNT
		"right":
			return (player + PLAYER_COUNT - 1) % PLAYER_COUNT
		"across":
			return (player + 2) % PLAYER_COUNT
		_:
			return player

func _find_card_owner(suit: String, rank: int) -> int:
	for player in PLAYER_COUNT:
		for card in hands[player]:
			if card["suit"] == suit and card["rank"] == rank:
				return player
	return 0

func _has_non_hearts(hand: Array) -> bool:
	for card in hand:
		if card["suit"] != "H":
			return true
	return false

func _card_less(a: Dictionary, b: Dictionary) -> bool:
	var suit_order := ["C", "D", "S", "H"]
	var a_suit: int = suit_order.find(a["suit"])
	var b_suit: int = suit_order.find(b["suit"])
	return a_suit < b_suit if a_suit != b_suit else a["rank"] < b["rank"]
