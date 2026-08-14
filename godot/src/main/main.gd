class_name Main
extends Node2D

signal menu_pressed
signal scores_pressed
signal round_scored(points: Array[int])
signal game_won(player_idx: int, scores: Array[int], players: Array[Player])
signal tablanette_announced(player_idx: int)
signal save_stats

@export var max_games: int = 1000

var _random_seed: int = 0
var round_counter: int = 0
var interrupted: bool

var _player_count: int
var _players: Array[Player]
var _cur_player: int
var _hand_size: int
var _active_players: Array[Player]
var _max_score: int

# Capture game tracking
var _table_cards: Array[Card]        # cards face-up on table
var _last_capture_player: int = -1   # tracks who last captured (for end-of-round)

# Capture selection UI state
var _capture_options: Array[Move]
var _selected_option_idx: int = 0
var _capture_selected_card: Card
var _option_buttons: Array[Button]
var _round_scores: Array[int]        # final scores for current round

# UI refs
@onready var _deck: Deck = $Deck
@onready var _table: Node2D = $Table

@onready var _central_display: Deck = $Table/CentralDisplay
@onready var _capture_button: Button = $Table/CaptureButton
@onready var _add_button: TextureButton = $Table/AddButton
@onready var _capture_marker: Marker2D = $CaptureMarker

@onready var _animation_layer: Node2D = $AnimationLayer
@onready var _capture_pile: Deck = $CapturePile
@onready var _message_box: ColorRect = $MessageBox
@onready var _message_label: Label = $MessageBox/MessageLabel
@onready var _message_button: Button = $MessageBox/MessageButton


func _ready() -> void:
	_table.hide()
	_players = [$Player0, $Player1, $Player2]
	_player_count = 0
	for p in _players:
		if p:
			_player_count += 1


func init_players(random_seed: int, max_score: int, start_game: bool) -> void:
	_random_seed = random_seed
	_max_score = max_score
	_message_box.hide()
	for p in _players:
		if !p:
			continue
		if p.move_chosen.is_connected(_on_move_chosen):
			p.move_chosen.disconnect(_on_move_chosen)
		if !p.move_chosen.is_connected(_on_move_chosen):
			p.move_chosen.connect(_on_move_chosen)
		if p.card_clicked.is_connected(_on_card_clicked):
			p.card_clicked.disconnect(_on_card_clicked)
		if !p.card_clicked.is_connected(_on_card_clicked):
			p.card_clicked.connect(_on_card_clicked)
		p.clear_hand()
	_players[0].hand.fan_offset = 11

	# Determine player count for variant
	_active_players.clear()
	for p in _players:
		if p and p.is_active():
			_active_players.append(p)
	
	_hand_size = 4 if _active_players.size() >= 3 else 6

	if start_game:
		_new_game()


func _new_game() -> void:
	interrupted = false
	if Animator._speed > 0:
		print("\n\nNew game " + str(round_counter))
	_cur_player = -1
	_last_capture_player = -1
	
	# Reset game scores
	for p in _players:
		if p:
			p.previous_score = 0
	
	_new_round()


func _new_round() -> void:
	if Animator._speed > 0:
		print("\n\nNEW ROUND")

	seed(_random_seed if _random_seed else Time.get_ticks_usec())
	
	round_counter += 1
	if round_counter > max_games:
		push_warning("Max games count reached, stop")
		return
	
	# Clear decks
	_clear_deck(_central_display)

	# Reset table cards
	_table_cards.clear()
	
	# Reset player state
	for p in _players:
		if p:
			p.clear_hand()
			p.round_score = 0
			p.tablanette_points = 0
			p.captured_card_points = 0
			p.captured_card_count = 0
	
	# Reset round tracking
	_round_scores = [0, 0, 0]
	
	if Animator._speed > 0:
		_show_scores()
	
	# Show/hide players based on AI level
	for p in _players:
		if p:
			p.visible = p.ai_level != Player.AI_Level.Disabled
			p._active = p.visible
	
	# Prepare deck
	_deck.prepare_standard()
	#_deck.prepare_custom("9d,7d,4d,6d", "2s,2s,2s,2s", "2c,5c,4c,3c")
	
	# Start dealing
	_table.show()
	_deal_initial()


func _clear_deck(deck: Deck) -> void:
	while deck.get_child_count() > 0:
		var c := deck.pop()
		if c:
			c.queue_free()


# ─── Dealing ────────────────────────────────────────────────────────────────

func _deal_initial() -> void:
	"""Deal 6 cards each (or 4 for 3-player), 4 to table."""

	var table_size: int = 4
	
	# Deal table cards first (face-up), burying any Jacks
	while _table_cards.size() < table_size:
		if _deck.get_child_count() == 0:
			break
		await _deal_to_table()
		await _bury_jack()

	await _deal_more_cards()
	_save_game()  # auto-save after initial deal
	_start_turn()


func _deal_to_table() -> void:
	"""Deal one card from deck to table (face-up)."""
	var c := _deck.pop()
	if !c:
		return
	_animation_layer.add_child(c)
	c.faceup = true
	c.global_position = _deck.global_position
	var tgt := _central_display.get_append_position()
	await Animator.move_card(c, tgt, 0.3)
	c.reparent(_central_display)
	c.position = _central_display.to_local(tgt)
	_table_cards.append(c)


func _deal_card_to_player(p: Player, duration: float = 0.3) -> void:
	var c := _deck.pop()
	if !c:
		return
	_animation_layer.add_child(c)
	c.faceup = p.idx == 0
	c.global_position = _deck.global_position
	var dst: Vector2 = p.hand.get_append_position()
	await Animator.move_card(c, dst, duration)
	p.add_card(c)
	c.position = p.hand.to_local(dst)


func _bury_jack() -> void:
	"""Bury the most recently dealt Jack (if any) into stock."""
	if _table_cards.size() == 0:
		return
	
	var jack := _table_cards[_table_cards.size() - 1]
	if !jack or jack.rank != Card.Rank.Jack:
		return
	await Animator.delay(0.3)
	# Remove from table cards
	_table_cards.remove_at(_table_cards.size() - 1)
	
	# Animate jack back to stock
	await Animator.move_card(jack, _deck.global_position, 0.2)
	
	# Reparent jack to deck: random position in lower half of stock
	var count := _deck.get_child_count()
	var lower_half_start: int = ceil(count / 2.0)
	var pos := randi() % (count - lower_half_start) + lower_half_start
	_deck.insert_card_at(jack, pos)
	#if Animator._speed > 0:
	#	print("  Jack → lower half of stock (pos %d)" % pos)
	
	# Shift remaining table cards to fill gap
	_central_display.shift_to(_table_cards.size())
	await Animator.delay(0.2)


# ─── Turn phase ─────────────────────────────────────────────────────────────

func _start_turn() -> void:
	"""Start next player's turn."""
	if Animator._speed > 0:
		print("\n[TURN] Deck: " + str(_deck.get_child_count()) + " cards | Table: " + str(_table_cards.size()) + " cards")
	
	if _deck.get_child_count() == 0 and _all_players_empty():
		if Animator._speed > 0:
			print("[TURN] All players empty, ending round")
		_end_round()
		return
	
	# Find next active player
	var next_player := _cur_player
	while true:
		next_player = (next_player + 1) % _player_count
		if _players[next_player] and _players[next_player].is_active():
			break

	_cur_player = next_player
	
	var p := _players[_cur_player]

	if Animator._speed > 0:
		print("[TURN] Player " + str(p.idx) + " (" + ("HUMAN" if p.is_human() else "AI") + ")")

	p._state = Player.State.IDLE
	if p.is_human():
		p._state = Player.State.HUMAN_SELECT
		_show_selection_ui()
	else:
		await Animator.delay(3)
		_ai_turn()


func _all_players_empty() -> bool:
	for p in _players:
		if p and p.is_active() and not p.is_empty():
			return false
	return true


func _show_selection_ui() -> void:
	"""Show card selection UI for human player."""


func _ai_turn() -> void:
	"""Execute AI player's turn."""
	var p := _players[_cur_player]
	var table_cards: Array[Card] = _get_active_table_cards()
	
	if Animator._speed > 0:
		print("[AI] Table cards: " + str(table_cards.size()) + " | Hand: " + str(p.hand.get_card_count()))
	
	var options := p.get_capture_options(table_cards)
	if Animator._speed > 0:
		print("[AI] Capture options: " + str(options.size()))
	if options.is_empty():
		# Cannot capture: play any card to table
		var card := p.hand.get_children()[0]
		if Animator._speed > 0:
			print("[AI] No capture options, playing: " + card.get_display_value())
		await _play_card_no_capture(p, card)
		return
	
	# AI selects best move
	var best_move := Player._ai_select_capture(options, table_cards, _players[_cur_player], _players[_cur_player].ai_level)
	if best_move:
		if Animator._speed > 0:
			print("[AI] Selected: " + best_move.description)
		await _execute_capture(p, best_move)
	else:
		# Fallback: no valid move
		var card := p.hand.get_children()[0]
		if Animator._speed > 0:
			print("[AI] No valid move, playing: " + card.get_display_value())
		await _play_card_no_capture(p, card)


func _execute_capture(player: Player, move: Move) -> void:
	"""Execute a capture move."""
	if Animator._speed > 0:
		print("[PLAY] Player " + str(player.idx) + " plays " + move.capturing_card.get_display_value())
		print("[CAPTURE] Capturing: " + str(move.cards_to_capture.size()) + " cards | Tablanette: " + str(move.is_tablanette))
	
	# Move capturing card to CaptureMarker position with delay
	var capturing_card := move.capturing_card
	capturing_card.faceup = true
	var g := capturing_card.global_position
	capturing_card.reparent(_animation_layer)
	capturing_card.global_position = g
	await Animator.move_card(capturing_card, _capture_marker.global_position, 0.3)
	await Animator.delay(1)
	
	# Animate captured cards
	for c in move.cards_to_capture:
		if c:
			await _animate_capture(player, c)
	
	# Continue capturing: move capturing card to captured pile
	await _animate_capture(player, move.capturing_card)
	
	# Track last capture
	if move.is_tablanette:
		_last_capture_player = player.idx
		tablanette_announced.emit(player.idx)
	elif move.cards_to_capture.size() > 0:
		_last_capture_player = player.idx
	
	# Update round points for Tablanette
	if move.is_tablanette and move.score > 0:
		player.round_score += move.score
		player.tablanette_points += move.score
		if Animator._speed > 0:
			print("  Tablanette! +" + str(move.score) + " points")
	
	# Remove captured cards from table tracking
	for captured in move.cards_to_capture:
		if captured in _table_cards:
			_table_cards.erase(captured)
	# Also remove capturing card if it was on table (shouldn't be, but just in case)
	if move.capturing_card in _table_cards:
		_table_cards.erase(move.capturing_card)
	
	# Shift remaining table cards to fill gap
	if not move.is_tablanette and _central_display.get_child_count() > 0:
		_central_display.shift_to(0)
		await Animator.delay(1)
	
	# Check for empty table after Tablanette
	if move.is_tablanette:
		_table_cards.clear()
		_clear_deck(_central_display)
	
	# Remove captured cards from hand
	_remove_cards_from_hand(player, move.cards_to_capture)
	_remove_card_from_hand(player, move.capturing_card)
	
	
	# Shift hand to fill gap
	if player.hand.get_child_count() > 0:
		player.hand.shift_to(0)
	
	_next_turn()


func _play_card_no_capture(player: Player, card: Card) -> void:
	"""Play a card that cannot capture anything — it stays on table."""
	if Animator._speed > 0:
		print("[NO-CAPTURE] Player " + str(player.idx) + ": " + card.get_display_value() + " → table")
	
	# Animate card to table
	card.faceup = true
	var g := card.global_position
	card.reparent(_animation_layer)
	card.global_position = g
	var tgt := _central_display.get_append_position()
	await Animator.move_card(card, tgt, 0.3)
	card.reparent(_central_display)
	card.position = _central_display.to_local(tgt)
	
	# Add to table cards
	_table_cards.append(card)
	_remove_card_from_hand(player, card)
	
	# Shift hand to fill gap
	if player.hand.get_child_count() > 0:
		player.hand.shift_to(0)
	
	_next_turn()


func _play_card_from_hand(player: Player, card: Card) -> void:
	"""Play any card (used when table is empty)."""
	if Animator._speed > 0:
		print("[PLAY] Player " + str(player.idx) + " plays " + card.get_display_value() + " (empty table)")
	
	# Animate card to table
	card.faceup = true
	var g := card.global_position
	card.reparent(_animation_layer)
	card.global_position = g
	var tgt := _central_display.get_append_position()
	await Animator.move_card(card, tgt, 0.3)
	card.reparent(_central_display)
	card.position = _central_display.to_local(tgt)
	
	_table_cards.append(card)
	_remove_card_from_hand(player, card)
	
	# Shift hand to fill gap
	if player.hand.get_child_count() > 0:
		player.hand.shift_to(0)
	_next_turn()


func _remove_cards_from_hand(player: Player, cards: Array[Card]) -> void:
	for c in cards:
		if c:
			_remove_card_from_hand(player, c)


func _remove_card_from_hand(player: Player, card: Card) -> void:
	if not card:
		return
	var hand := player.hand
	for i in range(hand.get_child_count()):
		if hand.get_child(i) == card:
			hand.remove_child(card)
			card.queue_free()
			break


func _get_active_table_cards() -> Array[Card]:
	"""Get table cards from CentralDisplay."""
	var result: Array[Card]
	for c in _central_display.get_children():
		if c is Card:
			result.append(c)
	return result


func _animate_capture(player: Player, card_or_player: Variant) -> void:
	"""Animate a card moving to player's captured pile."""
	var card: Card
	if card_or_player is Card:
		card = card_or_player
	else:
		return
	
	player.register_capture(card)

	var g := card.global_position
	card.reparent(_animation_layer)
	card.global_position = g
	
	var tgt: Vector2 = player.hand.global_position
	await Animator.move_card(card, tgt, 0.2)
	
	# Move card out of AnimationLayer into shared CapturePile
	card.reparent(_capture_pile)
	card.position = _capture_pile.to_local(tgt)


# ─── Human interaction ──────────────────────────────────────────────────────

func _on_card_clicked(card: Card) -> void:
	"""Handle human card click from player hand."""
	if interrupted:
		return
	#_players[_cur_player]._state = Player.State.IDLE
	_on_move_chosen(card)

func _on_move_chosen(card: Variant) -> void:
	"""Handle both AI Move signals and human Card click signals."""
	if interrupted:
		return
	
	# Handle AI Move signal
	if card is Move:
		if Animator._speed > 0:
			print("[MOVE] AI Move: " + card.description)
		var move := card as Move
		if _players[_cur_player]:
			await _execute_capture(_players[_cur_player], move)
		return
	
	# Handle human Card click
	if not (card is Card):
		return
	var clicked_card := card as Card
	
	if Animator._speed > 0:
		print("[CLICK] Player " + str(_cur_player) + " clicked: " + clicked_card.get_display_value() + " (state=" + str(_players[_cur_player]._state) + ")")
	
	var p := _players[_cur_player]
	if !p:
		return
	
	# If in capture selection mode, check if same card clicked again
	if _capture_selected_card == clicked_card and _capture_options.size() > 0:
		# Same card: cycle to next option (or wrap to first)
		_selected_option_idx = (_selected_option_idx + 1) % _capture_options.size()
		_render_capture_options_with_highlight()
		return
	elif _capture_selected_card != null and _capture_selected_card != clicked_card:
		# Different card: clear selection index, show options for new card
		if Animator._speed > 0:
			print("[SELECT] Different card, clearing selection")
		_capture_selected_card = null
		_selected_option_idx = 0
	
	var table_cards := _get_active_table_cards()
	if Animator._speed > 0:
		print("[CLICK] Table cards: " + str(table_cards.size()) + " | Hand: " + str(p.hand.get_card_count()))
	var options := p.play_card(clicked_card, table_cards)
	
	if Animator._speed > 0:
		print("[CLICK] Options: " + str(options.size()))
		for o in options:
			print("  " + o.description)
	
	# Show selection UI for combination
	if Animator._speed > 0:
		print("[CLICK] Showing selection UI for " + str(options.size()) + " options")
	_show_capture_selection(p, card, options)


func _show_capture_selection(player: Player, selected_card: Card, options: Array[Move]) -> void:
	"""Show capture combination selection UI for human player."""
	_capture_options = options
	_selected_option_idx = 0
	_capture_selected_card = selected_card
	_render_capture_options()

func _on_option_pressed(index: int) -> void:
	"""Player clicked an option button."""
	_selected_option_idx = index
	_render_capture_options()

func _on_play_pressed() -> void:
	"""Player clicked the PLAY button to confirm selection."""
	#if _state != State.CAPTURE_SELECT or _selected_option_idx >= _capture_options.size():
	#	return
	#var move := _capture_options[_selected_option_idx]
	#_message_box.hide()
	#await _execute_capture(_players[_cur_player], move)
	pass


# ─── Dealing more cards ─────────────────────────────────────────────────────

func _deal_more_cards() -> void:
	"""Deal 6 more cards to all empty-handed players."""
	for p in _active_players:
		if p and p.is_active() and !p.is_empty():
			return
	if Animator._speed > 0:
		print("[DEAL] Dealing more cards: deck=" + str(_deck.get_child_count()) + " cards")
	var to_deal := _hand_size * _active_players.size()
	if _deck.get_child_count() < to_deal:
		to_deal = int(_deck.get_child_count() / _active_players.size()) * _active_players.size()
	var cur := 1 
	while to_deal > 0:
		var p := _active_players[cur]
		await _deal_card_to_player(p, 0.3)
		to_deal -= 1
		cur = (cur + 1) % _active_players.size()


# ─── Round end ──────────────────────────────────────────────────────────────

func _end_round() -> void:
	"""End current round, compute scores."""
	_save_game()  # auto-save at end of round (deck depleted)
	if Animator._speed > 0:
		print("[END-ROUND] Table cards: " + str(_table_cards.size()) + " | Last capturer: P" + str(_last_capture_player))

	# Distribute remaining table cards to last capturer
	if _last_capture_player >= 0 and not _table_cards.is_empty():
		if Animator._speed > 0:
			print("[END-ROUND] Distributing " + str(_table_cards.size()) + " cards to Player " + str(_last_capture_player))
		for c in _table_cards:
			if c:
				_players[_last_capture_player].register_capture(c)
		_table_cards.clear()
		_clear_deck(_central_display)
	
	# Compute round scores
	_compute_round_scores()
	
	# Show round scores
	_message_label.text = "ROUND " + str(round_counter) + "!"
	
	# Check game win
	var winner := -1
	var max_score := 0
	var final_scores: Array[int] = [0, 0, 0]
	for i in _players.size():
		var p := _players[i]
		var realtime_score := p.previous_score + p.round_score
		final_scores[i] = realtime_score
		if realtime_score >= _max_score and realtime_score > max_score:
			winner = i
			max_score = realtime_score
	
	if winner >= 0:
		# Show final standings
		if FileAccess.file_exists(SAVE_PATH):
			DirAccess.remove_absolute(SAVE_PATH)
		save_stats.emit()
		game_won.emit(winner, final_scores, _players)
		hide()
		return
	
	# Emit signal
	round_scored.emit(_round_scores)

	# Show round summary
	_on_score_button_pressed()
	if !_players[0].is_human():
		await Animator.delay(16)
		get_parent()._on_scores_back_pressed()

	for p in _players:
		if p and p.is_active():
			p.previous_score += p.round_score

	# Clear captured cards for next round
	_clear_deck(_capture_pile)

	_on_round_over_pressed()


func _compute_round_scores() -> void:
	"""Compute per-player round-end scores and emit the result."""
	if Animator._speed > 0:
		print("[SCORE] Computing round scores")
	
	var breakdown := _compute_all_scores()
	_round_scores.clear()
	for i in range(breakdown.size()):
		var p := _players[i]
		if p and p.ai_level != Player.AI_Level.Disabled:
			_round_scores.append(0)
	
	# Apply computed breakdown to player state
	for entry in breakdown:
		var idx: int = entry.player_idx
		var p := _players[idx]
		if !p or !p.is_active():
			continue
		p.round_score = entry.card_pts + entry.tablanette + entry.most_cards
		p.captured_card_points = entry.card_pts
		p.captured_card_count = entry.cards_count


func _compute_all_scores() -> Array[Dictionary]:
	"""Compute the full score breakdown for all active players.

	Returns an array of dictionaries with keys:
	  player_idx, prev_score, card_pts, tablanette, most_cards, cards_count,
	  realtime_score (prev + card_pts + tablanette + most_cards)

	Also sets `_most_cards_tied` to indicate if the most-cards bonus should be withheld.
	"""
	var result: Array[Dictionary]
	
	# Determine max cards and whether there's a tie
	var max_cards := 0
	var most_cards_map: Dictionary
	for p in _players:
		if !p or !p.is_active():
			continue
		var cnt := p.captured_card_count
		most_cards_map[cnt] = most_cards_map.get(cnt, 0) + 1
		max_cards = maxi(cnt, max_cards)

	var most_cards_tied: bool = most_cards_map[max_cards] > 1
	
	for i in _players.size():
		var p := _players[i]
		if !p or !p.is_active():
			continue

		var most_cards: int = 3 if (p.captured_card_count == max_cards and not most_cards_tied) else 0
		var realtime_score: int = p.previous_score + p.captured_card_points + p.tablanette_points + most_cards

		result.append({
			"player_idx": i,
			"prev_score": p.previous_score,
			"card_pts": p.captured_card_points,
			"tablanette": p.tablanette_points,
			"most_cards": most_cards,
			"cards_count": p.captured_card_count,
			"realtime_score": realtime_score
		})
	return result


func _next_turn() -> void:
	"""Move to next player's turn."""
	if Animator._speed > 0:
		_show_scores()
		#print("[NEXT] Passing to next player (cur=" + str(_cur_player) + ")")
	await _deal_more_cards()
	_save_game()  # auto-save after end of player's turn
	_start_turn()


# ─── Capture selection UI ───────────────────────────────────────────────────

func _render_capture_options() -> void:
	"""Render capture options as clickable buttons in the message box."""
	# Sort options by cards captured (descending) — most cards first
	_capture_options.sort_custom(func(a: Move, b: Move) -> bool:
		return a.cards_to_capture.size() > b.cards_to_capture.size()
	)
	_central_display.unselect()
	_add_button.global_position = _central_display.get_append_position()
	_add_button.show()
	_capture_button.size.x = _add_button.position.x
	_capture_button.show()
	print("Capture options:")
	for i in range(_capture_options.size()):
		print("  " + _capture_options[i].description)
	_render_capture_options_with_highlight()

func _render_capture_options_with_highlight() -> void:
	"""Highlight the cards for the currently selected option index."""
	_central_display.unselect()
	if _capture_options.size() > 0:
		for c in _capture_options[_selected_option_idx].cards_to_capture:
			c.selected = true
		print("[SELECTED] Option " + str(_selected_option_idx) + ": " + _capture_options[_selected_option_idx].description)


func _abort_capture_selection() -> void:
	"""Clear capture selection, return to card picking."""
	_central_display.unselect()
	for btn in _option_buttons:
		btn.queue_free()
	_option_buttons.clear()
	_message_box.hide()
	_capture_selected_card = null
	_selected_option_idx = 0
	#_state = State.HUMAN_SELECT


func _on_round_over_pressed() -> void:
	_message_box.hide()
	#Animator._speed = pow(2, get_parent()._level_selector._speed_level.level)
	if _random_seed:
		_random_seed += 1
	_new_round()


func _on_new_game_pressed() -> void:
	_message_box.hide()
	# Remove New Game button
	for c in _message_box.get_children():
		if c is Button and c.text == "NEW GAME":
			c.queue_free()
	#Animator._speed = pow(2, get_parent()._level_selector._speed_level.level)
	_new_game()


# ─── Scores display ─────────────────────────────────────────────────────────

func _show_scores() -> Array[Dictionary]:
	"""Return and print score breakdown (reads from computed state)."""
	var lines: Array[String]
	var result := _compute_all_scores()
	for entry in result:
		lines.append(
			"P" + str(entry.player_idx) + ":"
			+ str(entry.prev_score) + "+"
			+ str(entry.card_pts) + "+"
			+ str(entry.tablanette) + "+"
			+ str(entry.most_cards) + "("
			+ str(entry.cards_count) + ")="
			+ str(entry.realtime_score)
		)
	print("\n" + _array_join(lines, "\n"))
	return result


# ─── Signal handlers ────────────────────────────────────────────────────────




func _on_menu_button_pressed() -> void:
	menu_pressed.emit()


# ============================================================================
# Helpers
# ============================================================================

static func _array_join(arr: Array[String], sep: String) -> String:
	if arr.is_empty():
		return ""
	var result: String = arr[0]
	for i in range(1, arr.size()):
		result += sep + arr[i]
	return result


func _on_capture_button_pressed() -> void:
	print("capture_button_pressed")
	if _capture_options.size() > 0 and _selected_option_idx < _capture_options.size():
		var p := _players[_cur_player]
		p._state = Player.State.IDLE
		p.hand.unselect()
		_central_display.unselect()
		_capture_button.hide()
		_add_button.hide()
		await _execute_capture(p, _capture_options[_selected_option_idx])


func _on_add_button_pressed() -> void:
	print("add_button_pressed")
	var p := _players[_cur_player]
	for c in p.hand.get_children():
		if c.selected:
			p._state = Player.State.IDLE
			_central_display.unselect()
			_capture_button.hide()
			_add_button.hide()
			if c.rank == Card.Rank.Jack:
				await _execute_capture(p, _capture_options[0])
			else:
				await _play_card_no_capture(p, c)
			c.selected = false
			break


func _on_score_button_pressed() -> void:
	hide()
	get_tree().paused = true
	scores_pressed.emit()


# ============================================================================
# Save / Load
# ============================================================================

const SAVE_PATH := "user://savedata.json"


func _on_start_play_pressed() -> void:
	pass  # Application.prepare_main() handles both paths


func _save_game() -> void:
	var data := {
		"cur_player": _cur_player,
		"table_cards": [],
		"deck": [],
		"players": [],
		"last_capture_player": _last_capture_player
	}

	# Table cards in order
	for c in _table_cards:
		if c is Card:
			data["table_cards"].append(c.get_display_value())

	# Deck cards (order matters)
	for child in _deck.get_children():
		data["deck"].append(child.get_display_value())

	# Per-player state
	for p in _players:
		if !p or !p.is_active():
			continue
		var hand_cards: Array[String] = []
		for c in p.hand.get_children():
			if c is Card:
				hand_cards.append(c.get_display_value())
		var pdata := {
			"idx": p.idx,
			"prev_score": p.previous_score,
			"round_score": p.round_score,
			"tablanette_points": p.tablanette_points,
			"captured_card_points": p.captured_card_points,
			"captured_count": p.captured_card_count,
			"active": true,
			"hand_cards": hand_cards
		}
		data["players"].append(pdata)

	# Last capture player (only if valid)
	if _last_capture_player < 0:
		data["last_capture_player"] = -1

	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("Save failed: could not open " + SAVE_PATH)
		return

	var json_str := JSON.stringify(data)
	print("SAVE: " + json_str)
	file.store_line(json_str)
	file.close()


func _load_game() -> void:
	if !FileAccess.file_exists(SAVE_PATH):
		push_error("Load failed: no save file found")
		_show_message("No saved game found.")
		return

	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		push_error("Load failed: could not open " + SAVE_PATH)
		return

	var json_str := file.get_as_text()
	file.close()
	print("LOAD: " + json_str)
	var parse_result = JSON.parse_string(json_str)
	if !parse_result or typeof(parse_result) != TYPE_DICTIONARY:
		push_error("Load failed: corrupted save data")
		_show_message("Saved game is corrupted.")
		return

	var data := parse_result as Dictionary

	# Validate structure
	if !data.has("cur_player") or !data.has("players"):
		push_error("Load failed: invalid save format")
		_show_message("Saved game is corrupted.")
		return

	_restore_game_state(data)


func _restore_game_state(data: Dictionary) -> void:
	# Restore scores per player
	var saved_players := data["players"] as Array
	for sp in saved_players:
		var pdata := sp as Dictionary
		var p_idx := pdata["idx"] as int
		if p_idx < _players.size():
			var p := _players[p_idx] as Player
			if p:
				p.previous_score = pdata.get("prev_score", 0)
			p.round_score = pdata.get("round_score", 0)
			p.tablanette_points = pdata.get("tablanette_points", 0)
			p.captured_card_points = pdata.get("captured_card_points", 0)
			p.captured_card_count = pdata.get("captured_count", 0)
			p._active = pdata.get("active", true) and p.ai_level > Player.AI_Level.Disabled

	# Restore table cards (face-up)
	var saved_table = data.get("table_cards", [] as Array)
	_central_display.clear()
	_table.show()
	for card_str in saved_table:
		var c := _central_display._add_card_from_string(card_str)
		c.faceup = true
	_central_display.shift_to(0)

	# Restore deck (facedown)
	var saved_deck = data.get("deck", [] as Array)
	for card_str in saved_deck:
		var c := _deck._add_card_from_string(card_str)
		c.faceup = false

	# Restore player hands (face-up for P0, facedown for others)
	for sp in saved_players:
		var pdata := sp as Dictionary
		var p_idx := pdata["idx"] as int
		if p_idx < _players.size():
			var p := _players[p_idx] as Player
			if p and pdata.has("hand_cards"):
				p.hand.clear()
				for card_str in pdata["hand_cards"]:
					var card := p.hand._add_card_from_string(card_str)
					if p.is_human():
						card.input_event.connect(p._on_card_input_event.bind(card))
					card.faceup = (p_idx == 0)
				p.hand.shift_to(0)

	# Set last capture player
	var value = data.get("last_capture_player", -1)
	_last_capture_player = value if typeof(value) == TYPE_INT else -1

	value = data.get("cur_player", -1)
	_cur_player = value if typeof(value) == TYPE_INT else -1


func _show_message(text: String) -> void:
	_message_label.text = text
	_message_box.show()
