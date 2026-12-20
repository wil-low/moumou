#ifndef MOUMOU_PROGMEM_H
#define MOUMOU_PROGMEM_H

#include <stdint.h>

// Help text and page tables live in flash. Keep mutable UI state in UI.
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

#endif // MOUMOU_PROGMEM_H
