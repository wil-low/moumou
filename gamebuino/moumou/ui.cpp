#include "ui.h"
#include "ai.h"
#include "config.h"
#include "progmem.h"
#include <EEPROM.h>
#include <Gamebuino.h>

#define EEPROM_MAGIC_NUMBER 171

// uncomment this line to show debug prints instead of scores
// #define DEBUG_PRINTS

extern Gamebuino gb;
extern GameState gameState;

void UI::drawBoard() {

    gb.display.setColor(BLACK);

#ifdef DEBUG_PRINTS
    // Debug prints
    drawNumberRight(gameState._cur_player, 72, 2);
    drawNumberRight(gameState._valid_moves._flags, 72, 10);

    drawNumberRight(gameState._valid_moves._count, 83, 17);
    // drawNumberRight(gameState._moumou_counter, 83, 17);
    // drawNumberRight(gameState._pending_cmd, 83, 17);
    drawNumberRight(gameState._input_cmd, 83, 25);

    debug(CardValue(gameState._last_card), CardSuit(gameState._last_card));
    // drawNumberRight(gameState._fvm_calls, 83, 33);
    // drawNumberRight(_mode, 83, 41);
#else
    // Scores
    drawNumberRight(gameState._players[1]._score, 83, 17);
    drawNumberRight(gameState._players[0]._score, 83, 25);

    // Player 1 card count
    if (gameState._players[1]._hand._count)
        drawNumberRight(gameState._players[1]._hand._count, 72, 8);
#endif

    // Stock
    drawDeck(&gameState._deck, false);

    if (gameState._players[1]._hand._count != 0) {
        drawCard(gameState._players[1]._hand.x, gameState._players[1]._hand.y,
                 Card(Undefined, Spades, true));
    }

    Player &p = gameState._players[0];

    drawDeck(&p._hand, false);
    if (p._hand.scrollOffset > 0)
        drawLeftArrow(0, 38);
    if (p._hand._count - p._hand.scrollOffset > p._hand.maxVisibleCards)
        drawRightArrow(81, 38);

    drawDeck(&gameState._table, false);

    if (_mode == MODE_SELECT_SUIT) {
        drawSuitSelector();
    } else {
        drawDeck(&gameState._played, false);

        if (_mode != MODE_ANIMATE) {
            uint8_t idx = 0;
            for (uint8_t i = 0; i < p._hand._count; ++i) {
                if (idx < gameState._valid_moves._count &&
                    i == gameState._valid_moves._items[idx]) {
                    if (i >= p._hand.scrollOffset &&
                        i - p._hand.scrollOffset < p._hand.maxVisibleCards)
                        drawAllowedMove(p._hand.x +
                                            11 * (i - p._hand.scrollOffset),
                                        p._hand.y);
                    idx++;
                }
            }
            if (gameState._valid_moves._flags & FLAG_DRAW)
                drawAllowedMove(gameState._deck.x, gameState._deck.y);
            if (gameState._valid_moves._flags & FLAG_PASS) {
                if (gameState._played._count == 0) {
                    gb.display.setColor(GRAY);
                    gb.display.drawRect(2, 17, 9, 13);
                }
                drawAllowedMove(gameState._played.x, gameState._played.y);
            }
        }
    }

    if (gameState._demanded != Undefined) {
        gb.display.setColor(
            (gameState._demanded == Hearts || gameState._demanded == Diamonds)
                ? GRAY
                : BLACK);
        drawSuit(63, 2, gameState._demanded);
    }
}

static const char round_complete[] = "ROUND COMPLETE:";
static const char empty_hand[] = "EMPTY HAND";
static const char moumou[] = "MOUMOU";

void UI::drawRoundOver(bool is_moumou) {
    gb.display.setColor(BLACK);
    gb.display.fontSize = 1;

    gb.display.cursorX = 8;
    gb.display.cursorY = 17;
    gb.display.print(round_complete);

    gb.display.cursorY = 25;
    if (is_moumou) {
        gb.display.cursorX = 25;
        gb.display.print(moumou);
    } else {
        gb.display.cursorX = 17;
        gb.display.print(empty_hand);
    }

    // P1 deck
    drawDeck(&gameState._players[1]._hand, false);
    drawNumberRight(gameState._players[1]._hand_score, 83, 5);
    drawNumberRight(gameState._players[1]._score, 83, 17);
    if (gameState._players[1]._hand._count >
        gameState._players[1]._hand.maxVisibleCards) {
        gb.display.drawPixel(70, 14);
        gb.display.drawPixel(72, 14);
        gb.display.drawPixel(74, 14);
    }
    // P0 deck
    drawDeck(&gameState._players[0]._hand, false);
    drawNumberRight(gameState._players[0]._score, 83, 25);
    drawNumberRight(gameState._players[0]._hand_score, 83, 38);
    if (gameState._players[0]._hand._count >
        gameState._players[0]._hand.maxVisibleCards) {
        gb.display.drawPixel(70, 46);
        gb.display.drawPixel(72, 46);
        gb.display.drawPixel(74, 46);
    }
    if (gameState._players[0]._level != Human && _drawRoundOverTimer == 0)
        update_score(&gameState, this);
    else
        _drawRoundOverTimer--;
}

void UI::drawDealing() {
    if (_cardAnimationCount < _dealingCount && gb.frameCount % 4 == 0) {
        _cardAnimationCount++;
        playSoundA();
    }
    bool doneDealing = _cardAnimationCount == _dealingCount;
    for (int i = 0; i < _cardAnimationCount; i++) {
        auto ca = &_cardAnimations[i];
        if (ca->x != ca->destX || ca->y != ca->destY) {
            doneDealing = false;
            drawCard(ca->x, ca->y, ca->card);
            ca->x = updatePosition(ca->x, ca->destX);
            ca->y = updatePosition(ca->y, ca->destY);
            if (ca->x == ca->destX && ca->y == ca->destY)
                ca->destination->addCard(ca->card);
        }
    }
    if (doneDealing) {
        _dealingCount = 0;
        if (gameState._pending_cmd == CMD_SELECT_SUIT) {
            _selected_suit = Spades;
            _mode = MODE_SELECT_SUIT;
        } else
            _mode = MODE_PLAYER_MOVE;
    }
}

const char option0[] PROGMEM = "You vs L1";
const char option1[] PROGMEM = "You vs L2";
const char option2[] PROGMEM = "L2  vs L1";
const char statisticsOption[] PROGMEM = "Game statistics";
const char helpOption[] PROGMEM = "Help";
const char *const newGameMenu[] PROGMEM = {option0, option1, option2,
                                           helpOption};

const char quitOption[] PROGMEM = "Quit game";
const char resumeOption[] PROGMEM = "Resume game";
const char saveOption[] PROGMEM = "Save for later";
const char *const pauseMenu[] PROGMEM = {
    resumeOption, quitOption, statisticsOption, helpOption, saveOption};

bool continueGame;

const byte title[] PROGMEM = {
    64,   36,   0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
    0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x38, 0x03, 0x80, 0x00, 0x00,
    0x00, 0x00, 0x00, 0x38, 0x03, 0x80, 0x00, 0x00, 0x03, 0x00, 0x00, 0x78,
    0x03, 0xc0, 0x00, 0x00, 0x03, 0x00, 0x00, 0x7c, 0x07, 0xc0, 0x78, 0x0c,
    0x03, 0x00, 0x00, 0x7c, 0x07, 0xc0, 0xfc, 0x0c, 0x03, 0x00, 0x00, 0x6e,
    0x0e, 0xc0, 0xfc, 0x0c, 0x93, 0x00, 0x00, 0x66, 0x0c, 0xc0, 0xfc, 0x0c,
    0x93, 0x00, 0x00, 0x67, 0x1c, 0xc0, 0x78, 0x0c, 0x03, 0x00, 0x00, 0x63,
    0x18, 0xc3, 0xb7, 0x0c, 0x93, 0x00, 0x00, 0x60, 0x40, 0xc7, 0xff, 0x8c,
    0x93, 0x00, 0x00, 0xc0, 0xe0, 0x67, 0xff, 0x8c, 0x03, 0x00, 0x00, 0xc1,
    0xf0, 0x67, 0xff, 0x8c, 0x03, 0x00, 0x00, 0xc3, 0xf8, 0x63, 0xb7, 0x06,
    0x06, 0x00, 0x00, 0xc3, 0xf8, 0x60, 0x30, 0x07, 0x0e, 0x00, 0x00, 0xc3,
    0x58, 0x60, 0x30, 0x03, 0xfc, 0x00, 0x00, 0xc0, 0x40, 0x60, 0x30, 0x01,
    0xf8, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
    0x00, 0x00, 0x00, 0x00, 0x02, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
    0x07, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x0f, 0x80, 0x00, 0xce,
    0x0e, 0x00, 0x00, 0x0c, 0x07, 0x00, 0x00, 0xff, 0x3f, 0x03, 0x8e, 0x0c,
    0x02, 0x00, 0x00, 0xf3, 0xf3, 0x87, 0xff, 0x0c, 0x00, 0x00, 0x00, 0xe1,
    0xe1, 0xc7, 0xff, 0x0c, 0x00, 0x00, 0x00, 0xc0, 0xc0, 0xc7, 0xff, 0x0c,
    0x03, 0x00, 0x00, 0xc0, 0xc0, 0xc7, 0xff, 0x0c, 0x03, 0x00, 0x00, 0xc0,
    0xc0, 0xc3, 0xfe, 0x0c, 0x03, 0x00, 0x00, 0xc0, 0xc0, 0xc1, 0xfc, 0x0c,
    0x03, 0x00, 0x00, 0xc0, 0xc0, 0xc0, 0xf8, 0x06, 0x06, 0x00, 0x00, 0xc0,
    0xc0, 0xc0, 0x70, 0x07, 0x0e, 0x00, 0x00, 0xc0, 0xc0, 0xc0, 0x20, 0x03,
    0xfc, 0x00, 0x00, 0xc0, 0xc0, 0xc0, 0x00, 0x01, 0xf8, 0x00, 0x00, 0x00,
    0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
    0x00, 0x00};

UI::UI() {
    memset(_versusCount, 0, sizeof(_versusCount));
    memset(_versusWon, 0, sizeof(_versusWon));
}

static uint8_t helpStringLength(const char *text) {
    uint8_t len = 0;
    while (pgm_read_byte(text + len) != '\0')
        ++len;
    return len;
}

// Print a flash-resident string one newline-delimited line at a time.
static void printCenteredLines(const char *text) {
    const char *line = text;
    gb.display.textWrap = false;
    while (true) {
        uint8_t len = 0;
        uint8_t c;
        while ((c = pgm_read_byte(line + len)) != '\0' && c != '\n')
            ++len;
        gb.display.cursorX = (LCDWIDTH - len * gb.display.fontWidth) / 2;
        for (uint8_t i = 0; i < len; ++i)
            gb.display.write(pgm_read_byte(line + i));
        if (c == '\0')
            break;
        gb.display.write('\n');
        line += len + 1;
    }
}

static void drawHelp(uint8_t page) {
    // The page table is in flash, so fetch its string pointers first.
    const char *title = (const char *)pgm_read_word(&helpPages[page].title);
    const char *text = (const char *)pgm_read_word(&helpPages[page].text);

    gb.display.setColor(BLACK);
    gb.display.fontSize = 1;
    gb.display.textWrap = false;
    uint8_t titleLen = helpStringLength(title);
    gb.display.cursorX = (LCDWIDTH - titleLen * gb.display.fontWidth) / 2;
    gb.display.cursorY = 1;
    gb.display.print((const __FlashStringHelper *)title);
    if (page > 0)
        gb.display.drawChar(2, 1, '\x11', 1); // left arrow
    if (page + 1 < NUM_HELP_PAGES)
        gb.display.drawChar(LCDWIDTH - 6, 1, '\x10', 1); // right arrow

    gb.display.cursorY = 10;
    printCenteredLines(text);

    uint8_t footerLen = helpStringLength(helpFooter);
    gb.display.cursorX = LCDWIDTH - footerLen * gb.display.fontWidth;
    gb.display.cursorY = LCDHEIGHT - gb.display.fontHeight - 1;
    gb.display.print((const __FlashStringHelper *)helpFooter);
}

void UI::showHelp() {
    uint8_t page = 0;
    gb.display.persistence = true;
    gb.display.clear();

    while (true) {
        if (gb.update()) {
            if (gb.buttons.pressed(BTN_LEFT)) {
                if (page > 0)
                    --page;
            } else if (gb.buttons.pressed(BTN_RIGHT)) {
                if (page + 1 < NUM_HELP_PAGES)
                    ++page;
            } else if (gb.buttons.pressed(BTN_A) || gb.buttons.pressed(BTN_C)) {
                gb.display.clear();
                gb.display.persistence = false;
                return;
            }
            gb.display.clear();
            drawHelp(page);
        }
    }
}

void UI::showTitle() {
    gameState._players[0]._score = 0;
    gameState._players[1]._score = 0;

start:
    gb.display.persistence = true;
    gb.titleScreen(F(""), title);
    if (RANDOM_SEED)
        randomSeed(RANDOM_SEED);
    else
        gb.pickRandomSeed();
    gb.battery.show = false;
    new_round(&gameState, this);
    readEeprom();

    // If there is a saved game in EEPROM, just skip right to the game.
    /*if (continueGame) {
        writeEeprom(false);
        mode = MODE_PLAYER_MOVE;
        return;
    }*/

    char menuOption;
askAgain:
    menuOption = gb.menu(newGameMenu, 4);
    switch (menuOption) {
    case -1:
        goto start;
    case 3:
        showHelp();
        goto askAgain;
    default:
        _versusMode = menuOption;
        break;
    }
    switch (_versusMode) {
    case Human_L2:
        gameState._players[0]._level = Human;
        gameState._players[1]._level = Level_2;
        break;
    case L2_L1:
        gameState._players[0]._level = Level_2;
        gameState._players[1]._level = Level_1;
        break;
    default:
        gameState._players[0]._level = Human;
        gameState._players[1]._level = Level_1;
        break;
    }
    initial_deal(&gameState, this);
}

void UI::pause() {
askAgain:
    switch (gb.menu(pauseMenu, _mode == MODE_PLAYER_MOVE ? 5 : 4)) {
    case 2:
        // statistics
        displayStatistics();
        goto askAgain;
    case 3:
        // help
        showHelp();
        goto askAgain;
    case 1:
        // Quit the game
        showTitle();
        break;
    case 4:
        // Save for later
        writeEeprom(true);
        showTitle();
        break;
    case 0:
    default:
        // Resume the game
        break;
    }
}

void UI::animateMove(Pile *src, byte srcIdx, Pile *dst, byte dstIdx) {
    Card card = src->removeCardAt(srcIdx);
    card.setFace(dst->faceUp);
    CardAnimation ca;
    ca.x = src->x + dst->getCardPosition(srcIdx) * 11;
    ca.y = src->y;
    ca.destX = dst->x + dst->getCardPosition(dstIdx) * 11;
    ca.destY = dst->y;
    ca.destination = dst;
    ca.card = card;
    _cardAnimations[_cardAnimationCount++] = ca;
}

const uint16_t patternA[] PROGMEM = {0x0045, 0x0118, 0x0000};
const uint16_t patternB[] PROGMEM = {0x0045, 0x0108, 0x0000};

void UI::drawSuitSelector() {
    static const uint8_t X = 19, Y = 17, SPACING = 12;
    for (uint8_t i = 0; i < SuitCount; ++i) {
        uint8_t x = X + i * SPACING;
        gb.display.setColor(BLACK);
        if (i == _selected_suit) {
            gb.display.drawFastHLine(x + 1, Y, 2);
            gb.display.drawFastVLine(x + 10, Y + 1, 3);
            gb.display.drawFastHLine(x + 1, Y + 12, 2);
            gb.display.drawFastVLine(x, Y + 1, 3);

            gb.display.drawFastHLine(x + 8, Y, 2);
            gb.display.drawFastVLine(x + 10, Y + 9, 3);
            gb.display.drawFastHLine(x + 8, Y + 12, 2);
            gb.display.drawFastVLine(x, Y + 9, 3);
        } else {
            gb.display.drawFastHLine(x + 1, Y, 9);
            gb.display.drawFastVLine(x + 10, Y + 1, 11);
            gb.display.drawFastHLine(x + 1, Y + 12, 9);
            gb.display.drawFastVLine(x, Y + 1, 11);
        }
        gb.display.setColor((i == Hearts || i == Diamonds) ? GRAY : BLACK);
        drawSuit(x + 3, Y + 4, i);
    }
}

void UI::drawDeck(Pile *deck, bool showCount) {
    for (int i = 0; i < deck->maxVisibleCards; ++i) {
        if (i + deck->scrollOffset >= deck->_count)
            break;
        if (deck->faceUp) {
            drawCard(
                deck->x + i * 11, deck->y,
                deck->getCard(deck->_count - (i + deck->scrollOffset) - 1));
        } else {
            drawCard(deck->x, deck->y, Card(Undefined, Spades, true));
        }
    }

    if (showCount && deck->_count && !deck->faceUp) {
        gb.display.setColor(WHITE);
        drawNumberRight(deck->_count, deck->x + 8, deck->y + 2);
    }
}

void UI::drawCard(byte x, byte y, Card card) {
    // Fill
    byte fill = WHITE;
    if (card.isFaceDown())
        fill = GRAY;
    gb.display.setColor(fill);
    gb.display.fillRect(x + 1, y + 1, 8, 12);

    // Draw border
    gb.display.setColor(BLACK);
    gb.display.drawFastHLine(x + 1, y, 8);
    gb.display.drawFastHLine(x + 1, y + 13, 8);
    gb.display.drawFastVLine(x, y + 1, 12);
    gb.display.drawFastVLine(x + 9, y + 1, 12);

    if (card.isFaceDown())
        return;

    if (card.isRed())
        gb.display.setColor(GRAY);
    drawSuit(x + 2, y + 2, card.getSuit());
    gb.display.setColor(BLACK);
    drawValue(x + 5, y + 7, card.getValue());
}

void UI::drawSuit(byte x, byte y, Suit suit) {
    switch (suit) {
    case Spades:
        drawSpade(x, y);
        break;
    case Clubs:
        drawClub(x, y);
        break;
    case Hearts:
        drawHeart(x, y);
        break;
    case Diamonds:
        drawDiamond(x, y);
        break;
    }
}

void UI::drawLeftArrow(byte x, byte y) {
    gb.display.drawPixel(x, y + 2);
    gb.display.drawPixel(x + 1, y + 1);
    gb.display.drawPixel(x + 1, y + 3);
    gb.display.drawPixel(x + 2, y);
    gb.display.drawPixel(x + 2, y + 4);
}

void UI::drawRightArrow(byte x, byte y) {
    gb.display.drawPixel(x, y);
    gb.display.drawPixel(x, y + 4);
    gb.display.drawPixel(x + 1, y + 1);
    gb.display.drawPixel(x + 1, y + 3);
    gb.display.drawPixel(x + 2, y + 2);
}

void UI::drawHeart(byte x, byte y) {
    gb.display.drawPixel(x + 1, y);
    gb.display.drawPixel(x + 3, y);
    gb.display.drawFastHLine(x, y + 1, 5);
    gb.display.drawFastHLine(x, y + 2, 5);
    gb.display.drawFastHLine(x + 1, y + 3, 3);
    gb.display.drawPixel(x + 2, y + 4);
}

void UI::drawDiamond(byte x, byte y) {
    gb.display.drawPixel(x + 2, y);
    gb.display.drawFastHLine(x + 1, y + 1, 3);
    gb.display.drawFastHLine(x, y + 2, 5);
    gb.display.drawFastHLine(x + 1, y + 3, 3);
    gb.display.drawPixel(x + 2, y + 4);
}

void UI::drawSpade(byte x, byte y) {
    gb.display.drawPixel(x + 2, y);
    gb.display.drawFastHLine(x + 1, y + 1, 3);
    gb.display.drawFastHLine(x, y + 2, 5);
    gb.display.drawFastHLine(x, y + 3, 5);
    gb.display.drawPixel(x + 2, y + 4);
}

void UI::drawClub(byte x, byte y) {
    gb.display.drawFastHLine(x + 1, y, 3);
    gb.display.drawFastHLine(x + 1, y + 2, 3);
    gb.display.drawFastVLine(x, y + 1, 3);
    gb.display.drawFastVLine(x + 4, y + 1, 3);
    gb.display.drawFastVLine(x + 2, y + 1, 4);
}

void UI::drawValue(byte x, byte y, Value value) {
    switch (value) {
    case Ace:
        drawAce(x, y);
        break;
        /*    case Two:
                drawTwo(x, y);
                break;
            case Three:
                drawThree(x, y);
                break;
            case Four:
                drawFour(x, y);
                break;
            case Five:
                drawFive(x, y);
                break;*/
    case Six:
        drawSix(x, y);
        break;
    case Seven:
        drawSeven(x, y);
        break;
    case Eight:
        drawEight(x, y);
        break;
    case Nine:
        drawNine(x, y);
        break;
    case Ten:
        drawTen(x, y);
        break;
    case Jack:
        drawJack(x, y);
        break;
    case Queen:
        drawQueen(x, y);
        break;
    case King:
        drawKing(x, y);
        break;
    }
}

void UI::drawAce(byte x, byte y) {
    gb.display.drawPixel(x + 1, y);
    gb.display.drawFastVLine(x, y + 1, 4);
    gb.display.drawFastVLine(x + 2, y + 1, 4);
    gb.display.drawPixel(x + 1, y + 2);
}

void UI::drawTwo(byte x, byte y) {
    drawSegmentA(x, y);
    drawSegmentB(x, y);
    drawSegmentG(x, y);
    drawSegmentE(x, y);
    drawSegmentD(x, y);
}

void UI::drawThree(byte x, byte y) {
    drawSegmentA(x, y);
    drawSegmentB(x, y);
    drawSegmentG(x, y);
    drawSegmentC(x, y);
    drawSegmentD(x, y);
}

void UI::drawFour(byte x, byte y) {
    drawSegmentF(x, y);
    drawSegmentG(x, y);
    drawSegmentB(x, y);
    drawSegmentC(x, y);
}

void UI::drawFive(byte x, byte y) {
    drawSegmentA(x, y);
    drawSegmentF(x, y);
    drawSegmentG(x, y);
    drawSegmentC(x, y);
    drawSegmentD(x, y);
}

void UI::drawSix(byte x, byte y) {
    drawFive(x, y);
    drawSegmentE(x, y);
}

void UI::drawSeven(byte x, byte y) {
    drawSegmentA(x, y);
    drawSegmentB(x, y);
    drawSegmentC(x, y);
}

void UI::drawEight(byte x, byte y) {
    drawSix(x, y);
    drawSegmentB(x, y);
}

void UI::drawNine(byte x, byte y) {
    drawFour(x, y);
    drawSegmentA(x, y);
}

void UI::drawTen(byte x, byte y) {
    drawSeven(x, y);
    drawSegmentD(x, y);
    drawSegmentE(x, y);
    drawSegmentF(x, y);
    gb.display.drawFastVLine(x - 2, y, 5);
}

void UI::drawJack(byte x, byte y) {
    drawSegmentB(x, y);
    drawSegmentC(x, y);
    drawSegmentD(x, y);
    gb.display.drawPixel(x, y + 3);
}

void UI::drawQueen(byte x, byte y) {
    drawSegmentA(x, y);
    drawSegmentB(x, y);
    drawSegmentF(x, y);
    gb.display.drawFastHLine(x, y + 3, 3);
    gb.display.drawPixel(x + 1, y + 4);
}

void UI::drawKing(byte x, byte y) {
    drawSegmentF(x, y);
    drawSegmentE(x, y);
    gb.display.drawPixel(x + 1, y + 2);
    gb.display.drawFastVLine(x + 2, y, 2);
    gb.display.drawFastVLine(x + 2, y + 3, 2);
}

void UI::drawCursor() {
    bool flipped;
    byte x, y;
    getCursorDestination(x, y, flipped);

    _cursorX = updatePosition(_cursorX, x);
    _cursorY = updatePosition(_cursorY, y);

    drawCursor(_cursorX, _cursorY, flipped);
}

void UI::getCursorDestination(byte &x, byte &y, bool &flipped) {
    Pile *pile = getActiveLocationPile();

    switch (_activeLocation) {
    case stock:
        x = pile->x - 2;
        y = pile->y + 4;
        flipped = true;
        break;
    case table:
        x = pile->x + 4 * 11;
        y = pile->y + 4;
        flipped = false;
        break;
    case played:
        x = pile->x - 2;
        y = pile->y + 4;
        flipped = true;
        break;
    case hand:
        if (_cardIndex == pile->maxVisibleCards - 1) {
            x = pile->x - 7 + _cardIndex * 11;
            flipped = true;
        } else {
            x = pile->x + 10 + _cardIndex * 11;
            flipped = false;
        }
        y = pile->y + 4;
        break;
    }
}

void UI::startDraw() {
    check_recycle_deck(&gameState, 1);

    _cardAnimationCount = 0;
    for (int i = 0; i < 1; i++)
        animateMove(&gameState._deck, 0,
                    &gameState._players[gameState._cur_player]._hand,
                    gameState._players[gameState._cur_player]._hand._count);
    _dealingCount = _cardAnimationCount;
    _cardAnimationCount = 0;

    _mode = MODE_ANIMATE;
    playSoundA();
}

void UI::startPlayCard(uint8_t idx) {
    gameState._valid_moves._count = 0;

    Pile &p = gameState._players[gameState._cur_player]._hand;

    _cardAnimationCount = 0;
    animateMove(&p, idx, &gameState._played, gameState._played._count);
    _dealingCount = _cardAnimationCount;
    _cardAnimationCount = 0;

    if (p._count - p.scrollOffset >= p.maxVisibleCards) {
    } else if (p.scrollOffset > 0) {
        p.scrollOffset--;
    } else if (_cardIndex == p._count && _cardIndex > 0) {
        _cardIndex--;
    }
    _mode = MODE_ANIMATE;
    playSoundA();
}

void UI::startPass() {
    byte count = gameState._played._count;
    Pile &opponent_p =
        gameState._players[PLAYER_COUNT - 1 - gameState._cur_player]._hand;

    uint8_t draws = 0;
    for (int i = 0; i < count; i++)
        draws += opponent_draws(&gameState._played._items[i]);

    check_recycle_deck(&gameState, draws);

    _cardAnimationCount = 0;
    for (int i = 0; i < count; i++)
        animateMove(&gameState._played, 0, &gameState._table,
                    gameState._table._count + i);
    for (uint8_t i = 0; i < draws; ++i)
        animateMove(&gameState._deck, 0, &opponent_p, opponent_p._count);
    _dealingCount = _cardAnimationCount;
    _cardAnimationCount = 0;

    _mode = MODE_ANIMATE;
    playSoundA();
}

void UI::drawWonGame() {
    /*
    // Bounce the cards from the hands, one at a time.
    if (!gb.display.persistence) {
        gb.display.persistence = true;
        drawBoard();
        initializeCardBounce();
    }

    // Apply gravity
    bounce.yVelocity += 0x0080;
    bounce.x += bounce.xVelocity;
    bounce.y += bounce.yVelocity;
    // If the card is at the bottom of the screen, reverse the y
    // velocity and scale by 80%.
    if (bounce.y + (14 << 8) > LCDHEIGHT << 8) {
        bounce.y = (LCDHEIGHT - 14) << 8;
        bounce.yVelocity = bounce.yVelocity * -4 / 5;
        playSoundB();
    }
    drawCard(bounce.x >> 8, bounce.y >> 8, bounce.card);
    // Check to see if the current card is off the screen.
    if (bounce.x + (10 << 8) < 0 || bounce.x > LCDWIDTH << 8) {
        if (!initializeCardBounce())
            showTitle();
    }
            */
}

void UI::displayStatistics() {
    while (true) {
        if (gb.update()) {
            gb.display.cursorX = 0;
            gb.display.cursorY = 0;
            for (uint8_t i = 0; i < VersusMode::VersusCount; i++) {
                gb.display.print((const __FlashStringHelper *)pgm_read_word(
                    newGameMenu + i));
                gb.display.print(F(": total "));
                gb.display.print(_versusCount[i]);
                gb.display.print(F("\n             won "));
                gb.display.println(_versusWon[i]);
            }
            if (gb.buttons.pressed(BTN_A) || gb.buttons.pressed(BTN_B) ||
                gb.buttons.pressed(BTN_C))
                return;
        }
    }
}

void UI::debug(uint8_t n0, uint8_t n1) {
    drawNumberRight(n0, 83, 33);
    drawNumberRight(n1, 83, 41);
}

bool initializeCardBounce() {
    /*
    // Return false if all the cards are done.
    if (hands[bounceIndex]._count == 0)
        return false;
    // Pick the next card to animate, with a random initial velocity.
    bounce.card = hands[bounceIndex].removeTopCard();
    bounce.x = hands[bounceIndex].x << 8;
    bounce.y = hands[bounceIndex].y << 8;
    bounce.xVelocity = (random(2) ? 1 : -1) * random(0x0100, 0x0200);
    bounce.yVelocity = -1 * random(0x0200);
    bounceIndex = (bounceIndex + 1) % 4;
    */
    return true;
}

Pile *UI::getActiveLocationPile() {
    switch (_activeLocation) {
    case stock:
        return &gameState._deck;
    case table:
        return &gameState._table;
    case hand:
        return &gameState._players[0]._hand;
    case played:
        return &gameState._played;
    }
    return nullptr;
}

byte UI::updatePosition(byte current, byte destination) {
    if (current == destination)
        return current;

    byte delta = (destination - current) / 3;
    if (delta == 0 && ((gb.frameCount % 3) == 0))
        delta = destination > current ? 1 : -1;
    return current + delta;
}

void UI::drawCursor(byte x, byte y, bool flipped) {
    if (flipped) {
        for (int i = 0; i < 4; i++) {
            gb.display.setColor(BLACK);
            gb.display.drawPixel(x + 3 + i, y + i);
            gb.display.drawPixel(x + 3 + i, y + (6 - i));
            gb.display.setColor(WHITE);
            gb.display.drawFastHLine(x + 3, y + i, i);
            gb.display.drawFastHLine(x + 3, y + (6 - i), i);
        }
        gb.display.setColor(BLACK);
        gb.display.drawFastVLine(x + 2, y, 7);
        gb.display.drawFastHLine(x, y + 2, 2);
        gb.display.drawFastHLine(x, y + 4, 2);
        gb.display.drawPixel(x, y + 3);
        gb.display.setColor(WHITE);
        gb.display.drawFastHLine(x + 1, y + 3, 2);
        if (false /*cardIndex != 0*/) {
            Card card = getActiveLocationPile()->getCard(_cardIndex);
            byte extraWidth = card.getValue() == Ten ? 2 : 0;
            gb.display.setColor(BLACK);
            gb.display.drawRect(x - 12 - extraWidth, y - 1, 13 + extraWidth, 9);
            gb.display.setColor(WHITE);
            gb.display.drawPixel(x, y + 3);
            gb.display.fillRect(x - 11 - extraWidth, y, 11 + extraWidth, 7);
            gb.display.setColor(card.isRed() ? GRAY : BLACK);
            drawValue(x - 10, y + 1, card.getValue());
            drawSuit(x - 6, y + 1, card.getSuit());
        }
    } else {
        for (int i = 0; i < 4; i++) {
            gb.display.setColor(BLACK);
            gb.display.drawPixel(x + 3 - i, y + i);
            gb.display.drawPixel(x + 3 - i, y + (6 - i));
            gb.display.setColor(WHITE);
            gb.display.drawFastHLine(x + 4 - i, y + i, i);
            gb.display.drawFastHLine(x + 4 - i, y + (6 - i), i);
        }
        gb.display.setColor(BLACK);
        gb.display.drawFastVLine(x + 4, y, 7);
        gb.display.drawFastHLine(x + 5, y + 2, 2);
        gb.display.drawFastHLine(x + 5, y + 4, 2);
        gb.display.drawPixel(x + 6, y + 3);
        gb.display.setColor(WHITE);
        gb.display.drawFastHLine(x + 4, y + 3, 2);
        if (false /*cardIndex != 0*/) {
            Card card = getActiveLocationPile()->getCard(_cardIndex);
            byte extraWidth = card.getValue() == Ten ? 2 : 0;
            gb.display.setColor(BLACK);
            gb.display.drawRect(x + 6, y - 1, 13 + extraWidth, 9);
            gb.display.setColor(WHITE);
            gb.display.drawPixel(x + 6, y + 3);
            gb.display.fillRect(x + 7, y, 11 + extraWidth, 7);
            gb.display.setColor(card.isRed() ? GRAY : BLACK);
            drawValue(x + 8 + extraWidth, y + 1, card.getValue());
            drawSuit(x + 12 + extraWidth, y + 1, card.getSuit());
        }
    }
}

void UI::drawSegmentA(byte x, byte y) {
    gb.display.drawFastHLine(x, y, 3);
}

void UI::drawSegmentB(byte x, byte y) {
    gb.display.drawFastVLine(x + 2, y, 3);
}

void UI::drawSegmentC(byte x, byte y) {
    gb.display.drawFastVLine(x + 2, y + 2, 3);
}

void UI::drawSegmentD(byte x, byte y) {
    gb.display.drawFastHLine(x, y + 4, 3);
}

void UI::drawSegmentE(byte x, byte y) {
    gb.display.drawFastVLine(x, y + 2, 3);
}

void UI::drawSegmentF(byte x, byte y) {
    gb.display.drawFastVLine(x, y, 3);
}

void UI::drawSegmentG(byte x, byte y) {
    gb.display.drawFastHLine(x, y + 2, 3);
}

void UI::drawAllowedMove(byte x, byte y) {
    if (gameState._cur_player == 0) {
        gb.display.setColor(WHITE);
        gb.display.drawFastVLine(x + 6, y - 1, 4);
        gb.display.drawFastHLine(x + 7, y + 2, 3);
        gb.display.drawPixel(x + 8, y);
        gb.display.setColor(BLACK);
        gb.display.drawRect(x + 7, y - 1, 3, 3);
    }
}

void UI::playSoundA() {
    gb.sound.playPattern(patternA, 0);
}

void UI::playSoundB() {
    gb.sound.playPattern(patternB, 0);
}

void UI::drawNumberRight(uint16_t n, byte x, byte y) {
    byte cur_x = x - 3;
    if (n == 0) {
        gb.display.drawChar(cur_x, y, '0', 1);
        return;
    }
    while (n > 0) {
        gb.display.drawChar(cur_x, y, (n % 10) + '0', 1);
        n = n / 10;
        cur_x -= 4;
    }
}

void UI::readEeprom() {
    if (EEPROM.read(0) != EEPROM_MAGIC_NUMBER)
        return;
    int address = 1;
    for (uint8_t i = 0; i < VersusMode::VersusCount; i++) {
        EEPROM.get(address, _versusCount[i]);
        address += sizeof(_versusCount[i]);
        EEPROM.get(address, _versusWon[i]);
        address += sizeof(_versusWon[i]);
    }
    // Check to see if saved game.
    /*
    if (EEPROM.read(9)) {
        continueGame = true;
        EEPROM.get(10, botLevel);
        int address = 11;
        address += loadPile(address, &gameState._deck);
        address += loadPile(address, &talonDeck);
        for (int i = 0; i < 4; i++)
            address += loadPile(address, &hands[i]);
        for (int i = 0; i < 7; i++)
            address += loadPile(address, &tableau[i]);
    } else {
        continueGame = false;
    }
    */
}

void UI::writeEeprom(bool saveGame) {
    EEPROM.update(0, EEPROM_MAGIC_NUMBER);
    int address = 1;
    for (uint8_t i = 0; i < VersusMode::VersusCount; i++) {
        EEPROM.put(address, _versusCount[i]);
        address += sizeof(_versusCount[i]);
        EEPROM.put(address, _versusWon[i]);
        address += sizeof(_versusWon[i]);
    }
    /*
    EEPROM.update(9, saveGame);
    if (saveGame) {
        EEPROM.put(10, botLevel);
        int address = 11;
        address += savePile(address, &gameState._deck);
        address += savePile(address, &talonDeck);
        for (int i = 0; i < 4; i++)
            address += savePile(address, &hands[i]);
        for (int i = 0; i < 7; i++)
            address += savePile(address, &tableau[i]);
    }
    */
}

int UI::savePile(int address, Pile *pile) {
    EEPROM.put(address, pile->_count);
    for (int i = 0; i < pile->getMaxCards(); i++) {
        if (pile->_count > i) {
            EEPROM.put(address + i + 1, pile->getCard(pile->_count - i - 1));
        }
    }
    return 1 + pile->getMaxCards();
}

int UI::loadPile(int address, Pile *pile) {
    pile->empty();
    byte count = EEPROM.read(address);
    for (byte i = 0; i < count; i++) {
        Card card;
        EEPROM.get(address + i + 1, card);
        pile->addCard(card);
    }
    return 1 + pile->getMaxCards();
}
