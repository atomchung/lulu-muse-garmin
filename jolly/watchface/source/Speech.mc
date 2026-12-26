// Written by speech.py. Do not edit.
// The bubble, from which every size of it is cut, its tail with TAIL_IN of it still bubble, the two buttons and the pill.
enum {SAY_SHEET,SAY_TAIL,SAY_YES,SAY_NO,SAY_PILL}
const SHEET_WIDE=350,SHEET_HIGH=124,CORNER=34,TAIL_WIDE=46,TAIL_IN=12,TAIL_HIGH=30,KEY_WIDE=108,KEY_HIGH=98,PILL_WIDE=236,PILL_HIGH=42;
function speechPictures(){var d=Rez.Drawables;return [d.Say_sheet,d.Say_tail,d.Say_yes,d.Say_no,d.Say_pill];}
