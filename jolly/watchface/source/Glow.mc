// Written by glow.py. Do not edit.
// The digits as a lamp, one row for each color: warming up, lit, what the table shows of it, and its light on Jolly.
enum {G_HALF,G_LIT,G_POOL,G_SHINE}
const SHINE=180;
function glowPictures(lamp){var d=Rez.Drawables;return [[d.Halfa,d.Lita,d.Poola,d.Shinea],[d.Halfc,d.Litc,d.Poolc,d.Shinec]][lamp];}
