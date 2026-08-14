# Moumou Implementation Plan

## 1. Project Setup

1. Update project.godot for Moumou (project name, icon, any platform settings)
2. Update export_presets.cfg for Moumou branding
3. Rename or archive Tablanette-specific files while keeping shared infrastructure (Gamebuino.ttf font, label_settings.tres, animator methods)
4. Create src/tres/ directory if not present (for label_settings.tres)
5. Verify all art assets cover Moumou's rank set (6-A in 4 suits)

## 2. Card Data Model

6. Update Card scene's Rank enum to Moumou's ranks: 6, 7, 8, 9, T, J, Q, K, A
7. Verify Card scene's Suit enum matches: CLUBS, HEARTS, DIAMONDS, SPADES
8. Add Card.get_value() method replicating Gamebuino's hand_score: J=20, A=15, K/Q=10, others=0
9. Ensure Card has face_up property and set_face_up() method (already exists)
10. Ensure Card has selected property and visual highlight (modulate alpha, already exists)
11. Verify card art covers all 36 cards (9 ranks x 4 suits)

## 3. Deck Scene

12. Adapt Deck scene by removing Tablanette-specific logic (capture, tablanette points)
13. Add Deck.prepare_standard() method: loop through ranks (6-A) x suits, create 36 cards
14. Add Deck.shuffle(seed: int = -1) method: Fisher-Yates with optional seed for reproducibility
15. Add Deck.draw_card() method: return top card and remove from deck
16. Add Deck.is_empty() method: return true when no cards remain
17. Add Deck.get_card_count() method: return remaining card count
18. Keep existing card display and positioning functionality

## 4. Player Scene

19. Remove Tablanette-specific fields: tablanette_points, captured_card_points, captured_card_count, previous_score, round_score
20. Keep Player.card_clicked(card: Card) signal for human input
21. Keep Player.move_chosen(move: Move) signal for AI output
22. Keep Player.hand (Deck node) for card storage
23. Keep Player.ai_level property and badge display
24. Keep Player.is_human() method
25. Keep Player.is_empty() method
26. Adapt Player.add_card(card: Card) for Moumou (no capture logic)
27. Remove Player.get_capture_options() and Player.play_card() (Tablanette capture logic)
28. Keep Player.clear_hand() method
29. Keep Player.is_active() method

## 5. Game State & FSM

30. Define FSM enum in main.gd: MODE_PLAYER_MOVE, MODE_ANIMATE, MODE_SELECT_SUIT, MODE_ROUND_OVER
31. Define GameData struct/class in main.gd containing:
    - players[2]: Player references
    - deck: Deck instance
    - table: Array of played cards
    - played: Array of cards in played pile
    - cur_player: int (0 or 1)
    - cur_turn: int (round turn counter)
    - demanded_suit: Suit or Undefined
    - moumou_counter: int
    - game_mode: GameMode (Human/Human, Human/AI, AI/AI)
    - ai_level: AILevel for each player
    - hand_scores[2]: int
32. Define flags enum: FLAG_DRAW, FLAG_PASS, FLAG_RESTRICT_VALUE, FLAG_MOUMOU, FLAG_EMPTY_HAND, FLAG_OPPONENT_SKIPS
33. Define ValidMoves struct: items[], count, flags

## 6. Valid Moves System

34. Implement find_valid_moves(player_idx: int) -> ValidMoves in main.gd:
    - Check if player hand is empty (cannot play)
    - If FLAG_MOUMOU set: only FLAG_PASS allowed
    - For each card in hand, check if playable:
      - Jack always playable
      - 6 always playable (as cover)
      - Card matching last card's rank or suit
      - Card matching demanded suit (if Jack demanded)
    - If last card is 6: set FLAG_DRAW, clear FLAG_PASS
    - If no valid moves and no FLAG_DRAW: set FLAG_PASS
35. Implement apply_card_effects(card: Card) -> flags:
    - 7: opponent draws 1 card
    - 8: opponent draws 2 cards + FLAG_OPPONENT_SKIPS
    - Ace: FLAG_OPPONENT_SKIPS
    - Kc: opponent draws 5 cards + FLAG_OPPONENT_SKIPS
    - Jack: set FLAG_DEMAND_SUIT
    - Check Moumou: if rank matches last rank, increment moumou_counter; reset if not; if moumou_counter == 4, set FLAG_MOUMOU
36. Implement check_moumou() -> bool: return moumou_counter >= 4
37. Implement get_valid_cards(player_idx: int) -> Array[int]: return indices of playable cards in player's hand

## 7. Card Effects & Flow

38. Implement apply_draw_effects(opponent_idx: int, count: int):
    - Check deck recycling if needed (check_recycle_deck)
    - Draw 'count' cards to opponent's hand
    - Animate cards from deck to opponent's hand
39. Implement apply_skip_effect(opponent_idx: int):
    - Set FLAG_OPPONENT_SKIPS
    - Next time opponent would play, they draw instead
40. Implement demand_suit() -> triggers MODE_SELECT_SUIT
41. Implement select_suit(suit: Suit):
    - Set demanded_suit
    - Return to MODE_PLAYER_MOVE
42. Implement apply_pending_effects_and_move_to_played():
    - Called when player clicks central display button
    - Apply all pending card effects
    - Move played cards to played pile (keep last 4 visible)
    - Check for Moumou condition
    - Check for round end (player hand empty)

## 8. Deck Recycling

43. Implement check_recycle_deck() in main.gd:
    - If deck is empty and player needs to draw:
      - Take all table cards except last 4
      - Shuffle them into new deck
      - Animate cards flying back to deck icon (fast animation)
44. Ensure recycle deck animation is fast and unobtrusive

## 9. Initial Deal

45. Implement initial_deal() in main.gd:
    - Clear both players' hands
    - Clear table and played piles
    - Prepare standard deck (36 cards)
    - Shuffle deck
    - Deal 5 cards to each player (alternating, animated)
    - Place top card of deck on table (face-up, no effects)
    - Set cur_player to 0 (Player 0 always goes first)
    - Set game mode to MODE_PLAYER_MOVE
46. Implement deal animation: sequential alternating cards from deck to each player's hand

## 10. Game Loop

47. Implement process_game() in main.gd (called each frame/tick):
    - Switch on game_mode (MODE_PLAYER_MOVE, MODE_ANIMATE, MODE_SELECT_SUIT, MODE_ROUND_OVER)
    - MODE_PLAYER_MOVE:
      - If cur_player is Human: wait for card_clicked signal
      - If cur_player is AI: call ai_select_move()
    - MODE_ANIMATE: wait for animation to complete
    - MODE_SELECT_SUIT: wait for suit selection
    - MODE_ROUND_OVER: show round-over screen, wait for tap to continue
48. Implement next_turn():
    - If FLAG_OPPONENT_SKIPS: skip opponent, set cur_player to next player
    - Else: cur_player = (cur_player + 1) % 2
    - Reset flags
    - Check if current player has empty hand
    - If empty hand: transition to MODE_ROUND_OVER
49. Implement play_card(card_idx: int, player_idx: int):
    - Remove card from player's hand
    - Animate card from hand to central display
    - Apply card effects via apply_card_effects()
    - Set game_mode to MODE_ANIMATE
    - After animation, apply pending effects and move to played pile
    - Check for Moumou
    - Transition to next state

## 11. AI Implementation

50. Implement ai_select_move() in main.gd:
    - Get current player
    - If ai_level == Human: return (wait for human input)
    - If ai_level == Level_1:
      - Get valid moves
      - Pick first valid move (index 0)
      - If no valid moves: draw if FLAG_DRAW, else pass
    - If ai_level == Level_2:
      - Get valid moves
      - Pick random valid move
      - If no valid moves: draw if FLAG_DRAW, else pass
    - If valid move is Jack: call ai_demand_suit()
    - Emit move_chosen signal with selected move
51. Implement ai_demand_suit() in main.gd:
    - If ai_level == Level_1: return random suit
    - If ai_level == Level_2: return suit with most cards in AI's hand
52. Ensure AI respects endgame restrictions (cannot play 6 or Ace as last card)

## 12. Central Display Button

53. Add central display button node to main.tscn
54. Implement button click handler:
    - Apply all pending card effects (draws, skips)
    - Move played cards to played pile
    - Check for Moumou condition
    - Check for round end
    - Transition to appropriate state
55. Highlight button when there are pending effects to apply
56. Animate cards from central display to played pile when button clicked

## 13. Main Scene Layout

57. Verify 84x48 viewport container is in place (already exists)
58. Position Player 0 hand at bottom of screen (Gamebuino layout)
59. Position Player 1 hand at top of screen (Gamebuino layout)
60. Position deck icon on screen
61. Position table cards area
62. Position central display button
63. Position played cards area (last 4 visible)
64. Position scores display (using Label with label_settings.tres)
65. Use relative positioning for cards within hand/deck nodes

## 14. Round-Over Screen

66. Implement draw_round_over(is_moumou: bool) in main.gd:
    - Show "ROUND COMPLETE:" text
    - If is_moumou: show "MOUMOU!" text
    - Else: show "EMPTY HAND" text
    - Show both players' hands as mini-decks
    - Show each player's hand score (remaining cards scored)
    - Show each player's cumulative score (if tracking)
    - Wait for player tap to continue
67. Implement calculate_hand_score(player_idx: int) -> int:
    - Score remaining cards: J=20, A=15, K/Q=10, others=0
68. Implement transition to next round:
    - Clear hand scores
    - Call initial_deal()
    - Return to MODE_PLAYER_MOVE

## 15. Animation System

69. Reuse existing Animator scene without changes
70. Card play animation: slide from hand to central display
71. Card draw animation: from deck to player's hand
72. Pass action: silent (no visual feedback)
73. Deck recycling animation: fast card fly-back to deck icon
74. Moumou event: instant detection with brief visual flash
75. Speed slider (already in place) controls all animation durations

## 16. Help Screen

76. Update help screen content to Moumou rules
77. Quick reference section: how to play, special cards, scoring
78. Card reference pages for special cards only:
    - 6: must be covered (another 6, same suit, or Jack)
    - 7: opponent draws 1 card
    - 8: opponent draws 2 cards + skips turn
    - Jack: demand a suit
    - Ace: opponent skips turn
    - King of Clubs: opponent draws 5 cards + skips turn
79. Scoring reference: J=20, A=15, K/Q=10, others=0
80. Moumou rule: last 4 table cards of same rank ends round

## 17. Pause Menu

81. Verify pause menu is in place (already exists)
82. Ensure pause menu allows:
    - Resume game
    - Change AI mode (Human/Human, Human/AI, AI/AI)
    - Exit to start menu

## 18. Start Screen & Level Selector

83. Verify start scene is in place (already exists)
84. Verify level selector is in place (already exists)
85. Ensure level selector passes:
    - AI level (L1/L2)
    - vs mode (Human/Human, Human/AI, AI/AI)
    to main.gd on game start

## 19. Signal Architecture

86. Player.card_clicked(card: Card) signal: emitted when human clicks a card
87. Player.move_chosen(move) signal: emitted when AI selects a move
88. Animator animations use await for sequencing (no yield or create_timer)
89. All cross-scene communication via signals (never direct node references)
90. Signals pass actual data (cards, ranks), not indices

## 20. Error Handling & Debugging

91. Use assert() for impossible game states (debug builds)
92. Valid moves computation should handle all edge cases:
    - Empty hand
    - No valid moves
    - FLAG_MOUMOU active
    - FLAG_OPPONENT_SKIPS active
    - FLAG_RESTRICT_VALUE active (Jack suit demand)
93. Moumou counter resets when consecutive rank match breaks
94. Deck recycling handles edge case: table has fewer than 4 cards

## 21. Testing Checklist

95. Test all card effects: 6 covering, 7/8/Kc draws, Ace skip, Jack suit demand
96. Test Moumou detection: 4 consecutive same-rank cards on table
97. Test deck recycling: cards flow back when deck empties
98. Test AI Level 1: always picks first valid move, random suit demand
99. Test AI Level 2: picks random valid move, demands suit with most cards
100. Test endgame restrictions: cannot win with 6 or Ace as last card
101. Test round-over: lower hand score wins, scores displayed correctly
102. Test speed slider: all animation durations adjust correctly
103. Test pause menu: mode change works mid-game
104. Test help screen: all special cards documented
105. Test 2-player human vs human mode
106. Test 2-player human vs AI mode
107. Test that all art renders correctly at 84x48 viewport
