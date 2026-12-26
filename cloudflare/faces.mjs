export const faces={
 "lulu": {
  "ref": "lulu-main",
  "face": {
   "target": "Lulu",
   "ref": "lulu-main",
   "label": "水豚嚕嚕",
   "moods": true,
   "text": 20,
   "choice": 3,
   "replies": true,
   "more": 90,
   "hold": 8,
   "actions": {
    "sit": "Sits and dozes, blinks, tilts its head and sways. The everyday pose.",
    "walk": "Takes small steady steps, then sits down again.",
    "dislike": "Gives an unimpressed look.",
    "happy": "Bounces with a delighted smile.",
    "cool": "Strikes a cheeky, confident pose.",
    "stomp": "Stamps in frustration.",
    "wave": "Waves a friendly hello.",
    "sad": "Droops with a hurt expression.",
    "sleep": "Settles down for a nap and gets up again."
   },
   "gestures": {
    "greet": {
     "action": "wave"
    },
    "tease": {
     "action": "cool"
    },
    "celebrate": {
     "action": "happy"
    },
    "relax": {
     "action": "sit"
    },
    "leave": {
     "action": "walk"
    }
   }
  }
 },
 "jolly": {
  "ref": "musewrist-main",
  "face": {
   "target": "Jolly",
   "ref": "musewrist-main",
   "label": "Jolly",
   "moods": true,
   "text": 20,
   "choice": 3,
   "textWidthPx": 324,
   "choiceWidthPx": 76,
   "replies": true,
   "more": 90,
   "hold": 8,
   "actions": {
    "stay": "Goes on with what it is doing.",
    "wave": "Waves hello, once.",
    "cheer": "Jumps for joy with both arms up, once.",
    "peekaboo": "Hides its face behind its hands and peeks out, once.",
    "startle": "Throws its hands to its mouth in surprise, once.",
    "stretch": "Stretches both arms up with a yawn, once.",
    "stomp": "Stamps its foot with its hands on its hips, once.",
    "coffee": "Holds a mug of coffee in both hands and sips.",
    "read": "Reads a book and turns a page now and then.",
    "work": "Types on a laptop with headphones on.",
    "music": "Dances on the spot to music in its headphones.",
    "cool": "Wears sunglasses, hands on its hips, and pulls them down to look at you.",
    "suitcase": "Hugs its suitcase, ready for a trip.",
    "daydream": "Rests its chin on its hands and daydreams.",
    "nap": "Sleeps with its head on its arms.",
    "sway": "Sways gently from side to side.",
    "think": "Holds a hand to its chin and thinks.",
    "curious": "Tilts its head and looks at you.",
    "pout": "Puts its hands on its hips and pouts.",
    "gloomy": "Hangs its head and shoulders."
   },
   "expressions": [
    "grumpy",
    "surprised",
    "smile",
    "wink",
    "laugh",
    "sleepy",
    "eyeroll",
    "deadpan",
    "raise_brow",
    "suppress_laugh",
    "resigned"
   ],
   "gestures": {
    "greet": {
     "action": "wave",
     "expression": "laugh"
    },
    "tease": {
     "action": "peekaboo",
     "expression": "wink"
    },
    "celebrate": {
     "action": "cheer",
     "expression": "laugh"
    },
    "relax": {
     "action": "coffee",
     "expression": "smile"
    },
    "leave": {
     "action": "suitcase",
     "expression": "smile"
    }
   }
  }
 }
}
