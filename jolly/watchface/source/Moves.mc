// Written by towatch.py from the clips of the 3D model. Do not edit.
const K_STAND=0;
const K_LEAN=1;
const K_LEANLOOK=2;
const K_CHIN=3;
const K_FLOP=4;
const K_TAP=5;
const K_SWAY=6;
const K_LOOK=7;
const K_UP=8;
const K_DOWN=9;
const K_TILT=10;
const K_TURN=11;
const K_BACK=12;
const K_WALK=13;
const K_CART=14;
const K_WAVE=15;
const K_CHEER=16;
const K_GASP=17;
const K_COVER=18;
const K_STRETCH=19;
const K_SCRATCH=20;
const K_RUB=21;
const K_THINK=22;
const K_HIPS=23;
const K_STOMP=24;
const K_SAD=25;
const K_TYPE=26;
const K_SIP=27;
const K_HUG=28;
const K_READ=29;
const K_COOL=30;
const K_GROOVE=31;
const K_COME=32;
const K_GO=33;
const K_FAR=34;
const K_NEAR=35;
// For each movement: its first picture facing right and left, how many it has, how many lead into it, and
// which movement those start from.
const M_RIGHT=[0,3,6,8,11,14,17,19,22,24,26,28,31,35,47,59,65,70,74,78,84,88,92,94,97,100,105,110,116,119,124,128,134,148,160,164];
const M_LEFT=[0,3,167,8,11,169,172,174,22,24,177,179,182,186,198,59,65,70,74,78,84,88,92,94,97,100,105,110,116,119,124,128,134,148,160,164];
const M_COUNT=[3,3,2,3,3,3,2,3,2,2,2,3,4,12,12,6,5,4,4,6,4,4,2,3,3,5,5,6,3,5,4,6,14,12,4,3];
const M_WAY=[0,2,2,2,2,0,2,3,2,2,2,3,4,0,0,1,1,2,1,1,1,1,2,2,0,3,0,0,0,0,0,0,0,0,0,0];
const M_FROM=[-1,0,1,1,1,1,0,0,0,0,0,0,11,11,11,0,0,0,0,0,0,0,0,0,23,0,1,0,0,0,0,0,0,0,0,-1];
const M_FLIP=[false,false,true,false,false,true,true,true,false,false,true,true,true,true,true,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false];
// The digits 0 to 9 and the colon in one picture: where in it, how wide and how high. MIRROR is another picture, of
// what the table shows of them.
const D_LEFT=[10,84,139,216,292,370,444,520,597,671,744];
const D_WIDE=[64,45,67,66,68,64,66,67,64,63,30];
const D_HIGH=[110,108,109,110,108,109,110,108,110,110,86];
const MIRROR=27;
const MIRROR_LEFT=[2,76,131,208,284,362,436,512,589,663,736];
const SPREAD=4;
const RAISED=7;
const FLOOR=362;
const TABLE=366;
const CLOSE_FLOOR=462;
// The left and the right mitten over the edge of the digits, from the spot where Jolly stands.
const GRIP_AT=[[-82,-128],[38,-128]];
const PART=24;
function placeTables(){return [Rez.JsonData.P0,Rez.JsonData.P1,Rez.JsonData.P2,Rez.JsonData.P3,Rez.JsonData.P4,Rez.JsonData.P5,Rez.JsonData.P6,Rez.JsonData.P7,Rez.JsonData.P8];}
enum {L_BIG,L_MIRROR}
function signPictures(){var d=Rez.Drawables;return [d.T_big,d.T_mirror];}
function gripPictures(){var d=Rez.Drawables;return [d.Grip0,d.Grip1];}
// PART pictures of the movements, as in the tables.
function movePictures(part){
    var d=Rez.Drawables;
    if(part==0){return [d.M0,d.M1,d.M2,d.M3,d.M4,d.M5,d.M6,d.M7,d.M8,d.M9,d.M10,d.M11,d.M12,d.M13,d.M14,d.M15,d.M16,d.M17,d.M18,d.M19,d.M20,d.M21,d.M22,d.M23];}
    if(part==1){return [d.M24,d.M25,d.M26,d.M27,d.M28,d.M29,d.M30,d.M31,d.M32,d.M33,d.M34,d.M35,d.M36,d.M37,d.M38,d.M39,d.M40,d.M41,d.M42,d.M43,d.M44,d.M45,d.M46,d.M47];}
    if(part==2){return [d.M48,d.M49,d.M50,d.M51,d.M52,d.M53,d.M54,d.M55,d.M56,d.M57,d.M58,d.M59,d.M60,d.M61,d.M62,d.M63,d.M64,d.M65,d.M66,d.M67,d.M68,d.M69,d.M70,d.M71];}
    if(part==3){return [d.M72,d.M73,d.M74,d.M75,d.M76,d.M77,d.M78,d.M79,d.M80,d.M81,d.M82,d.M83,d.M84,d.M85,d.M86,d.M87,d.M88,d.M89,d.M90,d.M91,d.M92,d.M93,d.M94,d.M95];}
    if(part==4){return [d.M96,d.M97,d.M98,d.M99,d.M100,d.M101,d.M102,d.M103,d.M104,d.M105,d.M106,d.M107,d.M108,d.M109,d.M110,d.M111,d.M112,d.M113,d.M114,d.M115,d.M116,d.M117,d.M118,d.M119];}
    if(part==5){return [d.M120,d.M121,d.M122,d.M123,d.M124,d.M125,d.M126,d.M127,d.M128,d.M129,d.M130,d.M131,d.M132,d.M133,d.M134,d.M135,d.M136,d.M137,d.M138,d.M139,d.M140,d.M141,d.M142,d.M143];}
    if(part==6){return [d.M144,d.M145,d.M146,d.M147,d.M148,d.M149,d.M150,d.M151,d.M152,d.M153,d.M154,d.M155,d.M156,d.M157,d.M158,d.M159,d.M160,d.M161,d.M162,d.M163,d.M164,d.M165,d.M166,d.M167];}
    if(part==7){return [d.M168,d.M169,d.M170,d.M171,d.M172,d.M173,d.M174,d.M175,d.M176,d.M177,d.M178,d.M179,d.M180,d.M181,d.M182,d.M183,d.M184,d.M185,d.M186,d.M187,d.M188,d.M189,d.M190,d.M191];}
    return [d.M192,d.M193,d.M194,d.M195,d.M196,d.M197,d.M198,d.M199,d.M200,d.M201,d.M202,d.M203,d.M204,d.M205,d.M206,d.M207,d.M208,d.M209];
}
