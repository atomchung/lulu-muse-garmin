import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Application;
import Toybox.Complications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Timer;
import Toybox.WatchUi;

(:background)
class FishApp extends Application.AppBase {
    var tank;
    function initialize(){AppBase.initialize();}
    function getServiceDelegate(){return [new Sync()];}
    (:typecheck(disableBackgroundCheck))
    function getInitialView(){
        tank=new Tank();
        return [tank,new FishKeys(tank)];
    }
    (:typecheck(disableBackgroundCheck))
    function onSettingsChanged() as Void {
        if(tank!=null){tank.applySettings();WatchUi.requestUpdate();}
    }
    (:typecheck(disableBackgroundCheck))
    function onBackgroundData(data){
        if(tank!=null){tank.receive(data);WatchUi.requestUpdate();}
    }
}
class FishKeys extends WatchUi.WatchFaceDelegate {
    var tank;
    function initialize(v){WatchFaceDelegate.initialize();tank=v;}
    function onPress(e as WatchUi.ClickEvent) as Boolean {
        var xy=e.getCoordinates();
        tank.felt=[tank.canvas.back(xy[0]),tank.canvas.back(xy[1])];
        return tank.press(tank.canvas.back(xy[0]),tank.canvas.back(xy[1]));
    }
}
// The names Muse uses, in the order of the tables in Tank. "stay" is none of them: Jolly goes on as it is.
const ACTIVITIES=["wave","cheer","peekaboo","startle","stretch","stomp","coffee","read","work","music","cool","suitcase","daydream","nap","sway","think","curious","pout","gloomy"];
enum {P_WAVE,P_CHEER,P_PEEKABOO,P_STARTLE,P_STRETCH,P_STOMP,P_COFFEE,P_READ,P_WORK,P_MUSIC,P_COOL,P_SUITCASE,P_DAYDREAM,P_NAP,P_SWAY,P_THINK,P_CURIOUS,P_POUT,P_GLOOMY}
const EXPRESSIONS=["grumpy","surprised","smile","wink","laugh","sleepy","eyeroll","deadpan","raise_brow","suppress_laugh","resigned"];
const STAY=-1;
const SMILE=2;
function named(list,name,other){
    for(var i=0;i<list.size();i++){if(list[i].equals(name)){return i;}}
    return other;
}
// An activity and an expression, or null for a message that asked for neither.
function posture(action,expression){
    var a=named(ACTIVITIES,action,STAY);var e=named(EXPRESSIONS,expression,SMILE);
    return a==STAY && (expression==null || expression.equals("deadpan"))?null:[a,e];
}
class JollyMood extends WristPlan {
    var pose=null;
    function resolve(expression,action){pose=posture(action,expression);}
    function holds(){
        var given=plan["hold"];
        if(!(given instanceof Lang.Array) || given.size()==0){return null;}
        var out=[];
        for(var i=0;i<given.size();i++){
            var p=posture(given[i]["action"],given[i]["expression"]);
            out.add(p==null?[STAY,SMILE]:p);
        }
        return out;
    }
}

// The face: the words, the numbers and what Muse asks for. How Jolly moves and what it does on its own is in Life.
// The rules of talking, pairing and sleeping are in WristController.
class Tank extends WristController {
    var canvas=new Canvas(System.getDeviceSettings().screenWidth);
    var pulse=new Timer.Timer(),frame=1,lastUpdate=0;
    var life=new Life(),felt=null;
    var codeFont,small,mini,fine;
    var hr="--",steps="--",battery=0;
    function initialize(){
        WristController.initialize();
        codeFont=font(76,Graphics.FONT_NUMBER_MEDIUM);
        small=font(27,Graphics.FONT_XTINY);mini=font(22,Graphics.FONT_XTINY);fine=scaled(0.78);
        metrics();
    }

    // ---- What the shared rules ask ----

    function zone(x,y){return y<145 ? :header : (y>=389 ? :footerArea : :character);}
    // Only the last painted frame counts. The timer can advance before onUpdate.
    var buttonsReady=false;
    function hitChoice(x,y){
        if(!buttonsReady || y<220 || y>326){return -1;}
        return x>120 && x<334?-2:(x<227?0:1);
    }
    function hitMore(x,y){return y>=HEAD+H_HIGH/2 && y<(opened?346:214);} // The hint above the bubble too.
    function hitWords(x,y){return (x-227).abs()<=wordsHalf+24 && y>=350;}
    function metricAt(x,y){
        if(y>=380 && words==null && x<211){return Complications.COMPLICATION_TYPE_HEART_RATE;}
        return y<100 && x>=250?Complications.COMPLICATION_TYPE_BATTERY:null;
    }
    function newPerformance(){return new JollyMood();}
    function awake(){
        metrics();lastUpdate=System.getTimer();
        spell(D_WIDE,6);woke=true;life.expected=readKey("inbox")!=null;life.wake(Time.now().value(),System.getClockTime().hour);
        startTimer(pulse,method(:tick),life.STEP,true);
    }
    // What was asked for may be over when the wrist comes up. What still holds is asked for again then.
    function asleep(){
        pulse.stop();
        if(wish!=null){life.free();}
        life.leave(Time.now().value());brief=null;wish=null;nodUntil=0;told=-1;
    }
    function tick(){
        frame=(frame+1)%400;
        life.step(System.getClockTime().min);
        WatchUi.requestUpdate();
    }
    // Beside a message only the face changes. Else what Muse has planned, or what Jolly makes of it.
    function react(free){
        var at=felt;felt=null;
        if(!free){nodUntil=System.getTimer()+2500;return;}
        var next=nextHold(null);
        if(next!=null){again(next);return;}
        life.touch(at==null?227:at[0],at==null?300:at[1],System.getTimer());
    }
    // What is already on the watch would not look like an answer, so for a moment the face changes too.
    function again(pose){
        if(wish!=null && wish[0]==pose[0] && wish[1]==pose[1]){nodUntil=System.getTimer()+1200;}
        show(pose,6000);
    }
    function resetReaction(){posed=null;nodUntil=0;}
    function presentCue(item){
        posed=posture(item["action"],item["expression"]);told=-1;
        if(posed==null){posed=[STAY,SMILE];}
        // Muse has only said how it feels. What Jolly does with that is up to Jolly.
        if(posed[0]==STAY){posed=[fitting(posed[1],item["choices"]!=null),posed[1]];}
    }
    // One of ACTIVITIES for each of EXPRESSIONS. A friendly line has more than one way.
    function fitting(e,asks){
        if(e==SMILE){return asks?P_CURIOUS:[STAY,P_SWAY,P_CURIOUS][life.dice()%3];}
        return [P_POUT,P_STARTLE,STAY,P_CURIOUS,P_SWAY,STAY,STAY,STAY,P_THINK,P_PEEKABOO,P_GLOOMY][e];
    }
    // The same as `gestures` in backend/wink_muse.py.
    function onChosen(index){
        var g=selectedGesture();
        if(g==null){return;}
        var moves={"greet"=>[P_WAVE,4],"tease"=>[P_PEEKABOO,3],"celebrate"=>[P_CHEER,4],"relax"=>[P_COFFEE,SMILE],"leave"=>[P_SUITCASE,SMILE]};
        posed=moves[g];
    }
    function finishLine(x){takeLine();}
    function onMoment(moment){
        if(moment==:welcome){show([P_CHEER,4],4000);}
    }

    // ---- What Muse asks for ----

    var posed=null;                 // By the message or the answer on screen.
    var brief=null,briefUntil=0;    // For a moment, after a hold.
    var nodUntil=0,wish=null;       // What Jolly was last told. null leaves it to itself.
    function show(pose,ms){brief=pose;briefUntil=System.getTimer()+ms;}
    // For each of ACTIVITIES the movement, and for each of EXPRESSIONS the face.
    const MOVES=[K_WAVE,K_CHEER,K_COVER,K_GASP,K_STRETCH,K_STOMP,K_SIP,K_READ,K_TYPE,K_GROOVE,K_COOL,K_HUG,K_CHIN,K_FLOP,K_SWAY,K_THINK,K_TILT,K_HIPS,K_SAD];
    const FACES=[E_ANGRY,E_WOW,E_SMILE,E_WINK,E_LAUGH,E_DROWSY,E_SIDE,E_BLANK,E_SMIRK,E_BLISS,E_SAD];
    // On screen are the words, and not the way there or back.
    function reading(){return talking() && life.scene==WORDS;}
    var brisk=false;                // Without the way there, for whoever tests the words.
    var told=-1,openedWith=null;    // The answer that Jolly has reacted to, and the mood it last began with.
    var woke=false;
    function direct(now,seconds){
        var mood=performance!=null && performance.active(seconds)?performance.pose:null;
        life.asking=cue!=null && cue["choices"]!=null && answered<0;
        if(brisk){life.stage(talking());}
        else if(life.scene==ALONE && talking()){
            if(life.tick<4 && mood!=null){life.favour(node(mood),FACES[mood[1]],true);}
            life.meet(byHand?1:4,node(posed));wish=null;woke=false;
        }else if(life.scene==WORDS && !talking()){life.release();wish=null;}
        if(life.scene==SEEN || life.scene==UP || life.scene==DOWN){return;}
        if(talking()){
            if(life.beat==0 && answered<0){
                // The time to read begins with the words.
                var late=now-started;started=now;if(until>0){until+=late;}
            }
            var to=posed;
            if(to==null){to=[STAY,SMILE];}
            if(now<nodUntil){to=[to[0],to[1]==4?3:4];}
            var same=wish!=null && wish[0]==to[0] && told==answered;
            if(same && wish[1]==to[1]){return;}
            var news=told!=answered && answered>=0;wish=to;told=answered;
            if(same){life.changeFeeling(FACES[to[1]]);return;}
            life.spoke=brisk?0:life.beat;
            if(news){taken=life.spoke;}
            if(news && !brisk){life.reply(answered==0?62:392,node(to),FACES[to[1]],syllables(replyLine()));}
            else{life.speak(node(to),FACES[to[1]],syllables(displayText()));}
            return;
        }
        if(cue!=null && !aside() && !shown && posed!=null){show(posed,until-now);}
        if(brief!=null && now<briefUntil){
            var to=now<nodUntil?[brief[0],brief[1]==4?3:4]:brief;
            if(wish!=null && wish[0]==to[0] && wish[1]==to[1]){return;}
            wish=to;life.perform(node(to),FACES[to[1]]);
            return;
        }
        if(brief!=null){brief=null;wish=null;life.free();}
        if(mood==null){if(wish!=null){life.free();}wish=null;life.indifferent();return;}
        if(wish!=null && wish[0]==mood[0] && wish[1]==mood[1]){return;}
        // New, it is what you see first when the wrist comes up. Later on it is that only half of the time.
        var fresh=openedWith==null || openedWith[0]!=mood[0] || openedWith[1]!=mood[1];
        var first=woke && (fresh || life.tick<4 && life.chance(50));
        woke=false;
        wish=mood;if(first){openedWith=mood;}
        life.favour(node(mood),FACES[mood[1]],first);
    }
    function node(pose){return pose==null || pose[0]==STAY?K_STAND:MOVES[pose[0]];}
    // How long the mouth goes with a line: two pictures for a sign of Chinese, fewer for a letter.
    function syllables(s){
        if(s==null){return 0;}
        var n=useDeviceFont(s)?s.length()*2:s.length()*4/5;
        return n<8?8:(n>28?28:n);
    }
    // The way there and back takes a second. A finger that comes too soon means nothing yet.
    function busy(){return life.scene!=ALONE && life.scene!=WORDS;}
    var stuff=new [4];

    // ---- The place ----

    // What stands on something keeps the light off it.
    function under(dc,x,y,w,h,a){if(dc.shade(a)){dc.fillEllipse(x,y,w,h);}}
    var dusk=[null,null];
    // The digits as a lamp. Its pictures are there only while there is light.
    var glowArt=null,glowOf=0;
    function glow(k){
        if(glowArt==null || glowOf!=life.lamp){glowOf=life.lamp;glowArt=[null,null,null,null];}
        return picture(glowArt,k,glowPictures(glowOf));
    }

    function picture(all,i,names){if(all[i]==null){all[i]=WatchUi.loadResource(names[i]);}return all[i];}
    function thing(dc,i,x,y){
        var b=picture(stuff,i,[Rez.Drawables.T_laptop,Rez.Drawables.T_shut,Rez.Drawables.T_mug,Rez.Drawables.T_closed]);
        var w=canvas.back(b.getWidth()),h=canvas.back(b.getHeight());
        dc.place(x.toNumber()-w/2,y.toNumber()-h,b);
    }
    function steam(dc,x,y){
        dc.setPenWidth(2);
        for(var i=-1;i<2;i++){
            var py=y-8,px=x+i*9;
            for(var k=0;k<4;k++){
                var qx=x+i*9+3*Math.sin((life.tick+k*4+i*3)*0.45),qy=py-6;
                color(dc,[0x8C8780,0x6A655F,0x48443F,0x2A2724][k]);dc.drawLine(px,py,qx,qy);
                px=qx;py=qy;
            }
        }
        dc.setPenWidth(1);
    }
    // What lies on top of the time. While Jolly comes up with it, or takes it down, it is still behind.
    function desk(dc,behind){
        var down=life.dip>10?life.dip:0;var end=life.marks.size()-1;
        for(var i=T_LAPTOP;i<=T_BOOK;i++){
            if(life.things[i]==0 || (life.bring[i] && down>0)!=behind){continue;}
            var y=TABLE-life.TALL+3+(behind?down:0);
            var at=i==T_LAPTOP?227:life.spot(i);
            y+=i==T_LAPTOP?0:life.up[i==T_BOOK?end:0];
            if(!behind){under(dc,at,y+1,i==T_LAPTOP?50:27,5,110);}
            thing(dc,i==T_LAPTOP?(life.things[i]==2?0:1):(i==T_MUG?2:3),at,y);
            if(i==T_MUG){steam(dc,at-7,y-45);}
        }
    }
    // Each sign of the time, and where its middle is.
    var signs=[];
    function spell(widths,gap){
        var date=System.getClockTime();
        var s=clock(date.hour,date.min,System.getDeviceSettings().is24Hour);
        var all=-gap;signs=[];
        for(var i=0;i<s.length();i++){
            var c=s.substring(i,i+1);var n=c.equals(":")?10:c.toNumber();
            signs.add(n);all+=widths[n]+gap;
        }
        var at=227-all/2;var marks=[];
        for(var i=0;i<signs.size();i++){marks.add(at+widths[signs[i]]/2.0);at+=widths[signs[i]]+gap;}
        life.mark(marks);
    }
    // The time as a wall that Jolly is behind, and what the table shows of it.
    function wall(dc){
        var marks=life.marks;
        // Nothing behind the time shows below the edge that it stands on.
        dc.above(TABLE);
        desk(dc,true);life.draw(dc);
        // The digits keep half of the light off it. Lower than the floor it is dark down there, also beside them.
        var shades=[Rez.Drawables.Dusk,Rez.Drawables.Shade];
        if(life.dip>9){dc.place(0,TABLE-life.TALL,picture(dusk,0,shades));}
        else if(!life.close && life.y==0){
            var end=marks.size()-1;var from=(marks[0]-D_WIDE[signs[0]]/2).toNumber()+5;
            dc.cut(from,TABLE-life.TALL,(marks[end]+D_WIDE[signs[end]]/2).toNumber()-5-from,life.TALL,from,picture(dusk,1,shades));
        }
        dc.whole();
        for(var i=life.power();i>0;i--){dc.place(0,SHINE,glow(G_SHINE));}
        for(var i=0;i<signs.size();i++){
            var n=signs[i];var x=(marks[i]+life.slip).toNumber()-D_WIDE[n]/2,up=life.up[i].toNumber();
            if(up>-20){dc.cut(x-SPREAD,TABLE-(up<0?up:0),D_WIDE[n]+2*SPREAD,MIRROR,MIRROR_LEFT[n],life.level(i)==2?glow(G_POOL):sign(L_MIRROR));}
        }
        numerals(dc,0);
        desk(dc,false);
        if(life.grips()){life.paws(dc);}
    }
    function numerals(dc,lift){
        for(var i=0;i<signs.size();i++){
            var n=signs[i],level=life.level(i);var x=(life.marks[i]+life.slip).toNumber()-D_WIDE[n]/2;
            // The colon is as high above the table as in the font.
            dc.cut(x,(n==10?TABLE-RAISED:TABLE)-D_HIGH[n]+life.up[i].toNumber()-lift,D_WIDE[n],D_HIGH[n],D_LEFT[n],[sign(L_BIG),level>0?glow(G_HALF):null,level>1?glow(G_LIT):null][level]);
        }
    }
    // On its way between the table and the top.
    function turning(dc){
        figure(dc);
        if(life.small==0){spell(D_WIDE,6);numerals(dc,life.lift);return;}
        var date=System.getClockTime();
        hours(dc,life.scene==UP?128:112,clock(date.hour,date.min,System.getDeviceSettings().is24Hour),2);
    }
    // All of Jolly, with nothing before it. The laptop goes with its hands.
    function figure(dc){
        life.draw(dc);
        if(life.top()==K_TYPE){thing(dc,0,life.x,life.ground+life.dip.toNumber()-103);}
    }
    var signArt=new [2];
    function sign(k){return picture(signArt,k,signPictures());}
    function drawJolly(dc){
        if(reading()){figure(dc);}else{wall(dc);}
        if(hasMore()){color(dc,0xFF986A);for(var d=-1;d<=1;d++){dc.fillCircle(369+12*d,173,4);}}
    }

    // ---- Words and numbers ----

    // Date, battery, heart and steps are made of the same stuff as the time. See letters.py.
    const DATE=70,FOOT=404,TOP_HALF=146,FOOT_HALF=120,LEAST=108,BESIDE_IT=4,SPACE=5;
    // Both rows are as wide as the time, as far as the round glass lets them.
    function room(most){
        var end=signs.size()-1;var half=(life.marks[end]-227+D_WIDE[signs[end]]/2).toNumber();
        return half>most?most:(half<LEAST?LEAST:half);
    }
    var smallArt=new [2];
    function letter(dc,x,y,i,wide){dc.cut(x,y-I_MIDDLE,wide,I_HIGH,I_LEFT[i],picture(smallArt,0,[Rez.Drawables.Info]));}
    // From x on, the middle of the numbers at y. Where it ends.
    function letters(dc,x,y,s){
        for(var i=0;i<s.length();i++){
            var n=LETTERS.find(s.substring(i,i+1));
            if(n==null){x+=SPACE;continue;}
            if(dc!=null){letter(dc,x,y,n,I_WIDE[n]);}
            x+=I_WIDE[n];
        }
        return x;
    }
    function breadth(s){return letters(null,0,0,s);}
    // The time above a message.
    // Also `k`=2 times as large, where it passes for one picture and is not kept. Returns half of its width.
    function hours(dc,y,s,k){
        var art=k>1?WatchUi.loadResource(Rez.Drawables.Between):picture(smallArt,1,[null,Rez.Drawables.Hours]);
        for(var turn=0,x=0;turn<2;turn++){
            var end=x;
            for(var i=0;i<s.length();i++){
                var c=s.substring(i,i+1);var n=c.equals(":")?10:c.toNumber();
                if(turn==1){dc.cut(end,y-H_HIGH*k/2,H_WIDE[n]*k,H_HIGH*k,H_LEFT[n]*k,art);}
                end+=H_WIDE[n]*k;
            }
            if(turn==1){return 227-x;}
            x=227-end/2;
        }
        return 0;
    }

    const PAPER=0xFFF5DD;
    const INK=0x3B2720,FAINT=0xD3B58F,CORAL=0xFF9268;
    var clayArt=[null,null,null,null,null];
    function clay(k){return picture(clayArt,k,speechPictures());}
    // A message takes the place of the large time.
    function talking(){return cue!=null && !aside() && cue["text"]!=null;}
    function font(size,fallback){
        if(!(Graphics has :getVectorFont)){return fallback;}
        var f=Graphics.getVectorFont({:face=>["RobotoCondensedBold","YantramanavRegular","RobotoRegular"],:size=>canvas.n(size)});
        return f!=null?f:fallback;
    }
    function scaled(k){
        if(Graphics has :getVectorFont){
            try{
                var f=Graphics.getVectorFont({:font=>Graphics.FONT_XTINY,:scale=>k});
                if(f!=null){return f;}
            }catch(e){}
        }
        return Graphics.FONT_XTINY;
    }
    // The condensed fonts have no Chinese.
    function label(s,latin){return useDeviceFont(s)?fine:latin;}
    function vitals(){
        hr="--";steps="--";

        var a=ActivityMonitor.getInfo();
        if(a!=null && a.steps!=null){steps=a.steps.toString();}
        var info=Activity.getActivityInfo();
        if(info!=null && info.currentHeartRate!=null){hr=info.currentHeartRate.toString();}
        else{var sample=ActivityMonitor.getHeartRateHistory(1,true).next();if(sample!=null && sample.heartRate!=null && sample.heartRate>0 && sample.heartRate<255){hr=sample.heartRate.toString();}}
    }
    function metrics(){
        vitals();
        battery=System.getSystemStats().battery.toNumber();
    }
    function color(dc,c){dc.setColor(c,Graphics.COLOR_TRANSPARENT);}
    function txt(dc,x,y,f,str,c){
        color(dc,c);dc.drawText(x,y,f,str,Graphics.TEXT_JUSTIFY_CENTER|Graphics.TEXT_JUSTIFY_VCENTER);
    }
    // One hold shows the code. A failed round leaves a reminder to check the phone.
    function pairing(dc){
        var code=shownCode(),fault=trouble();
        var words=line(code==null?Rez.Strings.Checking:Rez.Strings.GiveCode);
        life.draw(dc);
        var date=Time.Gregorian.info(Time.now(),Time.FORMAT_SHORT);
        hours(dc,32,clock(date.hour,date.min,System.getDeviceSettings().is24Hour),1);
        if(fault!=null){words=fault;}
        txt(dc,227,code==null?120:78,label(words,small),words,fault==null?PAPER:CORAL);
        if(code!=null){
            txt(dc,227,137,codeFont,code,PAPER);
            var first=line(Rez.Strings.First);
            txt(dc,227,186,label(first,small),first,0xE1C9A4);
        }
    }
    // Leave room for the hint, but only ask for a hold once the target is visible.
    function readyForHold(){
        return opened || (life.beat-life.spoke>=2 && (cue["choices"]==null || life.beat>=CHOICES+SLIDE));
    }
    // The battery from x on. The filled one is the same picture with something in it: as much of that as there is left.
    function cell(dc,x,y){
        var own=battery<=15?I_LOW:I_CELL;
        letter(dc,x,y,own,I_WIDE[own]);letter(dc,x,y,own+1,battery<20?8:4+battery*17/100);
        letters(dc,x+I_WIDE[own]+BESIDE_IT,y,battery.toString());
    }
    function cellWide(){return I_WIDE[I_CELL]+BESIDE_IT+breadth(battery.toString());}
    // The date begins where the time does, the battery ends with it, and the day of the week is above its colon.
    function ends(dc,half,dx,dy){
        var date=Time.Gregorian.info(Time.now(),Time.FORMAT_SHORT);
        var day=dayOnly(date),name=dayName(date);
        letters(dc,227-half+dx,DATE+dy,day);letters(dc,227+dx-breadth(name)/2,DATE+dy,name);cell(dc,227+half+dx-cellWide(),DATE+dy);
    }
    // What the date has besides the numbers.
    function dayName(date){
        var s=dateLine(date),out="";
        for(var i=0;i<s.length();i++){
            var c=s.substring(i,i+1);
            if("0123456789/ ".find(c)==null){out+=c;}
        }
        return out;
    }
    // With a message all three are one row, and a hint has its own place between that and the bubble.
    const HEAD=54,GAP=13;
    function heading(dc,hint){
        var date=Time.Gregorian.info(Time.now(),Time.FORMAT_SHORT);
        var half=hours(dc,HEAD,clock(date.hour,date.min,System.getDeviceSettings().is24Hour),1)+GAP;
        var day=dayOnly(date);
        letters(dc,227-half-breadth(day),HEAD,day);cell(dc,227+half,HEAD);
        if(hint==null || !readyForHold()){return;}
        var y=hintAt();
        if(y>0){txt(dc,227,y,label(hint,mini),hint,0xE1C9A4);}
    }
    // Under the longer note, or in the middle of what the bubble leaves. 0 if that is not enough.
    const HINT=11;
    function hintAt(){
        if(opened){return SHEET_TOP+perLeaf()*36+46+HINT+10;}
        var under=HEAD+H_HIGH/2-2;
        if(top-under<2*HINT){return 0;}
        var y=(under+top)/2;return y>86?86:y;
    }
    // At rest Jolly sleeps on larger digits, in the first hour on its arms and in the next one on its side. One pixel in
    // four is lit and every minute it is another one, so nothing burns in. Under that, the small signs have every other row.
    const REST_ROW=374,REST_GAP=14;
    function rest(dc){
        var time=System.getClockTime();var i=time.hour%2;
        dc.place(NAP_X[i],NAP_Y[i],WatchUi.loadResource([Rez.Drawables.Nap0,Rez.Drawables.Nap1][i]));
        spell(R_WIDE,7);
        var art=WatchUi.loadResource(Rez.Drawables.Rest);
        for(var k=0;k<signs.size();k++){
            var n=signs[k];
            dc.cut(life.marks[k].toNumber()-R_WIDE[n]/2,(n==10?R_TABLE-8:R_TABLE)-R_HIGH[n],R_WIDE[n],R_HIGH[n],R_LEFT[n],art);
        }
        spell(D_WIDE,6);
        var date=Time.Gregorian.info(Time.now(),Time.FORMAT_SHORT);
        var day=dayOnly(date),name=dayName(date);
        var x=227-(breadth(day)+breadth(name)+cellWide()+2*REST_GAP)/2;
        x=letters(dc,x,REST_ROW,day)+REST_GAP;x=letters(dc,x,REST_ROW,name)+REST_GAP;cell(dc,x,REST_ROW);
        dc.weave(time.min,R_TABLE+4);
    }
    // One dot for each page, and this one is lit.
    function pages(dc,n,y){
        var all=leaves()+1;var x=227-(all-1)*7;
        for(var i=0;i<all;i++){color(dc,i==n?CORAL:FAINT);dc.fillCircle(x+i*14,y,i==n?4:3);}
    }
    // The bubble is as large as the words. Its lower edge and the tail stay where the mouth is.
    const CHIN=197;
    var top=0;
    function comic(dc,s){
        var parts=rows(dc,s,Graphics.FONT_XTINY,324);var n=parts.size();
        var foot=paged()?12:0,wide=170;
        for(var i=0;i<n;i++){var own=dc.getTextWidthInPixels(parts[i],Graphics.FONT_XTINY)+48;if(own>wide){wide=own;}}
        if(wide>SHEET_WIDE){wide=SHEET_WIDE;}
        var h=[66,94,108][n-1]+foot;top=CHIN-h;
        // It opens from the mouth.
        var age=life.beat-life.spoke;
        if(age<2){wide=wide*(age<1?40:75)/100;h=age<1?56:h*88/100;}
        dc.slab(227-wide/2,CHIN-h,wide,h,CORNER,clay(SAY_SHEET));
        // Nobody there to point at while Jolly is all of it under the edge.
        if(life.dip<life.STOOP+20){dc.hang(211-TAIL_WIDE/2,CHIN-h,h,TAIL_IN,clay(SAY_TAIL));}
        if(age<2){return;}
        for(var i=0;i<n;i++){txt(dc,227,CHIN-foot-[66,94,108][n-1]/2-(n-1)*16+i*32,Graphics.FONT_XTINY,parts[i],INK);}
        if(foot>0){fold(dc,cue["more"],Graphics.FONT_XTINY,312);pages(dc,0,CHIN-13);}
    }
    // The longer note needs the room of the picture.
    const SHEET_TOP=91;
    function sheet(dc){
        fold(dc,cue["more"],Graphics.FONT_XTINY,312);
        var h=perLeaf()*36+46;
        dc.slab(52,SHEET_TOP,SHEET_WIDE,h,CORNER,clay(SAY_SHEET));color(dc,INK);
        for(var i=0;i<onLeaf();i++){
            dc.drawText(71,SHEET_TOP+29+i*36,Graphics.FONT_XTINY,page[leaf*perLeaf()+i],Graphics.TEXT_JUSTIFY_LEFT|Graphics.TEXT_JUSTIFY_VCENTER);
        }
        pages(dc,leaf+1,SHEET_TOP+h-15);
    }
    // What there is to choose comes in from the sides once most of the question has been said.
    const CHOICES=9,SLIDE=3,TAKEN=16,KEYS=269,ACROSS=94;
    var taken=0; // When the answer was chosen. What Jolly does next may begin again, this does not.
    // Both in the same letters: the largest that leave the longer one in one line.
    function wording(dc){
        var all=[Graphics.FONT_SMALL,Graphics.FONT_XTINY,fine];
        for(var k=0;k<2;k++){
            var wide=0;
            for(var i=0;i<2;i++){var w=dc.getTextWidthInPixels(cue["choices"][i],all[k]);if(w>wide){wide=w;}}
            if(wide<=[70,ACROSS][k]){return all[k];}
        }
        return fine;
    }
    function option(dc,i){
        var age=life.beat-(answered<0?CHOICES:taken);
        if(age<0){return;}
        // The one that you take gives way under the finger and stays until you have seen that. The other one leaves at once.
        var gone=answered<0?-1:(answered==i?age-TAKEN:age);
        if(gone>=SLIDE){return;}
        var off=gone>=0?[26,70,120][gone]:(age<SLIDE?(answered<0?[84,34,9]:[-7,-4,0])[age]:0);
        if(i==0){off=-off;}
        var x=(i==0?63:391)+off,s=cue["choices"][i];
        dc.place(x-KEY_WIDE/2,KEYS-KEY_HIGH/2,clay(i==0?SAY_YES:SAY_NO));
        var f=wording(dc);
        if(dc.getTextWidthInPixels(s,f)<=ACROSS){txt(dc,x,KEYS,f,s,INK);return;}
        var n=(s.length()+1)/2;
        txt(dc,x,KEYS-16,f,s.substring(0,n),INK);txt(dc,x,KEYS+16,f,s.substring(n,s.length()),INK);
    }
    // What Jolly says by itself takes the place of the numbers.
    const FITS=118;
    var wordsHalf=0;
    function bubble(dc,s){
        var f=label(s,small);var half=dc.getTextWidthInPixels(s,f)/2;
        // Wider than this, its corners would be off the glass.
        var tight=half>FITS-10;
        wordsHalf=half>FITS-18?FITS:half+18;
        dc.slab(227-wordsHalf,384,wordsHalf*2,PILL_HIGH,PILL_HIGH/2,clay(SAY_PILL));
        if(tight){dc.shrink(227,404,f,s,2*(FITS-10),INK,0xFFF1D8);}else{txt(dc,227,404,f,s,INK);}
    }
    // Centre the icon and its value together. Reserve space for five digits on either side.
    const COLUMN=73;
    function groupStart(icon,value){
        var width=I_WIDE[icon]+BESIDE_IT+breadth(value);
        var offset=COLUMN-width/2;
        if(offset+width>FOOT_HALF){offset=FOOT_HALF-width;}
        return 227+life.slip+(icon==I_STEPS?offset:-offset-width);
    }
    // The heart beats as fast as yours, and the row jumps when Jolly lands.
    function footer(dc){
        // It gets out of the way before the time does.
        var y=FOOT+life.row+(life.scene==UP?life.beat*22:0);
        var x=groupStart(I_HEART,hr);
        var beat=hr.toNumber();
        if(beat!=null && beat>30 && System.getTimer()%(60000/beat)<170){letter(dc,x-(I_WIDE[I_BEAT]-I_WIDE[I_HEART])/2,y,I_BEAT,I_WIDE[I_BEAT]);}
        else{letter(dc,x,y,I_HEART,I_WIDE[I_HEART]);}
        letters(dc,x+I_WIDE[I_HEART]+BESIDE_IT,y,hr);
        x=groupStart(I_STEPS,steps);
        letter(dc,x,y,I_STEPS,I_WIDE[I_STEPS]);letters(dc,x+I_WIDE[I_STEPS]+BESIDE_IT,y,steps);
    }
    function onUpdate(screen){
        buttonsReady=false;
        var dc=canvas.on(screen);
        checkPower();
        var now=System.getTimer();var seconds=Time.now().value();
        dc.setColor(0,0);dc.clear();dc.setAntiAlias(true);
        if(!lit){metrics();rest(dc);return;}
        if(now-lastUpdate>1200 || frame%60==0){metrics();}
        lastUpdate=now;
        updateSession(now,seconds);
        if(linking){life.stage(true);pairing(dc);return;}
        direct(now,seconds);
        if(life.scene==DOWN || life.scene==UP && life.beat>3){turning(dc);return;}
        if(life.glow==0){glowArt=null;}
        var on=reading();var asks=on && cue["choices"]!=null;
        // Alone the date is behind Jolly. With a message the hint depends on the bubble, so it comes after that.
        if(!on){spell(D_WIDE,6);ends(dc,room(TOP_HALF),life.slip,0);}
        if(opened){sheet(dc);}else{drawJolly(dc);}
        if(opened){heading(dc,holdHint());drewCue();return;}
        if(on){
            comic(dc,displayText());heading(dc,holdHint());
            for(var i=0;asks && i<2;i++){option(dc,i);}
            if(life.beat-life.spoke<2){return;} // No text yet, so no view receipt.
            buttonsReady=asks && answered<0 && readyForHold();
        }else if(words!=null){bubble(dc,words);}
        else{footer(dc);}
        if(talking() && !on){return;}  // Not to be seen yet.
        drewCue();
    }
}
