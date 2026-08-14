# Grill Me Results

Generated: 2026-08-14T03:27:16.731Z

## Plan

(state was created by grill_record_turn; no plan recorded)

## Shared Understanding

Moumou card game implementation plan for the Tablanette project. Replace Tablanette entirely with Moumou (2-player only). Game logic in main.gd single script. Player scene includes AI. FSM states: MODE_PLAYER_MOVE, MODE_ANIMATE, MODE_SELECT_SUIT, MODE_ROUND_OVER. 36-card deck (6-A, 4 suits), Fisher-Yates shuffle with optional seed. Round-based scoring (lower hand score wins per round, no EEPROM). Hand scores: J=20, A=15, K/Q=10, others=0. AI: two levels replicating Gamebuino exactly (L1: first valid move + random suit; L2: random valid move + suit with most cards). UI: art already in place, Main/Scores replicate Gamebuino layout. Reuse existing Card, Deck, Animator, Player scenes. Label with label_settings.tres for numbers (except level_selector). Click/tap on cards, modulate alpha for highlighting. Card play: slide from hand to central display. Card draw: from deck to hand. Move animations only for effects. Valid moves computed per-turn in main.gd. Card effects via flag system. Deck recycling with fast animation. Moumou event: instant detection (counter at 4), Gamebuino round-over screen. Initial deal: 5 cards each, 1 table card (top of deck, no effects). Player 0 always goes first. Fixed dealer. Central display button applies all pending effects and moves cards to played pile (last 4 visible). No EEPROM persistence. Project cleanup: keep all Tablanette files, overwrite game logic, adjust layouts. Export presets updated to Moumou. Help screen: quick reference with card pages for special cards only. Pause menu and start scene already in place.

## Questions and Answers

### 1. Initial table card — How is the first table card determined?

**Recommended answer:** Top of deck — simply flip the top card, no special handling

**User answer:** A

**Status:** resolved

**Notes:** User chose A: Top of deck, simply flip the top card, no special handling

### 2. Card effects timing — When do card effects trigger?

**Recommended answer:** Immediately — effect applies before the next player's turn

**User answer:** When player clicks the central display button meaning they are ready to apply effects of cards in the central display

**Status:** resolved

**Notes:** User described a delayed effect system: effects apply when player clicks central display button to confirm readiness

### 3. Central display button — What exactly does this button do?

**Recommended answer:** Apply all pending effects at once — draw cards, skip turns, check Moumou

**User answer:** Apply all pending effects and move cards to played cards deck

**Status:** resolved

**Notes:** User confirmed: Button applies all pending effects and moves cards to played cards deck

### 4. Played cards deck — How many cards to keep visible?

**Recommended answer:** Last 4 only — match the rules' "only last 4 visible" for Moumou detection

**User answer:** A

**Status:** resolved

**Notes:** User chose A: Last 4 only, matching the rules for Moumou detection

### 5. Moumou counter — How to track the Moumou condition?

**Recommended answer:** Exact Gamebuino — counter increments on rank match, resets on mismatch, triggers at 4

**User answer:** A

**Status:** resolved

**Notes:** User chose A: Exact Gamebuino implementation of Moumou counter

### 6. Turn order — What happens after each player's turn?

**Recommended answer:** Both — normal clockwise unless skip effect overrides

**User answer:** Replicate Gamebuino

**Status:** resolved

**Notes:** User chose to replicate Gamebuino's turn order: simple clockwise (cur_player + 1) % PLAYER_COUNT, with skip effects handled via FLAG_OPPONENT_SKIPS causing opponent to draw

### 7. Round end condition — What ends a round?

**Recommended answer:** First player to empty hand wins the round

**User answer:** Replicate Gamebuino

**Status:** resolved

**Notes:** User chose to replicate Gamebuino: round ends when current player has empty hand and passes (CMD_PASS), or when Moumou event occurs

### 8. Hand score calculation — Confirming the scoring formula?

**Recommended answer:** Confirm — exactly as Gamebuino: J=20, A=15, K/Q=10, others=0

**User answer:** A

**Status:** resolved

**Notes:** User confirmed: exactly as Gamebuino - J=20, A=15, K/Q=10, others=0

### 9. Scores scene — What scores to display after each round?

**Recommended answer:** Hand scores only — show each player's remaining hand score, declare winner

**User answer:** Replicate Gamebuino

**Status:** resolved

**Notes:** User chose to replicate Gamebuino's round-over screen: "ROUND COMPLETE:" text, "MOUMOU!" or "EMPTY HAND", both players' hands drawn as mini-decks, hand_score and cumulative _score for each player

### 10. Played cards — What happens to cards after effects are applied?

**Recommended answer:** Move to played pile — cards go to a "played" deck, last 4 visible

**User answer:** A

**Status:** resolved

**Notes:** User chose A: Move to played pile with last 4 visible

### 11. Card play animation — How do cards animate when played?

**Recommended answer:** Slide from hand to table — card slides from player's hand position to the central display

**User answer:** A

**Status:** resolved

**Notes:** User chose A: Slide from hand to table, matching Gamebuino's animateMove() approach

### 12. Card draw animation — How do drawn cards animate?

**Recommended answer:** From deck to hand — card flies from deck icon to player's hand position

**User answer:** A

**Status:** resolved

**Notes:** User chose A: From deck to hand, matching Gamebuino's startDraw() animation

### 13. Pass action — What happens when a player passes?

**Recommended answer:** Visual feedback — brief "pass" indicator, then next player's turn

**User answer:** C

**Status:** resolved

**Notes:** User chose C: Silent pass, no visual feedback, just advance to next player

### 14. Card selection — What happens when a player clicks an invalid card?

**Recommended answer:** Nothing — invalid cards are greyed out and unclickable

**User answer:** A

**Status:** resolved

**Notes:** User chose A: Invalid cards are greyed out and unclickable

### 15. Valid card highlighting — How to indicate which cards can be played?

**Recommended answer:** Modulate alpha — brighten/alpha-adjust valid cards (like Tablanette's cursor)

**User answer:** A

**Status:** resolved

**Notes:** User chose A: Modulate alpha for valid card highlighting, like Tablanette's cursor

### 16. Initial state — What is the game state after setup but before first turn?

**Recommended answer:** Player 0's turn, 5 cards each, 1 table card, full deck

**User answer:** A

**Status:** resolved

**Notes:** User chose A: Player 0's turn, 5 cards each, 1 table card, full deck

### 17. Deck recycling — When exactly does recycling trigger?

**Recommended answer:** When deck is empty — recycle when there are no cards left to draw from

**User answer:** A

**Status:** resolved

**Notes:** User chose A: Recycle when deck is empty

### 18. Game logic ownership — Where does the core game logic live?

**Recommended answer:** main.gd owns everything — game state, rules, turn management all in one script

**User answer:** A

**Status:** resolved

**Notes:** User chose A: main.gd owns everything - game state, rules, turn management all in one script

### 19. Deck scene — What methods should the Deck scene expose?

**Recommended answer:** prepare_standard() + shuffle() + draw_card() — minimal API

**User answer:** Reuse existing scene

**Status:** resolved

**Notes:** User chose to reuse the existing Deck scene without changes

### 20. Card scene — What should the Card scene expose?

**Recommended answer:** set_card(rank, suit) + set_face_up(bool) — minimal API

**User answer:** Reuse existing scene and patterns

**Status:** resolved

**Notes:** User chose to reuse the existing Card scene and patterns without changes

### 21. Player scene — What should the Player scene manage?

**Recommended answer:** Hand display only — manage card positions, selection, highlighting

**User answer:** C

**Status:** resolved

**Notes:** User chose C: Player scene manages cards and includes AI logic

### 22. AI integration — How does the AI make decisions?

**Recommended answer:** Player scene calls AI module — Player scene queries AI for valid moves and picks

**User answer:** A

**Status:** resolved

**Notes:** User chose A: Player scene calls AI module, Player scene queries AI for valid moves and picks

### 23. Animator scene — What animations should it support?

**Recommended answer:** flip_card(), move_card(), delay() — minimal set

**User answer:** Don't change Animator, reuse

**Status:** resolved

**Notes:** User chose to reuse the existing Animator without changes

### 24. Digit sprite — Should it be kept or replaced?

**Recommended answer:** Replace digit sprite with Label — all numbers use Label nodes

**User answer:** C

**Status:** resolved

**Notes:** User chose C: Keep digit sprite as-is

### 25. Export presets — Should the export presets be updated?

**Recommended answer:** Update to Moumou — change project name, icon, and settings for Moumou

**User answer:** A

**Status:** resolved

**Notes:** User chose A: Update export presets to Moumou - change project name, icon, and settings

### 26. project.godot — What to update?

**Recommended answer:** Full update — project name, icon, autoloads, rendering settings for Moumou

**User answer:** C

**Status:** resolved

**Notes:** User chose C: Keep project.godot as-is, reuse Tablanette's project.godot

### 27. Help screen — What content should the help screen include?

**Recommended answer:** Quick reference — key rules only (how to play, special cards, scoring)

**User answer:** B

**Status:** resolved

**Notes:** User chose B: Quick reference with key rules only - how to play, special cards, scoring

### 28. Card help pages — Should each card type have its own help page?

**Recommended answer:** Yes — individual pages for 6, 7, 8, J, A, Kc with their effects

**User answer:** C

**Status:** resolved

**Notes:** User chose C: Only special cards need help pages - normal cards (6-9, T, Q) don't need help

### 29. Pause menu — What options should the pause menu have?

**Recommended answer:** Resume, change mode (Human/AI), exit to menu

**User answer:** Already in place

**Status:** resolved

**Notes:** User confirmed pause menu is already implemented

### 30. Start scene — What options should the start screen have?

**Recommended answer:** "Start Game" button only — mode selected via level selector

**User answer:** Already in place

**Status:** resolved

**Notes:** User confirmed start scene is already implemented

### 31. Level selector — What options should the level selector have for Moumou?

**Recommended answer:** AI level (L1/L2) + vs mode (Human/Human, Human/AI, AI/AI)

**User answer:** Already in place

**Status:** resolved

**Notes:** User confirmed level selector is already implemented

### 32. Digit sprite — What numbers need to be displayed?

**Recommended answer:** Scores only — hand scores and round scores

**User answer:** Only used in src/level_selector/. Use labels with src/tres/label_settings.tres elsewhere

**Status:** resolved

**Notes:** User confirmed digit sprite is only used in level_selector scene. All other numbers use Label nodes with label_settings.tres theme.

### 33. Label settings — Confirming the label_settings.tres theme?

**Recommended answer:** Confirm — use label_settings.tres for all Label nodes in the game

**User answer:** A

**Status:** resolved

**Notes:** User confirmed: use label_settings.tres for all Label nodes in the game

### 34. Game state machine — Should the FSM be in main.gd or a separate script?

**Recommended answer:** In main.gd — all state transitions in one file

**User answer:** C

**Status:** resolved

**Notes:** User chose C: Enum-based, simple enum in main.gd, no separate class

### 35. FSM states — What states should the game FSM have?

**Recommended answer:** More granular — DEALING, PLAYER_TURN, AI_TURN, EFFECTS_APPLYING, SELECT_SUIT, ROUND_OVER, NEW_ROUND

**User answer:** C

**Status:** resolved

**Notes:** User chose C: Exact Gamebuino states - MODE_PLAYER_MOVE, MODE_ANIMATE, MODE_SELECT_SUIT, MODE_ROUND_OVER

### 36. Command system — Should there be a command queue/pattern?

**Recommended answer:** Yes — commands (PLAY_CARD, DRAW, SKIP, etc.) queued and processed

**User answer:** Not sure, commands were for Gamebuino game loop, which isn't applicable to Godot

**Status:** resolved

**Notes:** User indicated Gamebuino's command system doesn't apply to Godot's event-driven architecture. Will use signals/direct calls instead.

### 37. Signal architecture — What signals should be used for communication?

**Recommended answer:** Card clicked → main.gd — Player scene emits signal when card is clicked

**User answer:** A

**Status:** resolved

**Notes:** User chose A: Card clicked → main.gd, Player scene emits signal when card is clicked

### 38. Card click signal — What data should the card-clicked signal carry?

**Recommended answer:** Card index in hand — just the index of the clicked card

**User answer:** See src/player/player.gd _on_card_input_event()

**Status:** resolved

**Notes:** User pointed to existing _on_card_input_event() in Player scene. The signal already carries the Card object: signal card_clicked(card: Card). This will be reused.

### 39. Deck scene — What should the Deck scene manage?

**Recommended answer:** Reuse as-is — the existing Deck scene handles card storage and display

**User answer:** B

**Status:** resolved

**Notes:** User chose B: Adapt existing Deck scene by removing Tablanette-specific logic (capture, tablanette points) while keeping card storage and display

### 40. Card rank/suit enums — What should the Card scene's enums look like?

**Recommended answer:** Update to Moumou — Rank(6, 7, 8, 9, T, J, Q, K, A) and Suit(CLUBS, HEARTS, DIAMONDS, SPADES)

**User answer:** B

**Status:** resolved

**Notes:** User chose B: Keep Tablanette enums as-is

### 41. Card value mapping — How should card values be determined for scoring?

**Recommended answer:** Method on Card — get_value() returns 20 for J, 15 for A, 10 for K/Q, 0 for others

**User answer:** Replicate Gamebuino

**Status:** resolved

**Notes:** User chose to replicate Gamebuino: external CardValue() function that extracts value from card, matching the C approach

### 42. Valid moves detection — Where should find_valid_moves() live?

**Recommended answer:** In main.gd — game logic owns valid move detection

**User answer:** A

**Status:** resolved

**Notes:** User chose A: In main.gd, game logic owns valid move detection

### 43. main.gd structure — How should main.gd be organized?

**Recommended answer:** Single script — all game logic in one large script

**User answer:** A

**Status:** resolved

**Notes:** User chose A: Single script, all game logic in one large script

### 44. Main scene layout — Confirming the 84×48 viewport approach?

**Recommended answer:** Viewport container — Godot Viewport at 84×48, scaled to fill screen

**User answer:** Already in place

**Status:** resolved

**Notes:** User confirmed viewport approach is already implemented

### 45. Card positioning — How should card positions be managed?

**Recommended answer:** Hardcoded coordinates — each card has fixed x,y in main.gd

**User answer:** B

**Status:** resolved

**Notes:** User chose B: Relative positioning, cards positioned relative to hand/deck nodes

### 46. Animation timing — Should animation speeds be configurable?

**Recommended answer:** Yes — speed slider controls all animation durations

**User answer:** A

**Status:** resolved

**Notes:** User chose A: Speed slider controls all animation durations

### 47. Shuffle seed — Should shuffling support a seed for reproducibility?

**Recommended answer:** Yes — optional seed parameter in shuffle(seed) for debugging/testing

**User answer:** A

**Status:** resolved

**Notes:** User chose A: Optional seed parameter in shuffle(seed) for debugging/testing

### 48. Card face state — How should face-up/face-down be managed?

**Recommended answer:** Property on Card — face_up: bool toggled by set_face_up()

**User answer:** Already in place

**Status:** resolved

**Notes:** User confirmed card face state is already implemented in the Card scene

### 49. Card selection — How should card selection state be managed?

**Recommended answer:** Property on Card — selected: bool toggled by click

**User answer:** A

**Status:** resolved

**Notes:** User chose A: Property on Card for selection state, card.selected = true highlights it

### 50. Error handling — How should invalid game states be handled?

**Recommended answer:** Assertions — assert() for impossible states, crash in debug

**User answer:** No preference

**Status:** resolved

**Notes:** User has no preference. Will use assertions (recommended) as default.

## Agreed Decisions

- Replace Tablanette entirely with Moumou (2-player only)
- Godot-native architecture, game logic in main.gd single script
- Player scene includes AI logic
- FSM states: MODE_PLAYER_MOVE, MODE_ANIMATE, MODE_SELECT_SUIT, MODE_ROUND_OVER (exact Gamebuino)
- 36-card deck (6-A, 4 suits), Fisher-Yates shuffle with optional seed
- Round-based scoring (lower hand score wins per round), no EEPROM
- Hand scores: J=20, A=15, K/Q=10, others=0 (exact Gamebuino)
- AI: two levels replicating Gamebuino exactly
- UI: art already in place, Main/Scores replicate Gamebuino layout
- Reuse existing Card, Deck, Animator, Player scenes
- Label with label_settings.tres for numbers (except level_selector)
- Click/tap on cards, modulate alpha for highlighting and valid cards
- Card play: slide from hand to central display; Card draw: from deck to hand
- Move animations only for card effects
- Valid moves computed per-turn in main.gd (like Gamebuino's find_valid_moves)
- Card effects via flag system (FLAG_DRAW, FLAG_PASS, FLAG_OPPONENT_SKIPS, FLAG_MOUMOU, etc.)
- Deck recycling with fast animation
- Moumou event: instant detection (counter at 4), Gamebuino round-over screen
- Initial deal: 5 cards each, 1 table card (top of deck, no effects)
- Player 0 always goes first; fixed dealer
- Central display button applies all pending effects and moves cards to played pile (last 4 visible)
- No EEPROM persistence; round-independent
- Keep all Tablanette files, overwrite game logic, adjust layouts
- Export presets updated to Moumou
- Help screen: quick reference with card pages for special cards only
- Pause menu, start scene, level selector already in place

## Open Risks

- Card enums from Tablanette may not match Moumou's rank set (6-A vs Tablanette's ranks) - need verification
- Deck scene has Tablanette-specific logic (capture, tablanette points) that must be removed
- Player scene has Tablanette-specific scoring fields (tablanette_points, captured_card_points) that must be removed
- Digit sprite in level_selector uses a different rendering approach than the rest of the game
- Central display button concept is new - need to design its interaction flow
- Moumou rules document and Gamebuino implementation have a discrepancy on the '6' card covering mechanic (same player vs next player) - Gamebuino approach will be followed

## Next Decision Needed

Implementation: ready to begin coding
