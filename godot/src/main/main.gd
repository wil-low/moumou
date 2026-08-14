class_name Main
extends Node2D

signal menu_pressed
signal scores_pressed
signal save_stats

# ─── FSM enum (Task #30) ───────────────────────────────────────────────────
enum GameMode {
	MODE_PLAYER_MOVE,
	MODE_ANIMATE,
	MODE_SELECT_SUIT,
	MODE_ROUND_OVER,
}

# ─── Flags enum (Task #32) ─────────────────────────────────────────────────
enum Flag {
	FLAG_DRAW = 1,
	FLAG_PASS = 2,
	FLAG_RESTRICT_VALUE = 4,
	FLAG_MOUMOU = 8,
	FLAG_EMPTY_HAND = 16,
	FLAG_OPPONENT_SKIPS = 32,
	FLAG_DEMAND_SUIT = 64,
}

# ─── GameData struct (Task #31) ─────────────────────────────────────────────
class GameData:
	var players: Array[Player]
	var deck: Deck
	var table: Array[Card]
	var played: Array[Card]
	var cur_player: int
	var cur_turn: int
	var demanded_suit: Card.Suit
	var moumou_counter: int
	var game_mode: GameMode
	var ai_level: Array[Player.AI_Level]
	var hand_scores: Array[int]
	var flags: int

	func _init() -> void:
		players = []
		table = []
		played = []
		cur_player = 0
		cur_turn = 0
		demanded_suit = -1
		moumou_counter = 0
		game_mode = GameMode.MODE_PLAYER_MOVE
		ai_level = [Player.AI_Level.Level_1, Player.AI_Level.Level_1]
		hand_scores = [0, 0]
		flags = 0

# ─── ValidMoves struct (Task #33) ───────────────────────────────────────────
class ValidMoves:
	var items: Array[Card]
	var count: int
	var flags: int

	func _init() -> void:
		items = []
		count = 0
		flags = 0

# ─── Game state ─────────────────────────────────────────────────────────────
var _game: GameData
var _valid_moves: ValidMoves
var _speed: float = 1.0
var _max_score: int = 100
var _round_scores: Array[int] = [0, 0]
var _players: Array[Player] = []
var _table_cards: Array[Card] = []

# UI refs
@onready var _deck: Deck = $Deck
@onready var _table: Node2D = $Table
@onready var _central_display: Deck = $Table/CentralDisplay
@onready var _animation_layer: Node2D = $AnimationLayer

@onready var _player0: Player = $Player0
@onready var _player1: Player = $Player1
@onready var _play_button: Button = $Table/PlayButton

@onready var _message_box: ColorRect = $MessageBox
@onready var _message_label: Label = $MessageBox/MessageLabel
@onready var _message_button: Button = $MessageBox/MessageButton

@onready var _score_label: Label = $ScoreLabel

# Round-over refs
@onready var _round_over_panel: ColorRect = $RoundOverPanel
@onready var _round_over_title: Label = $RoundOverPanel/RoundOverContent/RoundOverTitle
@onready var _round_over_subtitle: Label = $RoundOverPanel/RoundOverContent/RoundOverSubtitle
@onready var _round_over_p1_hand: Deck = $RoundOverPanel/RoundOverContent/RoundOverP1Hand
@onready var _round_over_p1_score: Label = $RoundOverPanel/RoundOverContent/RoundOverP1Score
@onready var _round_over_p2_hand: Deck = $RoundOverPanel/RoundOverContent/RoundOverP2Hand
@onready var _round_over_p2_score: Label = $RoundOverPanel/RoundOverContent/RoundOverP2Score
@onready var _round_over_continue: Button = $RoundOverPanel/RoundOverContent/RoundOverButton


func _ready() -> void:
	_table.hide()
	_message_box.hide()
	_players = [_player0, _player1]
	_table_cards = []
	for p in _players:
		if p:
			p.move_chosen.connect(_on_move_chosen)
			p.card_clicked.connect(_on_card_clicked)
	_player0.hand.fan_offset = 11


func init_players(max_score: int, start_game: bool, ai_levels: Array[Player.AI_Level] = [Player.AI_Level.Level_1, Player.AI_Level.Level_1], vs_mode: int = 0) -> void:
	_max_score = max_score
	_message_box.hide()
	_game = GameData.new()
	_game.ai_level = ai_levels
	_game.players = [_player0, _player1]

	# Clear all players
	for p in _players:
		if p:
			p.clear_hand()
			p.visible = false
			p._active = false

	# Set active players based on vs_mode
	if vs_mode == 0:
		# Human vs Human: P0 human, P1 human
		_player0.ai_level = Player.AI_Level.Human
		_player1.ai_level = Player.AI_Level.Human
		_player0.visible = true
		_player1.visible = true
		_player0._active = true
		_player1._active = true
	elif vs_mode == 1:
		# Human vs AI: P0 human, P1 AI
		_player0.ai_level = Player.AI_Level.Human
		_player1.ai_level = ai_levels[1]
		_player0.visible = true
		_player1.visible = true
		_player0._active = true
		_player1._active = true
	elif vs_mode == 2:
		# AI vs Human: P0 AI, P1 Human
		_player0.ai_level = ai_levels[0]
		_player1.ai_level = Player.AI_Level.Human
		_player0.visible = true
		_player1.visible = true
		_player0._active = true
		_player1._active = true
	elif vs_mode == 3:
		# AI vs AI
		_player0.ai_level = ai_levels[0]
		_player1.ai_level = ai_levels[1]
		_player0.visible = true
		_player1.visible = true
		_player0._active = true
		_player1._active = true

	if start_game:
		_new_game()


# ─── New Game / Round ───────────────────────────────────────────────────────

func _new_game() -> void:
	_round_scores = [0, 0]
	initial_deal()


func initial_deal() -> void:
	"""Task #45: Initial deal for Moumou."""
	# Clear both players' hands
	for p in _game.players:
		if p:
			p.clear_hand()

	# Clear table and played piles
	_table_cards.clear()
	_game.played.clear()
	_central_display.clear()

	# Prepare standard deck (36 cards)
	_deck.prepare_standard()

	# Shuffle deck
	_deck.shuffle()

	# Deal 5 cards to each player (alternating, animated)
	for i in range(5):
		await _deal_card_to_player(0, 0.15)
		await _deal_card_to_player(1, 0.15)

	# Place top card on table (face-up, no effects)
	var top_card := _deck.draw_card()
	if top_card:
		await _deal_to_table(top_card)

	# Set cur_player to 0
	_game.cur_player = 0
	_game.cur_turn = 0
	_game.moumou_counter = 0
	_game.demanded_suit = -1
	_game.flags = 0

	# Set game mode
	_game.game_mode = GameMode.MODE_PLAYER_MOVE

	_table.show()
	_start_turn()
	_update_play_button()


func _deal_card_to_player(player_idx: int, duration: float = 0.3) -> void:
	var card := _deck.draw_card()
	if not card:
		return
	var p := _game.players[player_idx]
	if not p:
		return
	_animation_layer.add_child(card)
	card.faceup = true
	card.global_position = _deck.global_position
	var dst: Vector2 = p.hand.get_append_position()
	await Animator.move_card(card, dst, duration)
	p.add_card(card)
	card.position = p.hand.to_local(dst)


func _deal_to_table(card: Card) -> void:
	_animation_layer.add_child(card)
	card.faceup = true
	card.global_position = _deck.global_position
	var tgt := _central_display.get_append_position()
	await Animator.move_card(card, tgt, 0.3)
	card.reparent(_central_display)
	card.position = _central_display.to_local(tgt)
	_table_cards.append(card)


# ─── Game Loop (Task #47) ───────────────────────────────────────────────────

func _process(_delta: float) -> void:
	process_game()

func process_game() -> void:
	match _game.game_mode:
		GameMode.MODE_PLAYER_MOVE:
			if _game.cur_player == 0:
				# Human player: wait for card_clicked signal
				pass
			else:
				# AI player: only trigger if not already animating
				if _ai_waiting == false:
					_ai_waiting = true
					await _ai_turn()
					_ai_waiting = false
		GameMode.MODE_ANIMATE:
			# Wait for animation to complete (handled by awaits)
			pass
		GameMode.MODE_SELECT_SUIT:
			# Wait for suit selection
			pass
		GameMode.MODE_ROUND_OVER:
			# Wait for tap to continue
			pass

var _ai_waiting: bool = false

func _ai_turn() -> void:
	"""Task #47: AI turn without await in per-frame loop."""
	var p := _game.players[_game.cur_player]
	if not p or p.is_human():
		return

	var moves := find_valid_moves(_game.cur_player)
	if moves.count == 0:
		if _game.flags & Flag.FLAG_DRAW:
			var card := _deck.draw_card()
			if card:
				_animation_layer.add_child(card)
				card.faceup = true
				card.global_position = _deck.global_position
				var dst: Vector2 = p.hand.get_append_position()
				await Animator.move_card(card, dst, 0.2)
				p.add_card(card)
				card.position = p.hand.to_local(dst)
		_next_turn()
		return

	var chosen_card: Card
	if p.ai_level == Player.AI_Level.Level_1:
		chosen_card = moves.items[0]
	elif p.ai_level == Player.AI_Level.Level_2:
		var idx := randi() % moves.count
		chosen_card = moves.items[idx]
	else:
		chosen_card = moves.items[0]

	var card_idx := -1
	for i in range(p.hand.get_child_count()):
		if p.hand.get_child(i) == chosen_card:
			card_idx = i
			break

	if card_idx < 0:
		return

	if chosen_card.rank == Card.Rank.Jack:
		_ai_demand_suit()
		await Animator.delay(0.1)

	await play_card(card_idx, _game.cur_player)


func _start_turn() -> void:
	_game.cur_turn += 1
	_game.game_mode = GameMode.MODE_PLAYER_MOVE
	# Player input handled by card_clicked signal


func _next_turn() -> void:
	"""Task #48: Next turn logic."""
	# Check if opponent should skip (current player plays again)
	if _game.flags & Flag.FLAG_OPPONENT_SKIPS:
		_game.flags &= ~Flag.FLAG_OPPONENT_SKIPS
		_game.flags = 0
		_start_turn()
		return

	# Normal turn rotation
	_game.cur_player = (_game.cur_player + 1) % 2
	_game.flags = 0

	# Check if current player has empty hand
	var p := _game.players[_game.cur_player]
	if p and p.is_empty():
		_game.game_mode = GameMode.MODE_ROUND_OVER
		return

	_start_turn()


# ─── Valid Moves System (Task #34-37) ───────────────────────────────────────

func find_valid_moves(player_idx: int) -> ValidMoves:
	"""Task #34: Find all valid moves for a player."""
	var result := ValidMoves.new()
	var p := _game.players[player_idx]
	if not p or p.is_empty():
		return result

	# If FLAG_MOUMOU active: only FLAG_PASS allowed
	if _game.flags & Flag.FLAG_MOUMOU:
		result.flags |= Flag.FLAG_PASS
		return result

	var hand_cards: Array[Node] = p.hand.get_children()
	var last_card := _get_last_table_card()

	for i in range(hand_cards.size()):
		var card: Card = hand_cards[i] as Card
		if _is_card_playable(card, last_card):
			result.items.append(card)
			result.count += 1

	# If last card is 6: set FLAG_DRAW, clear FLAG_PASS
	if last_card and last_card.rank == Card.Rank.Six:
		result.flags |= Flag.FLAG_DRAW
		result.flags &= ~Flag.FLAG_PASS

	# If no valid moves and no FLAG_DRAW: set FLAG_PASS
	if result.count == 0 and not (result.flags & Flag.FLAG_DRAW):
		result.flags |= Flag.FLAG_PASS

	return result


func _is_card_playable(card: Card, last_card: Card) -> bool:
	"""Check if a card can be played."""
	# Jack always playable
	if card.rank == Card.Rank.Jack:
		return true

	# 6 always playable (as cover)
	if card.rank == Card.Rank.Six:
		return true

	# If restricted by Jack demand, only same suit or Jack
	if _game.flags & Flag.FLAG_RESTRICT_VALUE:
		if card.suit == _game.demanded_suit or card.rank == Card.Rank.Jack:
			return true
		return false

	# Card matching last card's rank or suit
	if last_card:
		if card.rank == last_card.rank or card.suit == last_card.suit:
			return true

	return false


func apply_card_effects(card: Card) -> int:
	"""Task #35: Apply card effects, return new flags."""
	var new_flags := 0

	match card.rank:
		Card.Rank.Seven:
			# Opponent draws 1 card per 7
			new_flags |= Flag.FLAG_DRAW
		Card.Rank.Eight:
			# Opponent draws 2 cards + skip
			new_flags |= Flag.FLAG_DRAW
		Card.Rank.Ace:
			# Opponent skips turn
			new_flags |= Flag.FLAG_OPPONENT_SKIPS
		Card.Rank.King:
			if card.suit == Card.Suit.CLUBS:
				# King of Clubs: opponent draws 5 + skip
				new_flags |= Flag.FLAG_DRAW
				new_flags |= Flag.FLAG_OPPONENT_SKIPS
		Card.Rank.Jack:
			# Demand suit
			new_flags |= Flag.FLAG_DEMAND_SUIT

	# Check Moumou
	if check_moumou():
		new_flags |= Flag.FLAG_MOUMOU

	return new_flags


func check_moumou() -> bool:
	"""Task #36: Check if last 4 table cards are same rank."""
	if _table_cards.size() < 4:
		return false
	var last := _table_cards[_table_cards.size() - 1]
	for i in range(4):
		if _table_cards[_table_cards.size() - 1 - i].rank != last.rank:
			return false
	return true


func get_valid_cards(player_idx: int) -> Array[int]:
	"""Task #37: Return indices of playable cards in player's hand."""
	var result: Array[int]
	var p := _game.players[player_idx]
	if not p or p.is_empty():
		return result
	var moves := find_valid_moves(player_idx)
	for i in range(p.hand.get_child_count()):
		if p.hand.get_child(i) in moves.items:
			result.append(i)
	return result


# ─── Card Effects & Flow (Task #38-42) ──────────────────────────────────────

func apply_draw_effects(opponent_idx: int, count: int) -> void:
	"""Task #38: Apply draw effects to opponent."""
	# Check deck recycling if needed
	check_recycle_deck()

	var opponent := _game.players[opponent_idx]
	for i in range(count):
		var card := _deck.draw_card()
		if card:
			_animation_layer.add_child(card)
			card.faceup = true
			card.global_position = _deck.global_position
			var dst: Vector2 = opponent.hand.get_append_position()
			await Animator.move_card(card, dst, 0.2)
			opponent.add_card(card)
			card.position = opponent.hand.to_local(dst)


func apply_skip_effect(opponent_idx: int) -> void:
	"""Task #39: Apply skip effect."""
	_game.flags |= Flag.FLAG_OPPONENT_SKIPS


func demand_suit() -> void:
	"""Task #40: Demand suit (Jack played)."""
	_game.game_mode = GameMode.MODE_SELECT_SUIT


func select_suit(suit: Card.Suit) -> void:
	"""Task #41: Player selected a suit."""
	_game.demanded_suit = suit
	_game.flags |= Flag.FLAG_RESTRICT_VALUE
	_game.game_mode = GameMode.MODE_PLAYER_MOVE


func apply_pending_effects_and_move_to_played() -> void:
	"""Task #42: Apply pending effects, move cards to played pile."""
	# Apply draw effects for 7/8/Kc
	if _game.flags & Flag.FLAG_DRAW:
		var opponent := (_game.cur_player + 1) % 2
		var count := 0
		for c in _table_cards:
			if c.rank == Card.Rank.Seven:
				count += 1
			elif c.rank == Card.Rank.Eight:
				count += 2
			elif c.rank == Card.Rank.King and c.suit == Card.Suit.CLUBS:
				count += 5
		apply_draw_effects(opponent, count)

	# Apply skip effect
	if _game.flags & Flag.FLAG_OPPONENT_SKIPS:
		var opponent := (_game.cur_player + 1) % 2
		apply_skip_effect(opponent)

	# Move table cards to played pile
	while _table_cards.size() > 0:
		var card: Card = _table_cards.pop_front()
		_game.played.append(card)

	# Keep last 4 visible on central display
	_central_display.clear()
	var visible_count: int = mini(4, _game.played.size())
	for i in range(_game.played.size() - visible_count, _game.played.size()):
		var card: Card = _game.played[i]
		_central_display.add_card(card)

	# Check for Moumou
	if _game.flags & Flag.FLAG_MOUMOU:
		_game.game_mode = GameMode.MODE_ROUND_OVER
		return

	# Transition to next state
	_game.game_mode = GameMode.MODE_PLAYER_MOVE
	_update_play_button()


# ─── Deck Recycling (Task #43-44) ───────────────────────────────────────────

func check_recycle_deck() -> void:
	"""Task #43: Recycle deck when empty."""
	if _deck.get_child_count() > 0:
		return

	# Need to draw and can't? Check if player needs to draw
	var current_player := _game.players[_game.cur_player]
	if not current_player or current_player.hand.get_card_count() > 0:
		return

	# Take all table cards except last 4
	var cards_to_recycle: Array[Card]
	if _table_cards.size() > 4:
		for i in range(_table_cards.size() - 4):
			cards_to_recycle.append(_table_cards[i])

	# Shuffle them into new deck
	_deck.clear()
	for c in cards_to_recycle:
		c.faceup = false
		_deck.add_card(c)
	_deck.shuffle()

	# Clear recycled from table
	_table_cards.resize(maxi(0, _table_cards.size() - 4))
	_central_display.clear()
	var visible_count: int = mini(4, _table_cards.size())
	for i in range(_table_cards.size() - visible_count, _table_cards.size()):
		if i >= 0:
			_central_display.add_card(_table_cards[i])


# ─── Play Card (Task #49) ───────────────────────────────────────────────────

func play_card(card_idx: int, player_idx: int) -> void:
	"""Task #49: Play a card."""
	var p := _game.players[player_idx]
	if not p or card_idx < 0 or card_idx >= p.hand.get_card_count():
		return

	var card: Card = p.hand.get_child(card_idx) as Card
	# Remove from hand
	p.hand.remove_child(card)
	card.reparent(_animation_layer)

	# Animate to central display
	card.faceup = true
	card.global_position = p.hand.global_position
	var tgt := _central_display.get_append_position()
	await Animator.move_card(card, tgt, 0.3)
	card.reparent(_central_display)
	card.position = _central_display.to_local(tgt)

	# Add to table
	_table_cards.append(card)

	# Apply card effects
	var effects := apply_card_effects(card)
	_game.flags |= effects

	# Check for Jack demand
	if effects & Flag.FLAG_DEMAND_SUIT:
		# AI demands suit or wait for human
		if p.is_human():
			demand_suit()
		else:
			_ai_demand_suit()

	# Check for Moumou
	if effects & Flag.FLAG_MOUMOU:
		_game.game_mode = GameMode.MODE_ROUND_OVER
		return

	# Set game mode to animate
	_game.game_mode = GameMode.MODE_ANIMATE

	# After animation, apply pending effects
	await Animator.delay(0.1)
	apply_pending_effects_and_move_to_played()

	# Check for empty hand (round end)
	if p.is_empty():
		_game.game_mode = GameMode.MODE_ROUND_OVER
		return

	# Next turn
	_next_turn()
	_update_play_button()


# ─── AI (Task #50-51) ───────────────────────────────────────────────────────

func _ai_select_move() -> void:
	"""Task #50: AI selects a move."""
	var p := _game.players[_game.cur_player]
	if not p:
		return

	if p.is_human():
		return

	var moves := find_valid_moves(_game.cur_player)
	if moves.count == 0:
		# No valid moves: draw if FLAG_DRAW, else pass
		if _game.flags & Flag.FLAG_DRAW:
			# Draw one card
			var card := _deck.draw_card()
			if card:
				var opponent := (_game.cur_player + 1) % 2
				_animation_layer.add_child(card)
				card.faceup = true
				card.global_position = _deck.global_position
				var dst: Vector2 = p.hand.get_append_position()
				await Animator.move_card(card, dst, 0.2)
				p.add_card(card)
				card.position = p.hand.to_local(dst)
		# Pass: silent
		_next_turn()
		return

	# Pick a valid move
	var chosen_card: Card
	if p.ai_level == Player.AI_Level.Level_1:
		# Pick first valid move
		chosen_card = moves.items[0]
	elif p.ai_level == Player.AI_Level.Level_2:
		# Pick random valid move
		var idx := randi() % moves.count
		chosen_card = moves.items[idx]
	else:
		chosen_card = moves.items[0]

	# Find card index in hand
	var card_idx := -1
	for i in range(p.hand.get_child_count()):
		if p.hand.get_child(i) == chosen_card:
			card_idx = i
			break

	if card_idx >= 0:
		# If Jack, demand suit first
		if chosen_card.rank == Card.Rank.Jack:
			_ai_demand_suit()
			await Animator.delay(0.1)

		# Play the card
		_game.game_mode = GameMode.MODE_ANIMATE
		await play_card(card_idx, _game.cur_player)


func _ai_demand_suit() -> void:
	"""Task #51: AI demands a suit."""
	if _game.cur_player == 0:
		# AI for player 0
		var p := _game.players[0]
		if p.ai_level == Player.AI_Level.Level_1:
			_game.demanded_suit = randi() % 4
		else:
			# Level 2: suit with most cards in hand
			var suit_counts := [0, 0, 0, 0]
			for c in p.hand.get_children():
				suit_counts[c.suit] += 1
			var best_suit := 0
			var best_count := 0
			for s in range(4):
				if suit_counts[s] > best_count:
					best_count = suit_counts[s]
					best_suit = s
			_game.demanded_suit = best_suit
	else:
		# AI for player 1
		var p := _game.players[1]
		if p.ai_level == Player.AI_Level.Level_1:
			_game.demanded_suit = randi() % 4
		else:
			var suit_counts := [0, 0, 0, 0]
			for c in p.hand.get_children():
				suit_counts[c.suit] += 1
			var best_suit := 0
			var best_count := 0
			for s in range(4):
				if suit_counts[s] > best_count:
					best_count = suit_counts[s]
					best_suit = s
			_game.demanded_suit = best_suit

	_game.flags |= Flag.FLAG_RESTRICT_VALUE
	_game.game_mode = GameMode.MODE_PLAYER_MOVE
	_update_play_button()


# ─── Human Input ─────────────────────────────────────────────────────────────

func _on_card_clicked(card: Card) -> void:
	"""Handle human card click."""
	if _game.game_mode != GameMode.MODE_PLAYER_MOVE:
		return
	if _game.cur_player != 0:
		return

	var moves := find_valid_moves(0)
	if not (card in moves.items):
		return

	# Check if no valid moves and FLAG_PASS
	if moves.count == 0 and moves.flags & Flag.FLAG_PASS:
		# Pass
		_next_turn()
		return

	# Find card index in hand
	var card_idx := -1
	for i in range(_player0.hand.get_child_count()):
		if _player0.hand.get_child(i) == card:
			card_idx = i
			break

	if card_idx >= 0:
		await play_card(card_idx, 0)


func _on_move_chosen(move) -> void:
	"""Handle AI move signal (not used in Moumou, kept for compatibility)."""
	pass


# ─── Round Over (Task #66-67) ───────────────────────────────────────────────

func calculate_hand_score(player_idx: int) -> int:
	"""Task #67: Calculate hand score (J=20, A=15, K/Q=10, others=0)."""
	var p := _game.players[player_idx]
	if not p:
		return 0
	var score := 0
	for c in p.hand.get_children():
		match c.rank:
			Card.Rank.Jack: score += 20
			Card.Rank.Ace: score += 15
			Card.Rank.King, Card.Rank.Queen: score += 10
	return score


func _show_round_over(is_moumou: bool) -> void:
	"""Task #66: Show round-over screen with mini-decks and cumulative scores."""
	_game.game_mode = GameMode.MODE_ROUND_OVER

	# Title and subtitle
	_round_over_title.text = "ROUND COMPLETE:"
	if is_moumou:
		_round_over_subtitle.text = "MOUMOU!"
	else:
		_round_over_subtitle.text = "EMPTY HAND"

	# Calculate scores
	_round_scores[0] = calculate_hand_score(0)
	_round_scores[1] = calculate_hand_score(1)

	# Show mini-decks and scores
	_round_over_p1_hand.clear()
	_round_over_p2_hand.clear()
	for c in _game.players[0].hand.get_children():
		var mini := _create_mini_card(c)
		_round_over_p1_hand.add_card(mini)
	for c in _game.players[1].hand.get_children():
		var mini := _create_mini_card(c)
		_round_over_p2_hand.add_card(mini)

	_round_over_p1_score.text = "P1: %d (cum: %d)" % [_round_scores[0], _round_scores[0]]
	_round_over_p2_score.text = "P2: %d (cum: %d)" % [_round_scores[1], _round_scores[1]]

	# Show panel
	_round_over_panel.show()


func _on_message_button_pressed() -> void:
	"""Handle round-over continue."""
	_message_box.hide()

	# Check for Moumou
	var is_moumou := _game.flags & Flag.FLAG_MOUMOU
	_show_round_over(is_moumou != 0)
	await Animator.delay(0.2)
	_on_round_over_continue()

	# After tap, transition to next round
	# (awaited by caller)


func _on_round_over_continue() -> void:
	"""Transition to next round."""
	_round_over_panel.hide()

	# Accumulate scores
	for i in range(2):
		_round_scores[i] += calculate_hand_score(i)

	# Clear hands
	for p in _game.players:
		if p:
			p.clear_hand()

	# Clear table
	_table_cards.clear()
	_central_display.clear()

	# New deal
	initial_deal()


# ─── Helpers ─────────────────────────────────────────────────────────────────

func _get_last_table_card() -> Card:
	if _table_cards.size() > 0:
		return _table_cards[_table_cards.size() - 1]
	return null


func _create_mini_card(src: Card) -> Card:
	"""Create a mini card instance for round-over display."""
	var mini := preload("res://card/card.tscn").instantiate()
	mini.rank = src.rank
	mini.suit = src.suit
	mini.faceup = true
	mini.scale = Vector2(0.6, 0.6)
	return mini


func _on_menu_button_pressed() -> void:
	menu_pressed.emit()


func _on_score_button_pressed() -> void:
	hide()
	get_tree().paused = true
	scores_pressed.emit()


func _update_play_button() -> void:
	"""Task #55: Highlight button when there are pending effects."""
	if _play_button:
		if _table_cards.size() > 0 and _game.game_mode == GameMode.MODE_PLAYER_MOVE:
			_play_button.modulate = Color(1, 1, 1, 1.0)
			_play_button.visible = true
		else:
			_play_button.modulate = Color(1, 1, 1, 0.3)
			_play_button.visible = true

func _on_play_button_pressed() -> void:
	"""Task #54: Apply pending effects, move cards to played pile."""
	if _game.game_mode != GameMode.MODE_PLAYER_MOVE:
		return
	if _table_cards.is_empty():
		return

	apply_pending_effects_and_move_to_played()

	# Check for Moumou → round over
	if _game.flags & Flag.FLAG_MOUMOU:
		_show_round_over(true)
		return

	# Check for empty hand → round over
	var p := _game.players[_game.cur_player]
	if p and p.is_empty():
		_show_round_over(false)
		return

	# Next turn
	_next_turn()

	_update_play_button()


func _on_scores_back_pressed() -> void:
	show()
	get_tree().paused = false


func _on_new_game_pressed() -> void:
	_message_box.hide()
	_new_game()


func _on_start_play_pressed() -> void:
	pass


# ─── Save / Load (removed for Moumou - no persistent state needed) ──────────
