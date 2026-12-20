#ifndef MOUMOU_PROGMEM_H
#define MOUMOU_PROGMEM_H

#include <stdint.h>

// Read-only UI data lives in flash. Keep mutable UI state in UI.
#if defined(__AVR__)
#include <avr/pgmspace.h>
#else
#ifndef PROGMEM
#define PROGMEM
#endif
#ifndef pgm_read_byte
#define pgm_read_byte(addr) (*(const uint8_t *)(addr))
#endif
#ifndef pgm_read_word
#define pgm_read_word(addr) (*(const uint16_t *)(addr))
#endif
#endif

struct HelpPage {
    const char *title;
    const char *text;
};

// Each body has at most five lines and each line is at most 20 characters,
// leaving a little breathing room on the 84-pixel display.
const char helpTitles[][12] PROGMEM = {"ABOUT",  "GOAL",    "TURN",
                                       "SIX",    "EFFECTS", "JACK",
                                       "MOUMOU", "SCORING", "CONTROLS"};

const char helpAbout[] PROGMEM = "Moumou\n"
                                 "36 cards, 2 players\n"
                                 "5 cards each.\n"
                                 "Last 4 table cards\n"
                                 "are visible.";

const char helpGoal[] PROGMEM = "Empty your hand\n"
                                "or trigger Moumou\n"
                                "to end the round.\n"
                                "Then score hands.";

const char helpTurn[] PROGMEM = "Match rank or suit.\n"
                                "Jacks always play.\n"
                                "Play same-rank sets.\n"
                                "Draw till playable.";

const char helpSix[] PROGMEM = "6 follows any card.\n"
                               "Cover with 6, same\n"
                               "suit, or any Jack.\n"
                               "Draw until covered.";

const char helpEffects[] PROGMEM = "7: opponent draws 1.\n"
                                   "8: draws 2 + skips.\n"
                                   "Ace: opponent skips.\n"
                                   "Kc: draws 5 + skips.\n"
                                   "7,8 draws add up.";

const char helpJack[] PROGMEM = "Jack: demand a suit.\n"
                                "Match suit or play J\n"
                                "If not, draw 1 card.\n"
                                "Then skip if stuck.\n"
                                "Several Js: one suit";

const char helpMoumou[] PROGMEM = "Last 4 table cards\n"
                                  "all same rank?\n"
                                  "Moumou! Round ends.\n"
                                  "Score both hands.";

const char helpScoring[] PROGMEM = "J = 20, A = 15\n"
                                   "Q,K = 10, Others = 0\n"
                                   "Scores add per round\n"
                                   "Over limit: you lose";

const char helpControls[] PROGMEM = "Arrows: move cursor\n"
                                    "\25  play / confirm \n"
                                    " \27 pause menu     \n"
                                    "\26  cancel in menus\n";

const HelpPage helpPages[] PROGMEM = {
    {helpTitles[0], helpAbout},    {helpTitles[1], helpGoal},
    {helpTitles[2], helpTurn},     {helpTitles[3], helpSix},
    {helpTitles[4], helpEffects},  {helpTitles[5], helpJack},
    {helpTitles[6], helpMoumou},   {helpTitles[7], helpScoring},
    {helpTitles[8], helpControls},
};

#define NUM_HELP_PAGES (sizeof(helpPages) / sizeof(helpPages[0]))

const char helpFooter[] PROGMEM = "\25 back";

// Menu and round-over strings.
const char option0[] PROGMEM = "You vs L1";
const char option1[] PROGMEM = "You vs L2";
const char option2[] PROGMEM = "L2  vs L1";
const char statisticsOption[] PROGMEM = "Statistics";
const char helpOption[] PROGMEM = "Help";
const char *const newGameMenu[] PROGMEM = {option0, option1, option2,
                                           helpOption};

const char resumeOption[] PROGMEM = "Resume";
const char saveOption[] PROGMEM = "Save for later";
const char quitOption[] PROGMEM = "Quit";
const char *const pauseMenu[] PROGMEM = {resumeOption, statisticsOption,
                                         helpOption, quitOption, saveOption};

const char round_complete[] PROGMEM = "ROUND COMPLETE:";
const char empty_hand[] PROGMEM = "EMPTY HAND";
const char moumou[] PROGMEM = "MOUMOU";

const uint8_t title[] PROGMEM = {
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

const uint16_t patternA[] PROGMEM = {0x0045, 0x0118, 0x0000};
const uint16_t patternB[] PROGMEM = {0x0045, 0x0108, 0x0000};

#endif // MOUMOU_PROGMEM_H
