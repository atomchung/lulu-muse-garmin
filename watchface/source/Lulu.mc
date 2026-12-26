import Toybox.Application;
import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Timer;
import Toybox.WatchUi;

(:background)
class LuluApp extends Application.AppBase {
    var face;
    function initialize(){AppBase.initialize();}
    function getServiceDelegate(){return [new Sync()];}
    (:typecheck(disableBackgroundCheck))
    function getInitialView(){
        // Installed over USB, the face has no settings page on the phone. A watch keeps the values of an
        // earlier version, so set them once.
        if(readKey("luluSettings")==null){
            Application.Properties.setValue("winkSync",true);
            Application.Properties.setValue("winkGreet",true);
            dropKey("luluOnlineV1");saveKey("luluSettings",1);
        }
        face=new LuluFace();
        return [face,new LuluKeys(face)];
    }
    (:typecheck(disableBackgroundCheck))
    function onSettingsChanged() as Void {
        if(face!=null){face.applySettings();WatchUi.requestUpdate();}
    }
    (:typecheck(disableBackgroundCheck))
    function onBackgroundData(data){
        if(face!=null){face.receive(data);WatchUi.requestUpdate();}
    }
}
class LuluKeys extends WatchUi.WatchFaceDelegate {
    var face;
    function initialize(v){WatchFaceDelegate.initialize();face=v;}
    function onPress(e as WatchUi.ClickEvent) as Boolean {
        var xy=e.getCoordinates();
        return face.press(xy[0],xy[1]);
    }
}
// The names Muse uses, in the order of the pictures in LuluFace.
class LuluMood extends WristPlan {
    var action=null;
    function resolve(expression,name){action=name;}
    function holds(){
        var given=plan["hold"];
        if(!(given instanceof Array) || given.size()==0){return null;}
        var out=[];
        for(var i=0;i<given.size();i++){out.add(actionIndex(given[i]["action"]));}
        return out;
    }
}
const ACTIONS=["walk","sit","dislike","happy","cool","stomp","wave","sad","sleep"];
const SIT=1;
function actionIndex(name){
    for(var i=0;i<ACTIONS.size();i++){if(ACTIONS[i].equals(name)){return i;}}
    return SIT;
}

// Lulu sits and dozes. A raise wakes it, with a fresh first pose, and from then on it blinks, tilts its head and
// sways. Everything else is a performance that plays once and ends in the seat. The rules of talking,
// pairing and sleeping are in WristController.
class LuluFace extends WristController {
    function initialize(){
        WristController.initialize();lit=false;
        // Compatible next poses in wakePaths order. LuluWake owns recency and cooldowns.
        wakePicker.continueWith([
        [1,8,10,12,21,22],
        [2,5,6,13,21],
        [5,6,7,13,24],
        [0,4,9,12,22],
        [3,9,20],
        [1,2,6,14,17,18],
        [2,7,11,13,14,15,16,17,19,23],
        [6,11,13,16,19],
        [10,6,9,15,20],
        [8,10,15,20],
        [6,7,11,14,23],
        [0,1,3,12,21,22],
        [0,1,3,21,22],
        [5,6,14,15,18,24],
        [6,10,12,13,17,23],
        [8,9,10,20],
        [7,6,19,23],
        [5,6,13,18],
        [5,6,14,24],
        [11,16,23,6],
        [0,1,3,21,22],
        [0,3,12,22],
        [1,3,12,21],
        [6,7,16,19,20],
        [5,13,14,18]
    ]);
        Math.srand(Time.now().value() ^ System.getTimer());
    }

    // ---- What the shared rules ask ----

    function zone(x,y){return y<150?:header:(:character);}
    function hitChoice(x,y){
        if(y<204 || y>410){return -1;}
        return x>=150 && x<=304?-2:(x<227?0:1);
    }
    function hitMore(x,y){return y>=85 && y<209;}
    function hitWords(x,y){return (x-227).abs()<=wordsHalf+24 && y>=125 && y<215;}
    function newPerformance(){return new LuluMood();}
    // The news may come in the dark. Then Lulu wakes up happy.
    var joy=false;
    var returnToLife=false;
    function awake(){returnToLife=false;if(joy){joy=false;play(3);}else{wakeAnimation();}}
    function asleep(){
        ticker.stop();
        path=null;
    }
    // Beside a message or a waiting line there is only room to lean.
    function react(free){
        returnToLife=true;
        if(!free){seated(pick(2,-1)==0?leanA:leanB,3);return;}
        var next=nextHold(null);
        if(next==null){lastPet=pick(ownHolds.size(),lastPet);next=ownHolds[lastPet];}
        play(next);
    }
    function onChosen(index){
        var g=selectedGesture();
        if(g==null){seated(index==0?leanA:leanB,3);return;}
        var moves={"greet"=>6,"tease"=>4,"celebrate"=>3,"relax"=>SIT,"leave"=>0};
        play(moves[g]);
    }
    function finishLine(x){takeLine();seated(blink,0);}
    function onMoment(moment){if(moment==:welcome){if(moving){play(3);}else{joy=true;}}}
    function presentCue(item){
        returnToLife=true;
        var action=actionIndex(item["action"]);
        if(action==SIT){seated(look,2);}else{play(action);}
    }

    // ---- Moving ----

    // Everything it can do, picture after picture: where each action starts, how many pictures it has and
    // how long each stays, in ms.
    var starts=[0,14,43,54,69,84,100,116,127],lengths=[14,29,11,15,15,16,16,11,21];
    var frames=[
        Rez.Drawables.P9,Rez.Drawables.P11,Rez.Drawables.P13,Rez.Drawables.P15,Rez.Drawables.P17,
        Rez.Drawables.P19,Rez.Drawables.P21,Rez.Drawables.P23,Rez.Drawables.P25,Rez.Drawables.P0,
        Rez.Drawables.P2,Rez.Drawables.P4,Rez.Drawables.P6,Rez.Drawables.P8,Rez.Drawables.S0,Rez.Drawables.S9,
        Rez.Drawables.S15,Rez.Drawables.S21,Rez.Drawables.S25,Rez.Drawables.S28,Rez.Drawables.S31,
        Rez.Drawables.S34,Rez.Drawables.S37,Rez.Drawables.S41,Rez.Drawables.S46,Rez.Drawables.S52,
        Rez.Drawables.S60,Rez.Drawables.S66,Rez.Drawables.S67,Rez.Drawables.S69,Rez.Drawables.S71,
        Rez.Drawables.S52,Rez.Drawables.S46,Rez.Drawables.S41,Rez.Drawables.S37,Rez.Drawables.S34,
        Rez.Drawables.S31,Rez.Drawables.S28,Rez.Drawables.S25,Rez.Drawables.S21,Rez.Drawables.S15,
        Rez.Drawables.S9,Rez.Drawables.S0,Rez.Drawables.E0,Rez.Drawables.E7,Rez.Drawables.E12,Rez.Drawables.E16,
        Rez.Drawables.E23,Rez.Drawables.E37,Rez.Drawables.E49,Rez.Drawables.E54,Rez.Drawables.E59,
        Rez.Drawables.E65,Rez.Drawables.E71,Rez.Drawables.J0,Rez.Drawables.J8,Rez.Drawables.J13,
        Rez.Drawables.J17,Rez.Drawables.J21,Rez.Drawables.J26,Rez.Drawables.J31,Rez.Drawables.J36,
        Rez.Drawables.J41,Rez.Drawables.J46,Rez.Drawables.J51,Rez.Drawables.J56,Rez.Drawables.J61,
        Rez.Drawables.J66,Rez.Drawables.J71,Rez.Drawables.C0,Rez.Drawables.C9,Rez.Drawables.C13,
        Rez.Drawables.C17,Rez.Drawables.C20,Rez.Drawables.C23,Rez.Drawables.C26,Rez.Drawables.C30,
        Rez.Drawables.C39,Rez.Drawables.C49,Rez.Drawables.C54,Rez.Drawables.C57,Rez.Drawables.C61,
        Rez.Drawables.C66,Rez.Drawables.C71,Rez.Drawables.A0,Rez.Drawables.A8,Rez.Drawables.A15,
        Rez.Drawables.A19,Rez.Drawables.A25,Rez.Drawables.A30,Rez.Drawables.A33,Rez.Drawables.A36,
        Rez.Drawables.A39,Rez.Drawables.A42,Rez.Drawables.A45,Rez.Drawables.A48,Rez.Drawables.A51,
        Rez.Drawables.A54,Rez.Drawables.A58,Rez.Drawables.A64,Rez.Drawables.W0,Rez.Drawables.W12,
        Rez.Drawables.W18,Rez.Drawables.W22,Rez.Drawables.W26,Rez.Drawables.W30,Rez.Drawables.W34,
        Rez.Drawables.W38,Rez.Drawables.W42,Rez.Drawables.W46,Rez.Drawables.W49,Rez.Drawables.W52,
        Rez.Drawables.W55,Rez.Drawables.W58,Rez.Drawables.W61,Rez.Drawables.W66,Rez.Drawables.H0,
        Rez.Drawables.H10,Rez.Drawables.H16,Rez.Drawables.H22,Rez.Drawables.H29,Rez.Drawables.H42,
        Rez.Drawables.H49,Rez.Drawables.H56,Rez.Drawables.H62,Rez.Drawables.H66,Rez.Drawables.H71,
        Rez.Drawables.N0,Rez.Drawables.N7,Rez.Drawables.N12,Rez.Drawables.N18,Rez.Drawables.Waken25,
        Rez.Drawables.Waken32,Rez.Drawables.Waken37,Rez.Drawables.Waken43,Rez.Drawables.N55,Rez.Drawables.N63,
        Rez.Drawables.Waken71,Rez.Drawables.N63,Rez.Drawables.N55,Rez.Drawables.Waken43,Rez.Drawables.Waken37,
        Rez.Drawables.Waken32,Rez.Drawables.Waken25,Rez.Drawables.N18,Rez.Drawables.N12,Rez.Drawables.N7,
        Rez.Drawables.N0
    ];
    var delays=[
        85,85,85,85,85,85,85,85,85,85,85,85,85,85,150,150,200,150,125,125,125,125,125,150,200,300,300,65,85,80,
        1100,90,90,90,90,90,90,90,90,90,90,90,90,292,208,167,292,583,500,208,208,250,250,140,333,208,167,167,
        208,208,208,208,208,208,208,208,208,208,160,375,167,167,125,125,125,167,375,417,208,125,167,208,208,160,
        333,292,167,250,208,125,125,125,125,125,125,125,125,167,250,160,500,250,167,167,167,167,167,167,167,125,
        125,125,125,125,208,160,417,250,250,292,542,292,292,250,167,208,160,292,208,250,292,292,167,250,542,333,
        333,1800,115,115,115,115,115,115,115,115,115,115
    ];
    // The seat, from asleep (0) to upright (5), and small moves from there.
    var wakeIds=[
        Rez.Drawables.Waken71,Rez.Drawables.Waken43,Rez.Drawables.Waken37,Rez.Drawables.Waken34,
        Rez.Drawables.Waken32,Rez.Drawables.Waken25,Rez.Drawables.Wakec7,Rez.Drawables.Wakec10,
        Rez.Drawables.Wakec12,Rez.Drawables.Wakec14,Rez.Drawables.Wakec17,Rez.Drawables.Wakec21,
        Rez.Drawables.Wakec27,Rez.Drawables.Wakec31,Rez.Drawables.Wakec39,Rez.Drawables.Wakec43,
        Rez.Drawables.K25,Rez.Drawables.K32,Rez.Drawables.K45,Rez.Drawables.K53,Rez.Drawables.K58,
        Rez.Drawables.Life1,
        Rez.Drawables.Life2,
        Rez.Drawables.Life3,
        Rez.Drawables.Life4,
        Rez.Drawables.Life5,
        Rez.Drawables.Life6,
        Rez.Drawables.Life7,
        Rez.Drawables.Life8,
        Rez.Drawables.Life9,
        Rez.Drawables.Life10,
        Rez.Drawables.Life11,
        Rez.Drawables.Life12,
        Rez.Drawables.Life13,
        Rez.Drawables.Life14,
        Rez.Drawables.Life15,
        Rez.Drawables.Life16,
        Rez.Drawables.Life17,
        Rez.Drawables.Life18,
        Rez.Drawables.Life19,
        Rez.Drawables.Life20,
        Rez.Drawables.Life21,
        Rez.Drawables.Life22,
        Rez.Drawables.Life23,
        Rez.Drawables.Life24,
        Rez.Drawables.Life25,
        Rez.Drawables.Life26,
        Rez.Drawables.Life27,
        Rez.Drawables.Life28,
        Rez.Drawables.Life29,
        Rez.Drawables.Life30,
        Rez.Drawables.Life31,
        Rez.Drawables.Life32,
        Rez.Drawables.Life33,
        Rez.Drawables.Life34,
        Rez.Drawables.Life35,
        Rez.Drawables.Life36,
        Rez.Drawables.Life37,
        Rez.Drawables.Life38,
        Rez.Drawables.Life39,
        Rez.Drawables.Life40,
        Rez.Drawables.Life41,
        Rez.Drawables.Life42,
        Rez.Drawables.Life43,
        Rez.Drawables.Life44,
        Rez.Drawables.Life45,
        Rez.Drawables.Life46,
        Rez.Drawables.Life47,
        Rez.Drawables.Life48,
        Rez.Drawables.Bridge1,
        Rez.Drawables.Bridge2,
        Rez.Drawables.Bridge3,
        Rez.Drawables.Bridge4,
        Rez.Drawables.Bridge5,
        Rez.Drawables.Bridge6,
        Rez.Drawables.Bridge7,
        Rez.Drawables.Bridge8,
        Rez.Drawables.Bridge9,
        Rez.Drawables.Fresh78,
        Rez.Drawables.Fresh79,
        Rez.Drawables.Fresh80,
        Rez.Drawables.Fresh81,
        Rez.Drawables.Fresh82,
        Rez.Drawables.Fresh83,
        Rez.Drawables.Fresh84,
        Rez.Drawables.Fresh85,
        Rez.Drawables.Fresh86,
        Rez.Drawables.Fresh87,
        Rez.Drawables.Fresh88,
        Rez.Drawables.Fresh89,
        Rez.Drawables.Fresh90,
        Rez.Drawables.Fresh91,
        Rez.Drawables.Fresh92,
        Rez.Drawables.Fresh93,
        Rez.Drawables.Fresh94,
        Rez.Drawables.Fresh95,
        Rez.Drawables.Fresh96,
        Rez.Drawables.Fresh97,
        Rez.Drawables.Fresh98,
        Rez.Drawables.Fresh99,
        Rez.Drawables.Fresh100,
        Rez.Drawables.Fresh101,
        Rez.Drawables.Fresh102,
        Rez.Drawables.Fresh103,
        Rez.Drawables.Fresh104,
        Rez.Drawables.Fresh105,
        Rez.Drawables.Fresh106,
        Rez.Drawables.Fresh107,
        Rez.Drawables.Fresh108,
        Rez.Drawables.Fresh109,
        Rez.Drawables.Fresh110,
        Rez.Drawables.Fresh111,
        Rez.Drawables.Fresh112,
        Rez.Drawables.Fresh113,
        Rez.Drawables.Fresh114,
        Rez.Drawables.Fresh115,
        Rez.Drawables.Fresh116,
        Rez.Drawables.Fresh117,
        Rez.Drawables.Fresh118,
        Rez.Drawables.Fresh119,
        Rez.Drawables.Fresh120,
        Rez.Drawables.Fresh121,
        Rez.Drawables.Fresh122,
        Rez.Drawables.Fresh123,
        Rez.Drawables.Fresh124,
        Rez.Drawables.Fresh125,
        Rez.Drawables.Fresh126,
        Rez.Drawables.Fresh127,
        Rez.Drawables.Fresh128,
        Rez.Drawables.Fresh129,
        Rez.Drawables.Fresh130,
        Rez.Drawables.Fresh131,
        Rez.Drawables.Fresh132,
        Rez.Drawables.Fresh133,
        Rez.Drawables.Fresh134,
        Rez.Drawables.Fresh135,
        Rez.Drawables.Fresh136,
        Rez.Drawables.Fresh137,
        Rez.Drawables.Fresh138,
        Rez.Drawables.Fresh139,
        Rez.Drawables.Fresh140,
        Rez.Drawables.Fresh141,
        Rez.Drawables.Fresh142,
        Rez.Drawables.Fresh143,
        Rez.Drawables.Fresh144,
        Rez.Drawables.Fresh145,
        Rez.Drawables.Fresh146,
        Rez.Drawables.Fresh147,
        Rez.Drawables.Fresh148,
        Rez.Drawables.Fresh149,
        Rez.Drawables.Fresh150,
        Rez.Drawables.Fresh151,
        Rez.Drawables.Fresh152,
        Rez.Drawables.Fresh153,
        Rez.Drawables.Fresh154,
        Rez.Drawables.Fresh155,
        Rez.Drawables.Fresh156,
        Rez.Drawables.Fresh157,
        Rez.Drawables.Fresh158,
        Rez.Drawables.Fresh159,
        Rez.Drawables.Fresh160,
        Rez.Drawables.Fresh161,
        Rez.Drawables.Fresh162,
        Rez.Drawables.Fresh163,
        Rez.Drawables.Fresh164,
        Rez.Drawables.Fresh165,
        Rez.Drawables.Fresh166,
        Rez.Drawables.Fresh167,
        Rez.Drawables.Fresh168,
        Rez.Drawables.Fresh169,
        Rez.Drawables.Fresh170,
        Rez.Drawables.Fresh171,
        Rez.Drawables.Fresh172,
        Rez.Drawables.Fresh173,
        Rez.Drawables.Fresh174,
        Rez.Drawables.Fresh175,
        Rez.Drawables.Fresh176,
        Rez.Drawables.Fresh177,
        Rez.Drawables.Fresh178,
        Rez.Drawables.Fresh179,
        Rez.Drawables.Fresh180,
        Rez.Drawables.Fresh181,
        Rez.Drawables.Fresh182,
        Rez.Drawables.Fresh183,
        Rez.Drawables.Fresh184,
        Rez.Drawables.Fresh185,
        Rez.Drawables.Fresh186,
        Rez.Drawables.Fresh187,
        Rez.Drawables.Fresh188,
        Rez.Drawables.Fresh189,
        Rez.Drawables.Fresh190,
        Rez.Drawables.Fresh191,
        Rez.Drawables.Fresh192,
        Rez.Drawables.Fresh193,
        Rez.Drawables.Fresh194,
        Rez.Drawables.Fresh195,
        Rez.Drawables.Fresh196,
        Rez.Drawables.Fresh197,
        Rez.Drawables.Fresh198,
        Rez.Drawables.Fresh199,
        Rez.Drawables.Fresh200,
        Rez.Drawables.Fresh201,
        Rez.Drawables.Fresh202,
        Rez.Drawables.Fresh203
    ];
    var wakePicker=new LuluWake();
    var silhouettes=[0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24];
    var cooldowns=[0,0,90,0,1800,180,0,0,0,0,300,0,45,60,150,60,45,300,160,75,60,90,100,120,180];
    var wakePaths=[
        [0,430,1,140,2,120,3,125,4,165,5,700],
        [13,390,12,175,11,230,14,155,15,420,14,165,11,310],
        [16,360,17,245,18,400,19,145,20,390,19,155,18,510],
        [21,330,22,220,23,210,22,180,21,230,22,180,23,460],
        [24,250,25,165,26,190,27,165,28,220,27,175,26,165,25,210,26,460],
        [29,260,30,175,31,225,32,115,33,150,32,125,31,660],
        [34,510,35,95,36,105,37,145,38,110,39,105,40,550,39,155,38,145,37,430],
        [41,420,42,155,43,160,44,170,45,210,46,740],
        [47,510,48,235,49,225,50,570,49,170,48,135,47,480],
        [51,360,52,180,53,170,54,250,55,540,54,255,55,545],
        [56,230,57,190,58,590,57,205,56,165,59,205,60,430],
        [61,245,62,125,63,155,64,130,65,260,66,150,67,260,68,570],
        [81,440,82,150,83,135,84,330,85,180,84,195,83,170,82,165,81,455],
        [87,540,88,310,89,145,90,590,91,220,92,185,93,430],
        [95,390,96,190,97,175,98,415,99,225,100,165,101,460],
        [105,425,106,190,107,175,108,460,109,290,110,470],
        [114,250,115,420,116,300,117,175,118,620],
        [119,370,120,210,121,250,122,135,123,115,124,210,125,175,126,540],
        [128,235,129,260,130,325,131,135,132,130,133,160,134,480],
        [136,290,137,120,138,135,139,110,140,120,141,120,142,125,143,135,144,180,145,280,146,560],
        [149,350,150,440,151,220,152,150,153,135,154,165,155,285,156,550],
        [158,290,159,225,160,310,161,420,162,180,163,105,164,225,165,160,166,260,167,250,168,415],
        [170,355,171,155,172,225,173,145,172,165,173,150,174,145,175,275,176,165,177,225,178,180,179,425],
        [181,255,182,180,183,155,184,185,185,160,186,210,187,170,188,180,189,120,190,450],
        [192,205,193,145,194,435,195,180,196,335,197,125,198,115,199,120,200,170,201,120,202,140,203,420]
    ];
    var wakeTails=[
        [4,95,3,105,4,110,5,535],
        [12,130,13,425,12,140,11,330],
        [19,180,20,750,19,160,18,230],
        [22,220,21,220,22,170,23,380],
        [27,190,28,210,27,160,26,375],
        [32,100,33,120,32,110,31,540],
        [36,170,35,425,36,190,37,460],
        [45,330,46,520],
        [48,240,49,320,48,195,47,520],
        [54,350,55,540],
        [59,165,60,425],
        [67,195,68,470],
        [82,160,83,245,82,155,81,460],
        [92,145,93,375],
        [60,510],
        [109,185,107,140,108,215,110,410],
        [117,170,116,370,117,210,118,445],
        [125,165,126,535],
        [132,175,131,195,127,465],
        [145,250,146,520],
        [155,210,156,500],
        [167,220,168,465],
        [178,220,179,455],
        [189,130,190,510],
        [202,185,203,485]
    ];
    var look=[6,85,7,85,8,85,9,85,10,85,11,250];
    var leanA=[12,135,13,510,12,140,11,380];
    var leanB=[14,125,15,560,14,160,11,320];
    var blink=[4,65,3,55,2,90,3,55,4,60,5,450];
    var slow=[4,95,3,120,4,135,5,300];
    var down=[10,95,9,85,8,85,7,90,6,85,5,260];
    var pause=[5,580];
    // Long presses: wave, happy, cool, dislike, walk, sit.
    var ownHolds=[6,3,4,2,0,SIT];
    const SEAT=9;
    var ticker=new Timer.Timer();
    var current=SEAT,index=0,stopAt=0;            // An action and its picture,
    var path=null,cursor=0,pose=0,stage=0;        // or a path through the seat pictures.
    var variant=-1,lastIdle=-1,lastPet=-1;
    function random(n){return ((Math.rand() ^ System.getTimer()) & 0x7fffffff)%n;}
    // One of n, never the same twice in a row.
    function pick(n,last){
        var k=random(n);
        return k==last?(k+1+random(n-1))%n:k;
    }
    function arm(ms){
        ticker.stop();
        if(!lit || !moving){return;}
        startTimer(ticker,method(:advance),ms<50?50:ms,false);
    }
    function step(){
        pose=path[cursor];cursor+=2;
        arm(path[cursor-1]);
    }
    function seated(moves,after){current=SEAT;path=moves;stage=after;cursor=0;step();}
    // Entries and exits share the same nine in-between drawings in reverse.
    // The other paths already finish sitting or standing.
    var exits={
        16=>[117,185,116,180,114,165,113,155,112,140,111,165,60,310],
        19=>[144,150,143,155,142,180,141,170,60,320],
        15=>[106,210,105,165,104,140,103,130,102,135,60,325],4=>[25,140,24,120,77,140,76,150,75,165,60,370],
        8=>[48,125,49,160,74,175,73,140,72,120,60,480],
        9=>[54,150,53,140,52,130,51,180,71,170,70,155,69,145,60,420]};
    var entries={
        16=>[111,165,112,140,113,160],18=>[127,170],19=>[135,155],
        20=>[147,160,148,195],23=>[180,155],24=>[191,145],
        13=>[86,165],14=>[94,180],15=>[102,115,103,140,104,215],4=>[75,145,76,165,77,155],8=>[72,130,73,145,74,170],
        9=>[69,150,70,145,71,200],7=>[37,145,40,135]};
    var rise=[68,140,67,120,66,130,65,130,64,120,63,140,62,145,61,135,60,330];
    var sitBack=[78,130,79,145,80,155,81,360];
    var standUp=[81,165,80,145,79,125,78,150,60,340];
    function seatIntro(){
        if(variant==21){return [157,210];}
        if(variant==22){return [169,230];}
        return sitBack;
    }
    function inSeat(n){return n==0 || n==1 || n==3 || n==11 || n==12 || n==20 || n==21 || n==22;}
    function occupied(){return linking || cue!=null || words!=null || opened || hasMore();}
    function wakeAnimation(){
        variant=wakePicker.choose(silhouettes,cooldowns,Time.now().value(),
            linking || cue!=null || readKey("inbox")!=null || words!=null);
        if(variant<0){returnToLife=true;seated(pause,0);return;}
        seated(wakePaths[variant],9);
    }
    // Use the same history for an uninterrupted look and a new raise.
    function nextBeat(){
        if(occupied()){stage=11;arm(1800);return;}
        var prior=variant;
        var next=wakePicker.continueAwake(silhouettes,cooldowns,Time.now().value(),false);
        if(next<0){stage=11;arm(1800);return;}
        variant=next;
        var out=exits[prior];
        if(out!=null){seated(out,12);return;}
        if(inSeat(prior) && (next==20 || !inSeat(next))){seated(prior==11?rise:standUp,12);return;}
        if(!inSeat(prior) && inSeat(next) && next!=11 && next!=20){seated(seatIntro(),13);return;}
        enterBeat();
    }
    function enterBeat(){
        var intro=entries[variant];
        if(intro!=null){seated(intro,13);}
        else{seated(wakePaths[variant],9);}
    }
    function play(n){
        returnToLife=true;
        if(n==SIT){path=null;}
        current=n;index=starts[n];stopAt=index+lengths[n];
        arm(delays[index]);
    }
    // What follows when a path is over. 0: a while of nothing, then one of the small moves. 1: just woken.
    // 2: it has looked up. 3: it sits down again.
    function follow(){
        if(stage==9){stage=10;arm(850+random(1450));return;}
        if(stage==10){seated(wakeTails[variant],14);return;}
        if(stage==14){stage=11;arm(1100+random(1550));return;}
        if(stage==11){nextBeat();return;}
        if(stage==12){
            if(inSeat(variant) && variant!=11 && variant!=20){seated(seatIntro(),13);return;}
            enterBeat();return;
        }
        if(stage==13){seated(wakePaths[variant],9);return;}
        if(stage==0 && returnToLife && !occupied()){
            returnToLife=false;
            variant=0; // A reaction always comes back to the seat.
            stage=11;arm(1100+random(1350));return;
        }
        if(stage==0){stage=8;arm(580+random(2000));return;}
        if(stage==8){
            lastIdle=pick(5,lastIdle);
            if(lastIdle==0){seated(blink,0);}
            else if(lastIdle==1){seated(slow,0);}
            else{seated(look,2);}
        }else if(stage==1){
            if(random(4)==0){seated(blink,0);}
            else{lastIdle=pick(5,lastIdle);seated(look,2);}
        }else if(stage==2){
            if(lastIdle==2){stage=3;arm(260+random(700));}
            else{seated(lastIdle%2==0?leanA:leanB,3);}
        }else{seated(down,0);}
    }
    function advance(){
        if(!lit || !moving){return;}
        if(current!=SEAT){
            if(index+1<stopAt){index++;arm(delays[index]);}
            else{seated(pause,0);}
        }else if(path!=null){
            if(cursor<path.size()){step();}else{follow();}
        }
        WatchUi.requestUpdate();
    }
    // A mood can last all day. Lulu plays each part of it once and sits down again. One that comes while
    // there is something to read waits for its turn.
    var playedPlan=null,played=-1;
    function playMood(seconds){
        if(cue!=null || linking || performance==null || !performance.active(seconds)){return;}
        var action=actionIndex(performance.action);
        var plan=performance.plan["startedAt"];
        if(plan==null){plan=performance.plan["expiresAt"];}
        if(playedPlan==plan && played==action){return;}
        playedPlan=plan;played=action;
        if(action!=SIT){play(action);}
    }

    // ---- Drawing ----

    var digitsMini=[
        Rez.Drawables.T0,Rez.Drawables.T1,Rez.Drawables.T2,Rez.Drawables.T3,Rez.Drawables.T4,Rez.Drawables.T5,
        Rez.Drawables.T6,Rez.Drawables.T7,Rez.Drawables.T8,Rez.Drawables.T9,Rez.Drawables.T10
    ];
    var tiny=[
        Rez.Drawables.M0,Rez.Drawables.M1,Rez.Drawables.M2,Rez.Drawables.M3,Rez.Drawables.M4,Rez.Drawables.M5,
        Rez.Drawables.M6,Rez.Drawables.M7,Rez.Drawables.M8,Rez.Drawables.M9,Rez.Drawables.M10
    ];
    var weekEn=[Rez.Drawables.DayEn0,Rez.Drawables.DayEn1,Rez.Drawables.DayEn2,Rez.Drawables.DayEn3,Rez.Drawables.DayEn4,Rez.Drawables.DayEn5,Rez.Drawables.DayEn6];
    var weekCn=[Rez.Drawables.DayCn0,Rez.Drawables.DayCn1,Rez.Drawables.DayCn2,Rez.Drawables.DayCn3,Rez.Drawables.DayCn4,Rez.Drawables.DayCn5,Rez.Drawables.DayCn6];
    var week=[
        Rez.Drawables.Week0,Rez.Drawables.Week1,Rez.Drawables.Week2,Rez.Drawables.Week3,Rez.Drawables.Week4,
        Rez.Drawables.Week5,Rez.Drawables.Week6
    ];
    var hours=[
        Rez.Drawables.Hour0,Rez.Drawables.Hour1,Rez.Drawables.Hour2,Rez.Drawables.Hour3,Rez.Drawables.Hour4,
        Rez.Drawables.Hour5,Rez.Drawables.Hour6,Rez.Drawables.Hour7,Rez.Drawables.Hour8,Rez.Drawables.Hour9
    ];
    var minutes=[
        Rez.Drawables.Min0,Rez.Drawables.Min1,Rez.Drawables.Min2,Rez.Drawables.Min3,Rez.Drawables.Min4,
        Rez.Drawables.Min5,Rez.Drawables.Min6,Rez.Drawables.Min7,Rez.Drawables.Min8,Rez.Drawables.Min9
    ];
    var digitsLarge=[
        Rez.Drawables.D0,Rez.Drawables.D1,Rez.Drawables.D2,Rez.Drawables.D3,Rez.Drawables.D4,Rez.Drawables.D5,
        Rez.Drawables.D6,Rez.Drawables.D7,Rez.Drawables.D8,Rez.Drawables.D9,Rez.Drawables.D10
    ];
    const INK=0x213344;
    const CREAM=0xFFFCF2;
    var body=Graphics.FONT_SMALL,small=Graphics.FONT_XTINY;
    var wordsHalf=0;
    function onShow(){fine=null;WristController.onShow();} // The language may have changed.
    // The watch's small font, smaller, for the lines of the pairing card.
    var fine=null;
    function fineFont(){
        if(fine==null){
            fine=small;
            if(Graphics has :getVectorFont){
                try{
                    var f=Graphics.getVectorFont({:font=>small,:scale=>0.78});
                    if(f!=null){fine=f;}
                }catch(e){}
            }
        }
        return fine;
    }
    function color(dc,c){dc.setColor(c,Graphics.COLOR_TRANSPARENT);}
    function txt(dc,x,y,f,s,c){
        color(dc,c);dc.drawText(x,y,f,s,Graphics.TEXT_JUSTIFY_CENTER|Graphics.TEXT_JUSTIFY_VCENTER);
    }
    function strong(dc,x,y,f,s,c){txt(dc,x,y,f,s,c);txt(dc,x+1,y,f,s,c);}
    function bitmap(dc,x,y,id){dc.drawBitmap(x,y,WatchUi.loadResource(id));}
    function card(dc,x,y,w,h,r,fill){
        color(dc,INK);dc.fillRoundedRectangle(x+5,y+5,w,h,r);
        color(dc,fill);dc.fillRoundedRectangle(x,y,w,h,r);
        color(dc,INK);dc.setPenWidth(2);dc.drawRoundedRectangle(x,y,w,h,r);
    }
    // The time in its own digits, large or small, in the middle.
    function drawTime(dc,date,little){
        var s=clock(date.hour,date.min,System.getDeviceSettings().is24Hour);
        var set=little?digitsMini:digitsLarge;var y=little?17:56;
        var w=little?31:65;var sep=little?13:26;
        var x=227-((s.length()-1)*w+sep)/2;
        for(var i=0;i<s.length();i++){
            var n=s.substring(i,i+1).toNumber();
            bitmap(dc,x,y,set[n==null?10:n]);
            x+=n==null?sep:w;
        }
    }
    function drawDate(dc,date){
        var stamp=line(Rez.Strings.Stamp);
        var traditional=stamp.find("週")!=null;
        var glyphs=traditional?week:(stamp.find("周")!=null?weekCn:weekEn);
        var x=traditional?160:155;
        var row=[date.month/10,date.month%10,10,date.day/10,date.day%10];
        for(var i=0;i<5;i++){bitmap(dc,x,17,tiny[row[i]]);x+=15;}
        bitmap(dc,x+9,17,glyphs[date.day_of_week-1]);
    }
    // Pushed around by a few pixels from minute to minute, so that nothing burns in.
    function drawDim(dc,date){
        var hour=System.getDeviceSettings().is24Hour?date.hour:(date.hour+11)%12+1;
        var dx=(date.min%3-1)*6;var dy=date.min%2==0?5:-4;
        if(hour<10 && !System.getDeviceSettings().is24Hour){bitmap(dc,121+dx,142+dy,hours[hour]);}
        else{bitmap(dc,90+dx,142+dy,hours[hour/10]);bitmap(dc,152+dx,142+dy,hours[hour%10]);}
        bitmap(dc,90+dx,230+dy,minutes[date.min/10]);bitmap(dc,152+dx,230+dy,minutes[date.min%10]);
        bitmap(dc,232+dx,140+dy,Rez.Drawables.NapRest);
    }
    function drawLulu(dc){
        var y=148;
        if(cue!=null && !aside() && cue["text"]!=null){y=paged()?205:187;}
        else if(words!=null || hasMore()){y=184;}
        bitmap(dc,107,y,current==SEAT?wakeIds[pose]:frames[index]);
    }
    var checkedAt=null,stepsText="--",charge=null;
    function showStats(){return lit && !linking && !opened && cue==null && words==null && !hasMore();}
    function readStats(){
        var now=Time.now().value();
        if(checkedAt==null || now<checkedAt || now-checkedAt>=60){
            checkedAt=now;stepsText="--";charge=null;
            try{
                var info=ActivityMonitor.getInfo();
                if(info!=null && info.steps!=null){stepsText=info.steps>99999?"99k+":info.steps.toString();}
            }catch(e){}
            try{charge=System.getSystemStats().battery.toNumber();}catch(e){}
        }
    }
    function cell(dc,x,y,c){
        color(dc,c);
        dc.setPenWidth(2);dc.drawRoundedRectangle(x,y-7,23,14,3);dc.fillRectangle(x+24,y-3,3,6);
        if(charge!=null && charge>=6){dc.fillRectangle(x+3,y-4,17*charge/100,8);}
    }
    // The date and the battery stay in sight while there is something to read.
    // A hint goes between them until it retires.
    function dayRow(dc,date,hint){
        readStats();
        var y=79,f=fineFont(),s=hint==null?dateLine(date):dayOnly(date),power=charge==null?"--":charge+"%";
        var sw=dc.getTextWidthInPixels(s,f),pw=dc.getTextWidthInPixels(power,f);
        var hw=hint==null?0:dc.getTextWidthInPixels(hint,f)+16;
        // Beside a long hint the battery has no room for its number.
        var full=sw+hw+48+pw<=270;
        var x=227-(sw+hw+16+27+(full?5+pw:0))/2;
        strong(dc,x+sw/2,y,f,s,INK);
        if(hint!=null){txt(dc,x+sw+16+(hw-16)/2,y,f,hint,INK);}
        x+=sw+hw+16;
        cell(dc,x,y,INK);
        if(full){strong(dc,x+32+pw/2,y,f,power,INK);}
    }
    // Below the feet, which cover the usual place while Lulu sits with something to tell.
    function power(dc){
        readStats();
        var c=0x204B60,f=fineFont(),s=charge==null?"--":charge+"%";
        var w=dc.getTextWidthInPixels(s,f),x=227-(27+6+w)/2;
        cell(dc,x,428,c);
        strong(dc,x+33+w/2,428,f,s,c);
    }
    function footer(dc){
        readStats();
        var c=0x204B60;
        var f=fineFont();
        var power=charge==null?"--":charge+"%";
        // Center the entire icon + gap + bold label in each half of the footer.
        var gap=8;
        var sw=dc.getTextWidthInPixels(stepsText,f);
        var pw=dc.getTextWidthInPixels(power,f);
        var x=169-(20+gap+sw+1)/2;
        color(dc,c);
        dc.fillEllipse(x+4,400,4,6);dc.fillCircle(x+6,410,3);
        dc.fillEllipse(x+15,405,4,6);dc.fillCircle(x+17,415,3);
        strong(dc,x+20+gap+sw/2,406,f,stepsText,c);
        x=285-(27+gap+pw+1)/2;
        cell(dc,x,406,c);
        strong(dc,x+27+gap+pw/2,406,f,power,c);
    }
    // The pairing code in the digits of the time.
    var codes=[
        Rez.Drawables.Code0,Rez.Drawables.Code1,Rez.Drawables.Code2,Rez.Drawables.Code3,Rez.Drawables.Code4,
        Rez.Drawables.Code5,Rez.Drawables.Code6,Rez.Drawables.Code7,Rez.Drawables.Code8,Rez.Drawables.Code9
    ];
    function drawCode(dc,s){
        var w=0;
        for(var i=0;i<s.length();i++){w+=s.substring(i,i+1).toNumber()==null?20:46;}
        var x=227-w/2;
        for(var j=0;j<s.length();j++){
            var n=s.substring(j,j+1).toNumber();
            if(n==null){x+=20;}
            else{bitmap(dc,x,222,codes[n]);x+=46;}
        }
    }
    // One card and no Lulu: the code, and where to begin the first time.
    function pairing(dc){
        card(dc,47,110,360,230,14,CREAM);
        var fault=trouble();
        if(shownCode()!=null){
            strong(dc,227,165,small,line(Rez.Strings.GiveCode),INK);
            drawCode(dc,shownCode());
            strong(dc,227,314,fineFont(),line(Rez.Strings.First),0xB4481E);
        }else{strong(dc,227,225,small,line(Rez.Strings.Checking),INK);}
        if(fault!=null){strong(dc,227,376,small,fault,INK);}
    }
    function bubble(dc,s){
        wordsHalf=dc.getTextWidthInPixels(s,small)/2+18;
        if(wordsHalf>197){wordsHalf=197;}
        var x=227-wordsHalf;var w=wordsHalf*2;
        color(dc,INK);dc.fillRoundedRectangle(x+3,150,w,48,20);
        color(dc,0xFFFCF2);dc.fillRoundedRectangle(x,147,w,48,20);
        color(dc,INK);dc.setPenWidth(2);dc.drawRoundedRectangle(x,147,w,48,20);
        strong(dc,227,171,dc.getTextWidthInPixels(s,small)>380?fineFont():small,s,INK);
    }
    function pageNumber(dc,n,y){
        var s=n+"/"+(leaves()+1);
        color(dc,0x587682);
        var x=378-dc.getTextWidthInPixels(s,fineFont());
        for(var i=0;i<2;i++){dc.drawText(x+i,y,fineFont(),s,Graphics.TEXT_JUSTIFY_LEFT|Graphics.TEXT_JUSTIFY_VCENTER);}
    }
    function sheet(dc){
        fold(dc,cue["more"],small,296);
        var end=142+perLeaf()*38; // The last row holds the page number.
        card(dc,63,102,326,end-102,14,CREAM);
        color(dc,INK);
        for(var i=0;i<onLeaf();i++){
            dc.drawText(79,133+i*38,small,page[leaf*perLeaf()+i],Graphics.TEXT_JUSTIFY_LEFT|Graphics.TEXT_JUSTIFY_VCENTER);
        }
        pageNumber(dc,leaf+2,end-15);
    }
    function message(dc,s){
        var parts=rows(dc,s,small,300);var n=parts.size();
        var many=n==3?4:0;var tail=paged()?18:0; // Room for a third line, and for the page number.
        card(dc,63,99-many,326,96+many*2+tail,14,CREAM);
        var at=[[147],[127,166],tail>0?[115,145,175]:[115,147,179]][n-1];
        for(var i=0;i<n;i++){strong(dc,226,at[i],small,parts[i],INK);}
        if(paged()){fold(dc,cue["more"],small,296);pageNumber(dc,1,n==3?197:192);}
    }
    // The choices run into the edge of the watch and leave the middle to Lulu.
    function option(dc,i){
        // The same frame, corners and shadow as the card of the message.
        var left=i==0;var x=left?68:386;var ink=INK;
        card(dc,left?-40:328,226,166,128,14,left?0xFFD37A:0xB2EAE0);
        var s=cue["choices"][i];
        var f=useDeviceFont(s)?small:body;
        if(dc.getTextWidthInPixels(s,f)<=104){strong(dc,x,289,f,s,ink);return;}
        f=fineFont();
        if(dc.getTextWidthInPixels(s,f)<=104){strong(dc,x,289,f,s,ink);return;}
        var cut=s.find(" ");
        var rest=cut==null?0:cut+1;
        if(cut==null){cut=(s.length()+1)/2;rest=cut;}
        strong(dc,x,270,f,s.substring(0,cut),ink);
        strong(dc,x,308,f,s.substring(rest,s.length()),ink);
    }
    function onUpdate(dc){
        checkPower();
        var date=Time.Gregorian.info(Time.now(),Time.FORMAT_SHORT);
        dc.setColor(0,0);dc.clear();
        if(!lit){drawDim(dc,date);return;}
        updateSession(System.getTimer(),Time.now().value());
        playMood(Time.now().value());
        dc.setAntiAlias(true);
        bitmap(dc,0,0,Rez.Drawables.Day);
        if(linking){
            drawTime(dc,date,true);pairing(dc);return;
        }
        if(!opened){drawLulu(dc);}
        if(cue==null || aside() || cue["text"]==null){
            drawDate(dc,date);drawTime(dc,date,false);
            if(words!=null){bubble(dc,words);}
            else if(hasMore()){bubble(dc,"•••");}
            if(showStats()){footer(dc);}else{power(dc);}
        }else{
            if(opened){sheet(dc);} // First: the hint depends on the pages.
            else{
                message(dc,displayText());
                for(var i=0;cue["choices"]!=null && i<2;i++){if(answered<0 || answered==i){option(dc,i);}}
            }
            var top=holdHint();
            drawTime(dc,date,true);dayRow(dc,date,top);
        }
        drewCue();
    }
}
