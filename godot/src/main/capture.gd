extends Node

func compute_card_points(card: Card) -> int:
	if card.suit == Card.Suit.CLUBS and card.rank == Card.Rank.Two:
		return 1
	elif card.rank in [Card.Rank.Ace, Card.Rank.King, Card.Rank.Queen, Card.Rank.Jack]:
		return 1
	elif card.rank == Card.Rank.Ten and card.suit != Card.Suit.DIAMONDS:
		return 1
	elif card.rank == Card.Rank.Ten and card.suit == Card.Suit.DIAMONDS:
		return 2
	return 0

func compute_all_captures(table_cards: Array[Card], played_card: Card) -> Array[Move]:
	var moves: Array[Move]
	if _can_always_capture(played_card):
		var move := Move.new(played_card, table_cards.duplicate(), false)
		moves.append(move)
		return moves
	var rank_matches: Array[Card] = _find_rank_matches(table_cards, played_card.rank)
	var target_values: Array[int] = _get_card_values(played_card)
	var sum_matches: Array
	for target in target_values:
		var matches := _find_sum_matches(table_cards, target)
		for m in matches:
			var already := false
			for existing in sum_matches:
				if _arrays_equal(m, existing):
					already = true
					break
			if not already:
				sum_matches.append(m)
	var rank_subsets := _power_set(rank_matches)
	for rank_subset in rank_subsets:
		var remaining: Array[Card] = _get_remaining(table_cards, rank_subset)
		# Rank-match-only capture (valid even if remaining can't be partitioned)
		if not rank_subset.is_empty():
			var is_tablanette: bool = remaining.is_empty()
			var score := _tablanette_score(played_card, rank_subset.size(), 0) if is_tablanette else 0
			var subset_duplicate: Array[Card] = []
			for c in rank_subset:
				subset_duplicate.append(c)
			var move := Move.new(played_card, subset_duplicate, is_tablanette, score)
			moves.append(move)
		# Find partitions of remaining into sum-match sets
		for target in target_values:
			var partitions := _find_partitions(remaining, target)
			for partition in partitions:
				var all_captured: Array[Card] = []
				for c in rank_subset:
					all_captured.append(c)
				for subset in partition:
					for card in subset:
						all_captured.append(card)
				var is_tablanette := all_captured.size() == table_cards.size()
				var score := _tablanette_score(played_card, rank_subset.size(), partition.size())
				var move := Move.new(played_card, all_captured, is_tablanette, score)
				moves.append(move)
		# Combine rank match with partial sum match
		for target in target_values:
			var sum_subsets := _find_sum_matches(remaining, target)
			for subset in sum_subsets:
				var all_captured: Array[Card] = []
				for c in rank_subset:
					all_captured.append(c)
				for card in subset:
					all_captured.append(card)
				var is_tablanette := all_captured.size() == table_cards.size()
				var score := _tablanette_score(played_card, rank_subset.size(), 1) if is_tablanette else 0
				var move := Move.new(played_card, all_captured, is_tablanette, score)
				moves.append(move)
		# Sum-only capture (no rank matches)
		if rank_subset.is_empty():
			for target in target_values:
				var sum_subsets := _find_sum_matches(remaining, target)
				for subset in sum_subsets:
					var is_tablanette: bool = subset.size() == table_cards.size()
					var score := _tablanette_score(played_card, 0, 1) if is_tablanette else 0
					var move := Move.new(played_card, subset, is_tablanette, score)
					moves.append(move)
	# Deduplicate: moves differing only by card order are the same
	var unique: Array[Move] = []
	var seen_keys: Dictionary = {}
	for move in moves:
		var key := move.get_capture_key()
		if not key in seen_keys:
			seen_keys[key] = true
			unique.append(move)
	return unique

## Find all ways to partition `cards` into subsets that each sum to `target`.
## Returns Array[Array[Array[Card]]] — list of partitions, each partition is a list of subsets.
func _find_partitions(cards: Array[Card], target: int) -> Array:
	var results: Array
	if cards.is_empty():
		return results
	_find_partitions_recursive(cards, target, [], results)
	return results

func _find_partitions_recursive(cards: Array[Card], target: int,
									   current_partition: Array, results) -> void:
	if cards.is_empty():
		results.append(current_partition.duplicate())
		return
	# Pick first card — it must belong to one of the sum sets
	var first := cards[0]
	var remaining := _get_remaining(cards, [first])
	# Try each possible value of the first card (Ace = 1 or 11)
	var first_vals := _get_card_values(first)
	for first_val in first_vals:
		if first_val > target:
			continue
		_find_subsets_including(first, target, remaining, [first], first_val,
								current_partition, results)

func _find_subsets_including(fixed_card: Card, target: int,
								   remaining: Array[Card],
								   current_subset: Array[Card], current_sum: int,
								   current_partition, results) -> void:
	if current_sum == target:
		# Found valid sum set — recurse on leftover cards
		var new_partition: Array = current_partition.duplicate()
		new_partition.append(current_subset.duplicate())
		var leftover := _get_remaining(remaining, current_subset)
		_find_partitions_recursive(leftover, target, new_partition, results)
	# Don't return — keep searching for larger subsets that also sum to target
	for i in range(remaining.size()):
		var card := remaining[i]
		# Skip cards already in current_subset
		if _card_in_array(card, current_subset):
			continue
		var card_vals := _get_card_values(card)
		for val in card_vals:
			if current_sum + val <= target:
				current_subset.append(card)
				_find_subsets_including(fixed_card, target, remaining,
										current_subset, current_sum + val,
										current_partition, results)
				current_subset.pop_back()

func _tablanette_score(capturing_card: Card, rank_match_count: int, sum_match_count: int) -> int:
	var capturing_value: int = 11 if capturing_card.rank == Card.Rank.Ace else capturing_card.get_point_value()
	return (rank_match_count + sum_match_count + 1) * capturing_value

func _get_card_values(card: Card) -> Array[int]:
	if card.rank == Card.Rank.Ace:
		return [1, 11]
	return [card.get_point_value()]

func _find_rank_matches(table_cards: Array[Card], played_rank: Card.Rank) -> Array[Card]:
	var matches: Array[Card]
	for card in table_cards:
		if card.rank == played_rank:
			matches.append(card)
	return matches

func _find_sum_matches(table_cards: Array[Card], target: int) -> Array:
	var results: Array
	var current: Array[Card]
	_subset_sum(table_cards, target, 0, current, results)
	# Deduplicate: Ace can be 1 or 11, producing same subset via different paths
	var unique: Array
	for subset in results:
		var found := false
		for existing in unique:
			if _arrays_equal(subset, existing):
				found = true
				break
		if not found:
			unique.append(subset)
	return unique

func _subset_sum(cards: Array[Card], target: int, start: int,
					current: Array[Card], results) -> void:
	if target == 0:
		results.append(current.duplicate())
		return
	for i in range(start, cards.size()):
		var card := cards[i]
		var values: Array[int] = _get_card_values(card)
		for val in values:
			if val <= target:
				current.append(card)
				_subset_sum(cards, target - val, i + 1, current, results)
				current.pop_back()

func _can_always_capture(played_card: Card) -> bool:
	return played_card.rank == Card.Rank.Jack

func _compute_card_points_for_pile(captured_pile: Array[Card]) -> int:
	var points: int = 0
	for card in captured_pile:
		points += compute_card_points(card)
	return points

func _power_set(items: Array[Card]) -> Array:
	var results: Array
	results.append([])
	for item in items:
		var new_subsets: Array
		for subset in results:
			var extended: Array = subset.duplicate()
			extended.append(item)
			new_subsets.append(extended)
		results.append_array(new_subsets)
	return results

func _get_remaining(cards: Array[Card], excluded: Array) -> Array[Card]:
	var remaining: Array[Card]
	for card in cards:
		var found := false
		for exc in excluded:
			if card == exc:
				found = true
				break
		if not found:
			remaining.append(card)
	return remaining

func _arrays_equal(a: Array[Card], b: Array[Card]) -> bool:
	return Card.cards_equal(a, b)

func _card_in_array(card: Card, arr: Array[Card]) -> bool:
	for c in arr:
		if c.equals(card):
			return true
	return false

func _is_subset_of(subset: Array[Card], superset: Array[Card]) -> bool:
	for card in subset:
		var found := false
		for s in superset:
			if card.equals(s):
				found = true
				break
		if not found:
			return false
	return true
