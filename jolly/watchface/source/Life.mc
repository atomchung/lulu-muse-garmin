import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;

// The expressions, as numbers for the drawing in `eye` and `mouth`: thousandths of the height unit of the model.
// eye size, lid, slant, closed (1000 joy, -500 a blink, -1000 sleep), mouth width, curve, opening, round, skew, x, height,
// tongue, and for the left eye alone closed and lid. Jolly has round black eyes and a small mouth, and no brows: what it
// feels is in the lids, the mouth and the head. No line goes past the eye.
enum {E_CALM,E_SMILE,E_LAUGH,E_SMIRK,E_WOW,E_SULK,E_HOPE,E_BLANK,E_STARE,E_WINK,E_SAD,E_SLEEP,E_BLISS,E_ANGRY,E_YAWN,E_PINCH,E_EFFORT,E_DROWSY,E_SIDE,E_WOBBLE}
const FEELINGS=[
    [1000,0,0,0,50,24,0,0,0,0,0,0,0,0],
    [1000,0,0,0,60,34,0,0,0,0,0,0,0,0],
    [1000,0,0,1000,70,28,94,0,0,0,12,1000,0,0],
    [1000,0,0,0,56,30,0,0,260,14,0,0,0,220],
    [1080,0,0,0,20,0,56,1000,0,0,-12,0,0,0],
    [1000,280,0,0,34,-18,0,0,0,0,-4,0,0,0],
    [1180,0,0,0,46,28,0,0,0,0,0,0,0,0],
    [1000,0,0,0,30,0,0,0,0,0,0,0,0,0],
    [1000,220,0,0,28,0,0,0,0,0,0,0,0,0],
    [1000,0,0,0,62,32,0,0,120,0,0,0,1000,0],
    [1000,0,0,0,30,-26,0,0,0,0,-8,0,0,0],
    [1000,0,0,-1000,30,10,0,0,0,0,0,0,0,0],
    [1000,0,0,1000,56,30,0,0,0,0,0,0,0,0],
    [1000,300,280,0,34,-20,0,0,0,0,-4,0,0,0],
    [1000,0,0,-1000,38,0,92,900,0,0,-26,1000,0,0],
    [1000,0,140,-500,24,0,0,0,0,0,0,0,0,0],
    [1000,0,300,-500,30,-8,0,0,0,0,0,0,0,0],
    [1000,480,0,0,32,10,0,0,0,0,0,0,0,0],
    [1000,320,0,0,30,-4,0,0,0,16,0,0,0,0],
    [1160,0,0,0,22,-16,0,0,0,0,-4,0,0,0]];

// What a step of the plan does. See `begin` and `carryOn`.
enum {S_BE,S_DO,S_GO,S_REST,S_FEEL,S_SEE,S_HOP,S_NEAR,S_NOTE,S_DUCK,S_SET,S_AWAY,S_COME,S_HOLD,S_AT,S_LAMP,S_SHAKE}
// Where it is between living with the time and a message. See `turnover`.
enum {ALONE,SEEN,UP,WORDS,DOWN}
// What Jolly may do on its own. The same numbers in `weight` and `act`.
enum {A_LEAN,A_CHIN,A_TYPE,A_COFFEE,A_READ,A_PEEK,A_PULL,A_NEAR,A_STROLL,A_COOL,A_TAP,A_GROOVE,A_CART,A_AFAR,A_HUG,A_WAVE,A_STRETCH,A_WONDER,A_CHEER,A_DANCE,
    A_COVER,A_TEASE,A_STOMP,A_NAP,A_SAD,A_ALL}
const T_LAPTOP=0;const T_MUG=1;const T_BOOK=2;const T_CASE=3;  // the case is never by itself: Jolly has it in its hands

// Jolly without anybody's help: a body behind the time, a face drawn on top of it, and a will.
// The time is a wall of solid digits. Jolly leans on it, pulls itself up by it, hides under it, and its things stand on it.
//
// The movements form a tree that starts from standing. The first pictures of each lead into it and are played
// backwards on the way out, so any movement can follow any other, at any moment, without a jump.
// Eyes, blinks, the look and the expression run on their own and go with every picture.
class Life {
    const STEP=80;          // ms between pictures
    const PACE=4.17;        // px that the ground moves back in one picture of the walk
    const HURRY=8.34;       // and in one of it when in a hurry, which leaves out every other picture
    const PUSH=5.4;         // and in two of the walk with the case, far behind
    const OUT=-100;         // out of sight on the left, and as far on the right

    // ---- The body ----

    var art=null,dir=1;
    var places=placeTables(),where=null,whose=-1;   // the part of the table with the picture shown last
    var chain=[K_STAND],at=1,aim=[K_STAND],want=0;
    var x=227.0,y=0.0,z=0.0,vz=0.0,floor=FLOOR.toFloat(),ground=FLOOR;
    var wait=0,slow=0;      // Pictures to stand still, and the extra time for each when tired.
    var plan=[],now=null,count=0,close=false,dip=0.0;
    var tick=0;

    // ---- The time ----
    //
    // The digits stand on springs: they jump when Jolly knocks on them, sink when it hangs from them, and shake when it
    // runs into them. FishApp draws them where these say, and sets `marks`, the middle of each sign.

    const TALL=110;
    var marks=[104.0,165.0,218.0,271.0,340.0];
    // Between these both hands find a digit to lie on. A narrow time leaves less room.
    var LEFT=161,RIGHT=293;
    function mark(all){
        marks=all;
        var room=(all[all.size()-1]-all[0]).toNumber()/2-52;
        room=room<4?4:room;LEFT=227-room;RIGHT=227+room;
    }
    var up=[0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0],upV=[0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0];   // + is down
    var row=0.0,rowV=0.0,slip=0.0,slipV=0.0;
    function near(i,px,reach){var d=(marks[i]-px).abs();return d<reach?1-d/(reach+0.01):0.0;}
    function knock(px,power){for(var i=0;i<marks.size();i++){upV[i]-=power*near(i,px,62.0);}}
    function thump(power){rowV+=power;for(var i=0;i<marks.size();i++){upV[i]-=power*(i%2==0?0.8:0.5);}}
    // How far the time has sunk or jumped at `px`.
    function sunk(px){var most=0.0,by=0.0;for(var i=0;i<marks.size();i++){var k=near(i,px,60.0);if(k>most){most=k;by=up[i];}}return by;}
    function springs(){
        // With its weight on its hands the digits under them give way.
        var load=grips() && dip>9?(dip>43?1.0:dip/43)*5*pull:0.0;
        for(var i=0;i<marks.size();i++){
            var to=load>0?load*(near(i,x-61,60.0)+near(i,x+61,60.0)):0;
            upV[i]=(upV[i]+(to-up[i])*0.42)*0.74;up[i]=up[i]+upV[i];
        }
        rowV=(rowV-row*0.45)*0.72;row+=rowV;
        slipV=(slipV-slip*0.45)*0.70;slip+=slipV;
    }
    var low=0.0,sink=0.55;  // how far under the edge it wants to be, and how fast it gets there
    var pull=0;             // 1 while it hangs from the time
    const UNDER=260.0;      // all of it is under the edge
    const STOOP=150.0;      // beside a message: its hands are under the edge, and its eyes are not
    // Both hands on the time, and not on the way down behind it.
    function grips(){
        var n=top();
        return (n==K_LEANLOOK || (n==K_LEAN && at>0)) && alone && low<=94 && dip<=101 && !close;
    }
    var things=[0,0,0];     // of each T_: 0 is not here, 1 is, and 2 is an open laptop
    var bring=[false,false,false];   // goes under the edge with Jolly, or comes up with it
    var carry=0;            // T_CASE while it walks with that
    // The light in the digits. Mostly there is none. `lamp` is its color, `glow` how many pictures it still stays on.
    // It begins at the digit `first`, the one that was touched, and goes from there from one to the next.
    var lamp=0,glow=0,shone=0,first=0;
    const BACK=-98.0;       // where Jolly looks smaller: its feet are behind the upper edge of the digits
    function switchOn(color,ticks,px){
        // Another color starts from the dark, too.
        if(glow==0 || color!=lamp){shone=0;first=0;for(var i=1;i<marks.size();i++){if((marks[i]-px).abs()<(marks[first]-px).abs()){first=i;}}}
        lamp=color;glow=ticks;
    }
    // Of one digit: 0 is dark, 1 warms up or goes out, 2 is lit.
    function level(i){
        var k=(shone<glow?shone:glow)-2*(i-first).abs();
        return k<=0?0:(k<3?1:2);
    }
    // 0 to 2. It comes and goes slowly.
    function power(){var k=shone<glow?shone:glow;return k<=0?0:(k<7?1:2);}
    // In the distance, seen whole and smaller.
    function far(){var n=top();return n==K_COME || n==K_GO || n==K_FAR || n==K_CART;}

    function initialize(){Math.srand(Time.now().value()+System.getTimer());}
    function lineage(node){
        var c=[node];
        while(M_FROM[node]>=0){node=M_FROM[node];c=[node].addAll(c);}
        return c;
    }
    function top(){return chain[chain.size()-1];}
    function settled(node){var w=M_WAY[node];return w>0?w-1:(node==K_STAND?1:0);}
    function picture(){return (dir<0?M_LEFT:M_RIGHT)[top()]+at;}
    function head(node,way){aim=lineage(node);want=way;}
    // One picture nearer to `aim`. True once Jolly is there.
    function travel(){
        var turn=want!=0 && want!=dir;
        var k=0;
        while(k<chain.size() && k<aim.size() && chain[k]==aim[k] && !(turn && M_FLIP[chain[k]])){k++;}
        if(k<chain.size()){
            var node=top();
            if(at>M_WAY[node]){at=M_WAY[node];}
            at--;
            if(at<0){chain=chain.slice(0,chain.size()-1);at=settled(top());}
            return false;
        }
        if(turn){dir=want;}
        // All the way into one movement before the next that starts from it.
        if(k<aim.size() && at<M_WAY[top()]-1){at++;return false;}
        if(k<aim.size()){chain.add(aim[k]);at=0;return k==aim.size()-1 && M_WAY[aim[k]]<2;}
        if(at<M_WAY[top()]-1){at++;return at==M_WAY[top()]-1;}
        return true;
    }

    // ---- The plan: short steps, each of them simple ----

    function add(step){plan.add(step);return self;}
    function be(node,way){return add([S_BE,node,way]);}
    function play(pictures,ticks,times){return add([S_DO,pictures,ticks,times]);}
    function go(to,pace){return add([S_GO,to,pace]);}
    function rest(ticks){return add([S_REST,ticks]);}
    function feel(e){return add([S_FEEL,e]);}
    function see(px,py,ticks){return add([S_SEE,px,py,ticks]);}
    function you(ticks){return add([S_SEE,null,null,ticks]);}
    function hop(power,times){return add([S_HOP,power,times]);}
    // Broken off far away or close to the glass, it stands up from under the edge again. See `land`.
    function forget(){
        plan=[];now=null;count=0;slow=0;wait=0;vz=0.0;low=0.0;sink=0.55;pull=0;carry=0;
        if(far()){chain=[K_STAND];at=1;dip=UNDER;y=0.0;x=x<LEFT?LEFT.toFloat():(x>RIGHT?RIGHT.toFloat():x);}
        if(close){close=false;chain=[K_STAND];at=1;dip=UNDER;}
    }
    // Back on its feet after a jump or a dive that something else has cut short.
    function land(){
        var op=now==null?-1:now[0];
        if(z>0 && op!=S_HOP){z=z>9?z-9:0.0;if(z<=0){thump(3.0);}}
        if(op!=S_NEAR && dip!=low){dip=(dip-low).abs()>2?low+(dip-low)*(1-sink):low;}
    }

    function begin(){
        now=plan[0];plan=plan.slice(1,plan.size());count=0;
        var op=now[0];
        if(op==S_BE){head(now[1],now[2]);}
        else if(op==S_FEEL){feeling=tint>=0 && alone && (now[1]==E_SMILE || now[1]==E_CALM)?tint:now[1];now=null;}
        else if(op==S_SEE){look(now[1],now[2],now[3]);now=null;}
        else if(op==S_NOTE){notes=now[1];now=null;}
        else if(op==S_HOP){head(K_CHEER,0);}
        else if(op==S_HOLD){
            carry=now[1];
            if(carry==T_CASE){chain=[K_STAND,K_TURN,K_CART];at=0;}
            now=null;
        }
        // Out of sight it can be anywhere: far back on its feet, or in front and still under the edge.
        else if(op==S_AT){x=now[1].toFloat();y=now[2].toFloat();low=now[4].toFloat();sink=0.55;pull=0;dip=low;bring=[false,false,false];dir=now[3];chain=[K_STAND];at=1;now=null;}
        else if(op==S_LAMP){switchOn(now[1],now[2],x+dir*now[3]);if(now[3]!=0){knock(x+dir*now[3],14.0);rowV+=1.5;}now=null;}
        else if(op==S_SHAKE){for(var i=0;i<marks.size();i++){upV[i]+=now[1]*near(i,x,100.0);}rowV-=now[1]*0.4;now=null;}
        else if(op==S_DUCK){
            low=now[1].toFloat();sink=now[2];pull=now[3];
            // What it is going to put away it takes along.
            for(var i=0;low>72 && i<plan.size() && plan[i][0]!=S_DUCK;i++){
                if(plan[i][0]==S_SET && plan[i][2]==0){bring[plan[i][1]]=true;}
            }
        }
        else if(op==S_SET){things[now[1]]=now[2];bring[now[1]]=now[2]>0 && dip>72;now=null;}
        else if(op==S_AWAY){chain=[K_STAND,K_GO];at=0;}
        else if(op==S_COME){chain=[K_STAND,K_COME];at=0;look(null,null,40);}
        else if(op==S_GO && !close){look(now[1]<x?x-200:x+200,300,40);}
    }
    var notes=0;
    function carryOn(){
        var op=now[0];
        if(op==S_BE){wait=slow;if(travel()){now=null;}return;}
        if(op==S_DO){
            var row=now[1];
            if(count>=row.size()*now[3]){now=null;return;}
            at=row[count%row.size()];count++;wait=now[2]-1;return;
        }
        if(op==S_GO){walk();return;}
        if(op==S_HOP){leap();return;}
        if(op==S_NEAR){nearer();return;}
        if(op==S_DUCK){
            if(dip==low){if(low==0){bring=[false,false,false];}now=null;}
            return;
        }
        if(op==S_AWAY){if(at<M_COUNT[K_GO]-1){at++;}else{chain=[K_STAND,K_FAR];at=0;wait=2;now=null;}return;}
        if(op==S_COME){
            if(at<M_COUNT[K_COME]-1){at++;return;}
            // It cannot stop in time: against the digits, and they shake.
            chain=[K_STAND,K_LEAN];at=1;for(var i=0;i<marks.size();i++){upV[i]-=12*near(i,x,110.0);}
            rowV+=5.0;feeling=E_WOW;wait=3;now=null;return;
        }
        idle();
        count++;
        if(count>=now[1]){now=null;}
    }
    // The first steps and the last ones are slower. For a longer way in a hurry they are quick.
    function walk(){
        var left=now[1]-x;
        var node=carry==T_CASE?K_CART:K_WALK,quick=node==K_WALK && now[2]>1 && left.abs()>40;
        var step=quick?HURRY:(node==K_CART?PUSH:PACE);
        if(left.abs()<=step){
            x=now[1].toFloat();
            // It keeps its hands on the case.
            if(carry==T_CASE){now=null;return;}
            head(K_STAND,0);if(travel()){now=null;}return;
        }
        head(node,left>0?1:-1);
        if(top()!=node || (want!=dir)){travel();count=0;return;}
        count++;
        at=(at+(quick || node==K_CART?2:1))%M_COUNT[node];
        x+=dir*step;
        if(node==K_WALK && !quick && x>0 && x<454 && (count<4 || left.abs()<5*step)){wait=1;}
    }
    // Crouch, up, down, and the knees take it. The digits feel it too.
    function leap(){
        if(z<=0 && vz==0.0){
            if(count>=now[2]){head(K_STAND,0);if(travel()){now=null;}return;}
            if(top()!=K_CHEER){if(travel()){wait=1;}return;}
            vz=now[1];at=1;count++;
        }
        z+=vz;vz-=3.4;
        if(vz<3){at=count%2==0?2:3;}
        if(z<=0){thump(-vz*0.5);z=0.0;vz=0.0;at=4;wait=1;}
    }
    // Ducks under the edge, comes up right behind the time, so near that its face is all there is, and goes back.
    function nearer(){
        count++;
        var t=count;var stay=now[1];
        if(t<9){dip+=42;}
        else if(t==9){close=true;chain=[K_NEAR];at=0;dip=300.0;look(null,null,stay);}
        else if(t<11+stay){dip=dip.abs()<2?0.0:dip*0.62;if(t%34==20){at=t%68<34?1:0;}if(t%34==33){at=t%68<34?0:2;}}
        else if(t<20+stay){dip+=42;}
        else{close=false;chain=[K_STAND];at=1;dip=UNDER;low=0.0;sink=0.55;now=null;}
    }
    // Breathing, and the head goes where the eyes have been for a moment.
    function idle(){
        var node=top();
        if(asleep){
            if(node==K_FLOP || node==K_CHIN){at=tick%24<12?1:2;}
            return;
        }
        var base=K_STAND,turned=K_LOOK;
        if(chain.size()>1 && chain[1]==K_LEAN){base=K_LEAN;turned=K_LEANLOOK;}
        if(node!=base && node!=turned && node!=K_LOOK && node!=K_UP && node!=K_DOWN && node!=K_TILT && node!=K_SWAY){
            if(node==K_CHIN || node==K_FLOP){at=1+tick/11%2;}
            else if(node==K_SIP || node==K_HUG){at=tick/9%2;}
            else if(scene==WORDS){if(node==K_READ){at=3+tick/11%2;}else if(node==K_TYPE){at=4;}else if(node==K_COOL){at=tick/26%2;}else if(node==K_GROOVE){at=0;}}
            return;
        }
        var to=base,way=0;
        if(gazeAge>3){
            if(gx.abs()>0.55){to=turned;way=gx>0?1:-1;}
            else if(base==K_STAND && gz>0.55){to=K_UP;}
            else if(base==K_STAND && gz<-0.55){to=K_DOWN;}
        }
        if(to==base && base==K_STAND && lean!=0){to=lean.abs()==1?K_SWAY:K_TILT;way=lean>0?1:-1;}
        head(to,way);
        if((node!=to || (way!=0 && way!=dir)) || at<M_WAY[node]-1){travel();wait=1;return;}
        if(node==K_STAND){at=[1,2,1,0][tick/5%4];}
        if(node==K_LEAN){at=1+tick/9%2;}
        if(tick%45==0){lean=base==K_STAND && chance(45)?(chance(50)?1:2)*(chance(50)?1:-1):0;}
    }
    var lean=0;

    // ---- Eyes ----

    var gx=0.0,gz=0.0,toX=0.0,toZ=0.0,gazeAge=0,gazeLeft=0,gazePoint=null;
    var blinkAt=20,lids=1.0,asleep=false,asking=false;
    var feeling=E_CALM,shown=null;
    // Eyes go to a point of the dial, or to whoever looks at it.
    function look(px,py,ticks){gazePoint=px==null?null:[px,py];gazeLeft=ticks;gazeAge=0;aimEyes();}
    function headY(){return ground+y-z+dip-(close?190:(far()?(y<0?120:147):185));}
    function aimEyes(){
        // Seen from the side, you are not where the face points.
        if(gazePoint==null){toX=chain.size()>1 && chain[1]==K_TURN?-0.8*dir:0.0;toZ=0.0;return;}
        var dx=(gazePoint[0]-x)/130.0,dy=(headY()-gazePoint[1])/92.0;
        toX=dx>1?1.0:(dx<-1?-1.0:dx);toZ=dy>1?1.0:(dy<-1?-1.0:dy);
    }
    // The things there are to look at. Mostly it is you.
    function wander(){
        var r=dice()%100;
        if(scene==WORDS){
            // You are reading: its eyes are on you, now and then on the words or on what there is to choose.
            if(r<72 || saying>0){look(null,null,20+dice()%30);}
            else if(r<84 || !asking){look(227,150,7+dice()%6);}
            else{look(chance(50)?62:392,273,8+dice()%6);}
            return;
        }
        if(r<46){look(null,null,14+dice()%26);}
        else if(r<62){look(marks[dice()%marks.size()],300,10+dice()%14);}   // the time
        else if(r<70){look(chance(50)?160:290,412,8+dice()%12);}   // the numbers
        else if(r<85){look(chance(50)?30:424,220+dice()%120,8+dice()%14);}
        else{look(x+(dice()%240)-120,60+dice()%160,6+dice()%10);}
    }
    function eyes(){
        gazeAge++;gazeLeft--;
        if(gazeLeft<=0 && !asleep){wander();}
        else if(tick%4==0){aimEyes();}
        gx+=(toX-gx)*0.55;gz+=(toZ-gz)*0.55;
        blinkAt--;
        if(blinkAt<0){
            var k=-blinkAt;
            lids=k==1?0.45:(k==2?0.05:(k==3?0.55:1.0));
            if(k>3){blinkAt=chance(10)?3:32+dice()%50;}
        }
        var goal=FEELINGS[feeling];
        if(shown==null){shown=[];for(var j=0;j<goal.size();j++){shown.add(goal[j].toFloat());}}
        for(var i=0;i<goal.size();i++){shown[i]=shown[i]+(goal[i]-shown[i])*0.38;}
    }

    // ---- The will ----

    var energy=0.7,company=0.5,temper=0.0;   // 0 to 1
    var recent=[-1,-1,-1,-1,-1],opened=0,held=0,heldAt=0,steps=0,minute=-1,alone=true;
    // The low digits of a simple generator repeat too soon.
    function dice(){return (Math.rand()/113)&0xFFFFF;}
    function chance(percent){return dice()%100<percent;}
    function between(a,b){return a+dice()%(b-a+1);}
    // How awake it is at this hour.
    function daylight(hour){
        if(hour<6 || hour>=23){return 0.08;}
        if(hour<8){return 0.45;}
        if(hour<13){return 0.85;}
        if(hour<15){return 0.5;}
        if(hour<21){return 0.8;}
        return 0.38;
    }
    // How much it feels like something now.
    function weight(a){
        var e=energy,tired=1-energy;
        if(a==A_LEAN){return 14;}
        if(a==A_CHIN){return 5+12*tired;}
        if(a==A_TYPE){return 14*e;}
        if(a==A_COFFEE){return 12;}
        if(a==A_READ){return 10;}
        if(a==A_PEEK){return 15*e;}
        if(a==A_PULL){return 14*e;}
        if(a==A_NEAR){return (8+4*company)*e;}
        if(a==A_STROLL || a==A_CART || a==A_AFAR){return 10*e;}
        if(a==A_TAP){return 6*e;}
        if(a==A_COOL || a==A_HUG || a==A_GROOVE || a==A_CHEER || a==A_DANCE || a==A_COVER){return 8*e;}
        if(a==A_WAVE){return 6*(1-company);}
        if(a==A_STRETCH){return 5+7*tired;}
        if(a==A_WONDER || a==A_TEASE){return 5;}
        if(a==A_STOMP){return opened>150 && held==0?6:1;}
        if(a==A_NAP){return tired>0.7?160*tired:0;}
        return System.getSystemStats().battery<15?8:0;   // sad
    }
    function decide(){
        if(recent[4]==A_NAP){energy=0.7;}   // slept well
        var all=0.0;var w=new [A_ALL];var like=-1;
        if(liking!=null){like=[K_WAVE,K_CHEER,K_COVER,K_STRETCH,K_STOMP,K_SIP,K_READ,K_TYPE,K_GROOVE,K_COOL,K_HUG,K_CHIN,K_SWAY,K_THINK,K_HIPS,K_SAD].indexOf(liking);}
        if(like>=0){like=[A_WAVE,A_CHEER,A_COVER,A_STRETCH,A_STOMP,A_COFFEE,A_READ,A_TYPE,A_GROOVE,A_COOL,A_HUG,A_CHIN,A_DANCE,A_WONDER,A_TEASE,A_SAD][like];}
        for(var a=0;a<A_ALL;a++){
            w[a]=weight(a).toFloat();
            for(var i=0;i<recent.size();i++){if(recent[i]==a){w[a]=0.0;}}
            if(a==like && recent[4]!=a && recent[3]!=a){w[a]=50.0;}
            all+=w[a];
        }
        var r=(dice()%10000)/10000.0*all;
        var pick=0;
        while(pick<A_ALL-1 && r>=w[pick]){r-=w[pick];pick++;}
        recent=recent.slice(1,recent.size()).add(pick);
        energy-=0.02;if(energy<0.05){energy=0.05;}
        act(pick);
    }
    function duck(to){return add([S_DUCK,to,0.55,0]);}
    // By its arms: up or down at its own pace, with all its weight on the time.
    function haul(to,pace){return add([S_DUCK,to,pace,1]);}
    // Under the edge, and up again with something, or without it.
    function under(){return duck(UNDER);}
    // Somewhere else, while nobody sees it.
    function pop(at){return add([S_AT,at,0,1,UNDER]);}
    function set(thing,how){return add([S_SET,thing,how]);}
    function hold(thing){return add([S_HOLD,thing]);}
    function shake(power){return add([S_SHAKE,power]);}
    // Its color, how long, and how far from Jolly the knock is that turns it on.
    function lights(color,ticks,reach){return add([S_LAMP,color,ticks,reach]);}
    function rests(){return be(K_LEAN,0);}
    function away(){if(things[T_LAPTOP]>0){under().set(T_LAPTOP,0).rests().duck(0);}return self;}
    function edge(side){return side>0?454-OUT:OUT;}
    function sips(n){
        for(var i=0;i<n;i++){feel(E_BLISS).play([2],2,1).play([3],3,1).play([4],7,1).play([3,2],2,1).feel(E_SMILE).play([5],9,1).play([0,1],6,1);}
        return self;
    }
    // Pulls itself up by the time until its arms give out.
    function pulls(n){
        feel(E_EFFORT);
        for(var i=0;i<n;i++){haul(32,0.16).rest(3).haul(79,0.35).rest(4);}
        return feel(E_WOBBLE).haul(47,0.10).rest(5).feel(E_WOW).shake(-9).under().rest(between(2,6)).rests().duck(71).feel(E_SIDE).you(40).rest(18).feel(E_LAUGH).duck(0).rest(14).feel(E_SMILE).rest(10);
    }
    function act(a){
        asleep=false;notes=0;slow=0;
        var side=chance(50)?1:-1;
        if(a==A_LEAN){
            feel(E_CALM).rests().rest(between(26,50));
            if(chance(60)){feel(E_WOW).see(side>0?424:30,130,20).rest(18).feel(E_SMILE).you(16).rest(14);}
        }else if(a==A_CHIN){
            feel(E_DROWSY).be(K_CHIN,0).rest(between(40,70)).feel(E_BLISS).rest(20).rests().feel(E_SMILE).rest(8);
        }else if(a==A_TYPE){
            feel(E_CALM).see(227,330,20).rest(6).go(227,1);
            under().set(T_BOOK,0).set(T_LAPTOP,2).be(K_TYPE,0).feel(E_SMILE).duck(0).you(20).play([4],8,1).feel(E_CALM).see(227,300,200);
            play([0,1],2,between(8,12)).feel(E_BLISS).add([S_NOTE,1]);
            play([2,2,0,3,3,1],2,between(3,5)).add([S_NOTE,0]).feel(E_CALM).see(227,300,200).play([0,1],1,between(10,16)).feel(E_WOW).play([4],6,1).feel(E_LAUGH).you(40).play([4],14,1).feel(E_WINK).play([4],8,1);
            feel(E_CALM).see(227,300,60).play([0,1,0,1,1,0],2,2).set(T_LAPTOP,1).feel(E_BLISS).play([4],10,1);
            under().set(T_LAPTOP,0).rests().feel(E_SMILE).duck(0).you(20).rest(12);
        }else if(a==A_COFFEE){
            if(things[T_MUG]==0){feel(E_DROWSY).rests().rest(10);under().set(T_MUG,1).feel(E_HOPE).duck(0).see(marks[0],230,30).rest(14);}
            else{rests().see(marks[0],230,20).rest(10);}
            under().set(T_MUG,0).be(K_SIP,0).feel(E_BLISS).duck(0).rest(14);
            sips(between(1,2));
            feel(E_SMILE).you(30).play([5],14,1).under().set(T_MUG,1).rests().duck(0).rest(12);
        }else if(a==A_READ){
            away().under().set(T_BOOK,0).be(K_READ,0).feel(E_CALM).duck(0).see(227,330,300);
            play([0,0,1,1],7,2).play([2],4,1).play([0,1],8,2).feel(E_LAUGH).play([4,3,4,3],3,2).feel(E_SMILE).you(30).play([3],14,1).see(227,330,90).feel(E_CALM).play([0,1],8,2);
            under().set(T_BOOK,1).rests().feel(E_SMILE).duck(0).rest(14);
        }else if(a==A_PEEK){
            feel(E_HOPE).rests().duck(71).you(200).rest(between(14,22)).under().pop(x>227?LEFT:RIGHT).rest(between(1,5)).rests().duck(71).rest(between(8,14));
            under().pop(between(210,244)).rest(between(2,6)).rests().duck(71).rest(8);
            feel(E_LAUGH).duck(0).hop(8.0,1).rests().feel(E_SMILE).rest(12);
        }else if(a==A_PULL){
            feel(E_HOPE).rests().see(227,300,30).rest(8).feel(E_SMIRK).you(20).rest(6).haul(83,0.2).rest(5);pulls(between(1,3));
        }else if(a==A_NEAR){
            go(between(214,240),1).feel(E_BLANK).rests().you(90).add([S_NEAR,between(36,60)]).rests().feel(E_SMILE).rest(12);
        }else if(a==A_STROLL){
            // Out on one side, and in again on the other.
            feel(E_CALM).go(edge(side),1).rest(0).add([S_AT,edge(-side),0,side,0]).feel(E_LAUGH).go(227,2).shake(-9).rests().feel(E_SMILE).you(20).rest(12);
        }else if(a==A_COOL){
            under().be(K_COOL,0).feel(E_SMIRK).duck(0).you(80).play([0],16,1).play([1],12,1).play([0],8,1).play([2],8,1).feel(E_WINK).play([3],14,1).feel(E_SMIRK).play([2],3,1).play([0],14,1);
            under().rests().feel(E_SMILE).duck(0).rest(10);
        }else if(a==A_TAP){
            // A knock, and for a moment there is light in the digits.
            feel(E_SMIRK).rests().see(x+side*60,280,40).rest(8);
            be(K_TAP,side).play([0],4,1).play([1],1,1).lights(0,80,60).feel(E_WOW).play([1],3,1).play([2],9,1);
            rests().feel(E_LAUGH).you(30).rest(16).feel(E_SMILE).rest(10);
        }else if(a==A_GROOVE){
            away().under().be(K_GROOVE,0).feel(E_CALM).duck(0).play([0],7,1).feel(E_BLISS).add([S_NOTE,1]).lights(1,130,0);
            for(var i=between(3,5);i>0;i--){play([1,1],2,1).shake(-3.0).play([2,3],2,1).shake(-3.0).play([3,2],2,1);}
            feel(E_LAUGH).play([4,4,2,5,5,2],2,4);
            add([S_NOTE,0]).feel(E_SMILE).you(40).play([0],16,1);
            under().rests().duck(0).rest(12);
        }else if(a==A_CART){
            // Behind the time, where there is room: in on one side with all its weight on the bar, and out on the other.
            var out=side>0?-60:514,over=side>0?514:-60;
            away().under().add([S_AT,out,BACK,side,0]).hold(T_CASE).feel(E_EFFORT).go(between(190,240),1).feel(E_WOW).you(40).rest(8).feel(E_SMILE).rest(14).feel(E_SMIRK).go(over,1).hold(0);
            pop(between(LEFT,RIGHT)).feel(E_LAUGH).rests().duck(0).you(30).rest(14).feel(E_SMILE).rest(8);
        }else if(a==A_AFAR){
            away().feel(E_CALM).go(227,1).feel(E_SMIRK).you(16).rest(8).be(K_BACK,side).add([S_AWAY]);
            play([0],2,1).feel(E_HOPE).you(80).play([1],between(6,12),1).feel(E_LAUGH).play([2,3],3,3).play([1],6,1).add([S_COME]);
            rests().rest(4).feel(E_LAUGH).you(30).rest(16).feel(E_SMILE).rest(8);
        }else if(a==A_HUG){
            away().under().be(K_HUG,0).feel(E_EFFORT).duck(0).you(60).rest(6).feel(E_SMILE).rest(14).feel(E_LAUGH).play([1,2,2,1,0],3,2).feel(E_WINK).play([1],12,1).feel(E_SMILE);
            under().rests().duck(0).rest(12);
        }else if(a==A_WAVE){greet();}
        else if(a==A_STRETCH){
            feel(E_DROWSY).be(K_STRETCH,0).play([0],3,1).feel(E_YAWN).play([1,2],3,1).play([3,3,2,4,4,2],3,1).play([5],3,1).rests().feel(E_BLISS).rest(6).feel(E_SMILE).rest(10);
        }else if(a==A_WONDER){
            feel(E_BLANK).be(K_THINK,0).see(side>0?60:394,120,24).rest(18).be(K_SCRATCH,0).feel(E_SIDE).play([1,2,1,3],2,3).rests().feel(E_WOW).rest(6).feel(E_SMILE).you(20).rest(12);
        }else if(a==A_CHEER){
            feel(E_LAUGH).you(30).hop(10.0,between(2,3)).rests().feel(E_SMILE).rest(12);
        }else if(a==A_DANCE){
            feel(E_BLISS).add([S_NOTE,1]);
            for(var i=0;i<between(3,5);i++){be(K_SWAY,1).play([1],3,1).be(K_SWAY,-1).play([1],3,1);}
            add([S_NOTE,0]).feel(E_LAUGH).hop(9.0,1).rests().feel(E_SMILE).you(16).rest(10);
        }else if(a==A_COVER){
            feel(E_CALM).you(80).be(K_COVER,0).play([1,1,2],3,between(2,4)).feel(E_SMIRK).play([3],8,1).play([1],6,1).feel(E_LAUGH).play([3,0],2,1).be(K_STAND,0).hop(9.0,1).rests().rest(8);
        }else if(a==A_TEASE){
            feel(E_SULK).you(40).be(K_HIPS,0).rest(10).feel(E_SIDE).be(K_LOOK,side).play([2],14,1).feel(E_SMIRK).rest(4).be(K_HIPS,0).you(30).rest(8).feel(E_WINK).rest(8).rests().feel(E_SMILE).rest(10);
        }else if(a==A_STOMP){
            feel(E_ANGRY).you(50).be(K_HIPS,0).rest(6);stomps(3).be(K_HIPS,0).feel(E_SULK).rest(12).rests().feel(E_SMIRK).rest(8);
        }else if(a==A_NAP){
            slow=1;feel(E_DROWSY).be(K_RUB,0).play([1,2,1,3],2,3).be(K_FLOP,0).feel(E_SLEEP).rest(between(200,400)).feel(E_WOW).shake(-6).rests().rest(8).feel(E_DROWSY).rest(10);
        }else{
            feel(E_SAD).be(K_SAD,0).play([2,3],8,2).play([4],14,1).you(14).play([2],8,1).rests().feel(E_CALM).rest(8);
        }
    }
    function stomps(n){
        be(K_STOMP,0);
        for(var i=0;i<n;i++){play([0,1,1],1,1).shake(-5).play([2,2],1,1);}
        return self;
    }
    // One of seven ways, and never the last one again.
    var greeted=0;
    function greet(){
        var r=(greeted+between(1,6))%7;greeted=r;
        you(60);
        if(r==0 || r==5){feel(E_LAUGH).be(K_WAVE,0).play([1,2,3,4,5],1,between(3,5));}
        else if(r==1){feel(E_LAUGH).hop(10.0,1);}
        else if(r==2){feel(E_SMILE).be(K_TILT,1).play([1],9,1).feel(E_WINK).be(K_TILT,-1).play([1],8,1);}
        else if(r==3){duck(71).rest(6).duck(0).feel(E_WINK).hop(8.0,1);}
        else if(r==4){be(K_GASP,0).feel(E_LAUGH).play([1,2,1,3],3,2);}
        else{feel(E_BLISS).add([S_NOTE,1]).be(K_SWAY,1).play([1],5,1).be(K_SWAY,-1).play([1],5,1).be(K_SWAY,1).play([1],5,1).add([S_NOTE,0]);}
        return rests().rest(4).feel(E_SMILE).rest(12);
    }
    // Held. Where, and how often lately, makes the difference.
    function touch(px,py,time){
        if(time-heldAt>12000){held=0;}
        held++;heldAt=time;company=1.0;
        if(close){feeling=chance(50)?E_LAUGH:E_WOW;look(null,null,60);return;}
        var wasAsleep=asleep || (feeling==E_SLEEP && alone);
        forget();asleep=false;notes=0;
        energy+=0.12;if(energy>1){energy=1.0;}
        var off=px==null?0:(px-x).abs();
        if(wasAsleep){look(null,null,40);feeling=E_WOW;shake(-6).rests().be(K_RUB,0).feel(E_DROWSY).play([1,2,1,3],2,2).rests().feel(E_SMILE).rest(12);return;}
        // On the digits themselves: they jump, with light in them, and Jolly wonders who did that.
        if(alone && py!=null && py>TABLE-TALL+16 && py<TABLE+12 && held<5){
            for(var i=0;i<marks.size();i++){upV[i]-=11*near(i,px,40.0);}
            switchOn(0,70,px);
            feeling=E_WOW;look(px,280,14);
            rests().rest(10).you(24).feel(E_LAUGH).rest(12).feel(E_SMILE).rest(8);return;
        }
        if(off>95){  // beside it: what is there?
            look(px,py,30);feeling=E_WOW;
            rest(3).go(px<LEFT?LEFT:(px>RIGHT?RIGHT:px),2).feel(E_BLANK).see(px,py,14).rest(10).rests().feel(E_SMILE).you(24).rest(8);
            return;
        }
        look(null,null,40);
        if(held>=5){feeling=E_ANGRY;be(K_HIPS,0);stomps(2).be(K_HIPS,0).feel(E_SULK).be(K_STAND,0).go(x>227?LEFT:RIGHT,2).be(K_HIPS,0).feel(E_SIDE).rest(20);return;}
        if(px!=null && py<headY()-35){  // on the head
            feeling=E_BLISS;be(K_TILT,px<x?-1:1).play([1],8,1).be(K_TILT,px<x?1:-1).play([1],8,1).rests().feel(E_SMILE).rest(10);return;
        }
        var r=(held+dice())%5;
        if(r==0){greet();}
        else if(r==1){feeling=E_LAUGH;hop(10.0,2).rests().feel(E_SMILE).rest(10);}
        else if(r==2){feeling=E_WOW;be(K_GASP,0).feel(E_LAUGH).play([1,2,1,3],3,2).rests().rest(8);}
        else if(r==3){feeling=E_WINK;under().rest(2).pop(between(LEFT,RIGHT)).rests().feel(E_LAUGH).duck(0).rest(8);}
        else{act(A_COVER);}
    }

    // ---- When you look ----

    var leftAt=null,here=false,opening=7;
    // It has been doing something all along. You see where that has led.
    function wake(seconds,hour){
        var was=here;here=true;
        if(was || (leftAt!=null && (seconds-leftAt).abs()<3)){return;}
        forget();tick=0;opened=0;z=0.0;vz=0.0;dip=0.0;close=false;notes=0;lean=0;
        scene=ALONE;alone=true;lift=0;small=0;saying=0;answer=null;part=null;floor=FLOOR.toFloat();ground=FLOOR;
        var gap=leftAt==null?99999:seconds-leftAt;
        if(gap<0){gap=99999;}
        var day=daylight(hour);
        if(gap>20){
            energy=day+(dice()%30-15)/100.0;
            if(energy<0.05){energy=0.05;}if(energy>1){energy=1.0;}
            company=company*(gap>1800?0.2:0.7);
        }
        if(gap<=20){look(null,null,24);feel(E_SMILE).rest(12);return;}   // still here
        fresh();
        if(energy<0.25){
            chain=lineage(K_FLOP);at=1;feeling=E_SLEEP;asleep=true;gazeLeft=9999;rest(9999);return;
        }
        // Never the same twice in a row.
        var r=(opening+between(1,10))%11;
        // With something to say it is not far away.
        if(expected){r=[0,1,3,10][between(0,3)];}
        opening=r;
        open(r,chance(50)?1:-1);
    }
    var expected=false;
    function fresh(){
        things=[0,0,0];bring=[false,false,false];glow=0;plan=[];now=null;
        asleep=false;feeling=E_CALM;shown=null;chain=[K_STAND];at=1;y=0.0;x=227.0;dir=1;
    }
    function open(r,side){
        if(r==0){chain=lineage(K_TYPE);at=0;things[T_LAPTOP]=2;look(227,300,60);add([S_NOTE,1]).play([2,2,0,3,3,1],2,2).add([S_NOTE,0]).feel(E_WOW).play([4],6,1).feel(E_SMILE).you(40).play([4],14,1).set(T_LAPTOP,1).play([4],8,1);away();under().set(T_LAPTOP,0).rests().duck(0).rest(10);return;}
        if(r==1){chain=lineage(K_READ);at=0;look(227,330,60);play([0,1],6,1).feel(E_WOW).you(40).play([3],6,1).feel(E_SMILE).play([3,4],7,1).under().set(T_BOOK,1).rests().duck(0).rest(10);return;}
        if(r==2){low=UNDER;dip=low;things[T_MUG]=1;chain=[K_STAND,K_LEAN];at=1;rest(between(5,9)).feel(E_HOPE).you(60).duck(71).rest(12).feel(E_LAUGH).duck(0).rest(12);return;}
        if(r==3){chain=lineage(K_SIP);at=0;feeling=E_BLISS;sips(1).feel(E_WOW).you(40).play([0],5,1).feel(E_SMILE).play([5],10,1).under().set(T_MUG,1).rests().duck(0).rest(10);return;}
        if(r==4){chain=[K_STAND,K_LEAN];at=1;low=79.0;dip=low;pull=1;look(null,null,60);pulls(2);return;}
        if(r==5){chain=lineage(K_FLOP);at=1;feeling=E_SLEEP;gazeLeft=20;rest(between(12,18)).feel(E_WOW).you(50).shake(-6).rests().rest(5);greet();return;}
        if(r==6){
            chain=lineage(K_GROOVE);at=1;feeling=E_BLISS;notes=1;lights(1,60,0).play([1,1,2,3,3,2],2,2).add([S_NOTE,0]).feel(E_WOW).you(40).play([2],6,1).feel(E_LAUGH).play([4,4,2,5,5,2],2,2);
            feel(E_SMILE).play([0],10,1).under().rests().duck(0).rest(10);return;
        }
        if(r==7){
            x=227.0-side*between(70,120);y=BACK;dir=side;carry=T_CASE;chain=lineage(K_CART);at=between(0,9);feeling=E_EFFORT;
            go(between(196,250),1).feel(E_WOW).you(40).rest(8).feel(E_LAUGH).rest(8).go(side>0?514:-60,1).hold(0).pop(227).rests().duck(0).you(30).rest(14);return;
        }
        if(r==8){
            chain=[K_STAND,K_FAR];at=1;look(60,200,10);
            rest(between(6,10)).feel(E_WOW).you(80).rest(4).feel(E_LAUGH).play([2,3],3,3).add([S_COME]).rests().rest(4).feel(E_LAUGH).you(30).rest(16);return;
        }
        if(r==9){x=side>0?-60.0:514.0;dir=side;feeling=E_LAUGH;go(227,2).shake(-9).rests().feel(E_WOW).you(40).rest(4).feel(E_SMILE).rest(16);return;}
        chain=[K_STAND,K_LEAN];at=1;look(60,150,12);rest(12).feel(E_WOW).you(40).rest(4);greet();
    }
    function leave(seconds){if(here){leftAt=seconds;}here=false;}
    function step(minuteNow){
        tick++;opened++;shone++;
        if(glow>0){glow--;}
        eyes();springs();
        if((floor-ground).abs()>0.5){ground+=((floor-ground)*0.4).toNumber();if((floor-ground).abs()<3){ground=floor.toNumber();}}
        // It hears the minute go by.
        if(minute!=minuteNow){
            // The new digit drops into its place.
            if(minute>=0){
                up[marks.size()-1]=-70.0;
                if(alone && !asleep && now!=null && now[0]==S_REST){look(marks[marks.size()-1],290,22);}
            }
            minute=minuteNow;
        }
        if(saying>0){saying--;}
        if(answer!=null && scene==WORDS){thinking--;if(thinking<=0){
            var a=answer;answer=null;speak(a[0],a[1],a[2]);
            // What it has fetched for you it keeps.
            if(THINGS_TO_DO.indexOf(a[0])>=0){back=a[0];}
        }}
        if(scene==SEEN || scene==UP || scene==DOWN){turnover();return;}
        beat++;
        land();
        if(wait>0){wait--;return;}
        if(now==null){
            if(plan.size()==0){if(part!=null){again();}else if(!alone){rest(40);}else{decide();}}
            while(plan.size()>0 && now==null){begin();}
        }
        if(now!=null){
            asleep=feeling==E_SLEEP && now[0]==S_REST;
            carryOn();
        }
    }

    // ---- Between the time and a message ----
    //
    // The words need the room of the time. Jolly sees you, goes under the edge with whatever it has in its hands, comes up
    // with the time over its head and throws it to the top. When the words are gone the time falls down again, and Jolly
    // is back behind it with what it was doing.

    // The movements with something in its hands or on its head, and those that it goes back to after a message.
    const WITH_A_THING=[K_TYPE,K_SIP,K_HUG,K_READ,K_COOL,K_GROOVE];
    const THINGS_TO_DO=[K_TYPE,K_SIP,K_HUG,K_READ,K_COOL,K_GROOVE,K_CHIN,K_FLOP];
    var scene=ALONE,beat=0,pause=0;
    var lift=0,small=0;         // of the time: px above the table, and 0 large, 1 on its way, 2 at the top
    var takes=K_STAND,back=K_STAND;   // what it comes up with, and what it goes back to
    const CARRY=142;            // the digits lie on its hands when it is this far under
    function meet(ticks,node){
        back=THINGS_TO_DO.indexOf(top())>=0?top():(liking!=null && THINGS_TO_DO.indexOf(liking)>=0?liking:K_LEAN);
        takes=WITH_A_THING.indexOf(node)>=0?node:K_STAND;
        forget();asleep=false;notes=0;part=null;
        scene=SEEN;beat=0;pause=dip>150?0:ticks;spoke=0;
        feeling=E_WOW;look(null,null,60);
        // The light in the digits says that there is something for you.
        if(ticks>0){switchOn(0,60,0);}
    }
    function release(){
        forget();notes=0;part=null;saying=0;answer=null;
        scene=DOWN;beat=0;small=1;lift=170;feeling=E_WOW;look(227,60,8);
    }
    // At once, also when somebody cannot wait.
    function arrive(){while(scene==SEEN || scene==UP || scene==DOWN){turnover();}}
    function turnover(){
        beat++;
        if(z>0){z=z>9?z-9:0.0;}
        if(scene==SEEN){if(beat>=pause){scene=UP;beat=0;}return;}
        if(scene==UP){
            if(beat<4){
                for(var i=0;i<3;i++){bring[i]=true;}
                dip=[40.0,120.0,230.0][beat-1];if(beat==1){thump(-3.0);}
                return;
            }
            if(beat==4){
                things=[0,0,0];bring=[false,false,false];alone=false;
                x=227.0;y=0.0;z=0.0;low=0.0;floor=BESIDE.toFloat();ground=BESIDE;
                chain=takes==K_STAND?[K_STAND,K_STRETCH]:lineage(takes);at=takes==K_STAND?2:0;feeling=E_EFFORT;
            }
            if(beat<8){dip=[126.0,74.0,26.0,0.0][beat-4];lift=dip<CARRY?CARRY-dip:0;return;}
            small++;feeling=E_LAUGH;
            if(takes==K_STAND){at=small==1?1:5;}
            if(small==2){scene=WORDS;beat=0;glow=0;}
            return;
        }
        // The time comes down, and Jolly gets out of its way.
        if(beat<4){small=beat==1?1:0;lift=[170,120,46][beat-1];dip=[8.0,84.0,190.0][beat-1];return;}
        scene=ALONE;alone=true;small=0;lift=0;dip=230.0;floor=FLOOR.toFloat();ground=FLOOR;
        thump(-9.0);look(null,null,30);amid(back);
    }
    // In the middle of something, as if it had never stopped.
    function amid(node){
        chain=lineage(node);at=0;dir=1;feeling=E_SMILE;
        if(node==K_SIP){play([0,1],7,1);sips(1).under().set(T_MUG,1).rests().duck(0).rest(10);}
        else if(node==K_READ){you(12).play([3],10,1).feel(E_CALM).see(227,330,200).play([0,1],8,3).play([2],4,1).play([0,1],8,3).under().set(T_BOOK,1).rests().feel(E_SMILE).duck(0).rest(14);}
        else if(node==K_TYPE){
            things[T_LAPTOP]=2;bring[T_LAPTOP]=true;
            you(12).play([4],10,1).feel(E_CALM).see(227,300,200).play([0,1],2,12).feel(E_BLISS).play([2,2,0,3,3,1],2,3).feel(E_CALM).play([0,1],2,10).feel(E_SMILE).you(30).set(T_LAPTOP,1).play([4],10,1);
            under().set(T_LAPTOP,0).rests().duck(0).rest(12);
        }
        else if(node==K_GROOVE){feel(E_BLISS).add([S_NOTE,1]).play([1,1,2,3,3,2],2,4).add([S_NOTE,0]).feel(E_SMILE).you(30).play([0],12,1).under().rests().duck(0).rest(10);}
        else if(node==K_HUG){play([0,1],8,2).feel(E_LAUGH).play([1,2,2,1,0],3,1).feel(E_SMILE).play([0],10,1).under().rests().duck(0).rest(10);}
        else if(node==K_COOL){feel(E_SMIRK).play([0],16,1).play([1],12,1).play([0],8,1).under().rests().feel(E_SMILE).duck(0).rest(10);}
        else if(node==K_CHIN || node==K_FLOP){at=1;feel(node==K_FLOP?E_SLEEP:E_DROWSY).rest(node==K_FLOP?260:60).rests().feel(E_SMILE).rest(8);asleep=node==K_FLOP;}
        else{chain=[K_STAND,K_LEAN];at=1;you(20).rest(16);}
    }
    // A line: the mouth goes with it, one movement goes with it, and then Jolly is quiet and has its eyes on you.
    var saying=0,spoke=0,answer=null,thinking=0;
    const SOUNDS=[14,58,30,70,8,48,24,64,0,40];
    function speak(node,e,ticks){
        forget();notes=0;saying=ticks;floor=beside(node);
        feeling=e;look(null,null,ticks+20);
        if(WITH_A_THING.indexOf(node)>=0 && top()!=node){
            // What it needs for that it gets from under the edge, once it has said so. What it holds comes up with its hands,
            // so its eyes stay with you. What it wears it cannot put on before them.
            var deep=node==K_COOL || node==K_GROOVE?UNDER:STOOP;
            for(var i=0;i<2;i++){be(K_DOWN,0).rest(1).be(K_STAND,0).rest(ticks/2-5<1?1:ticks/2-5);}
            add([S_DUCK,deep,deep==UNDER?0.8:0.5,0]).be(node,0).feel(E_LAUGH).duck(0).rest(8).feel(e);
        }
        part=[node,e];again();part=null;feeling=e;
        if(WITH_A_THING.indexOf(node)<0 && node!=K_CHIN && node!=K_FLOP){be(K_STAND,0);}
        add([S_NOTE,0]);
    }
    // You have chosen. It looks at that first, and then it has something to say.
    function reply(px,node,e,ticks){
        forget();notes=0;saying=0;feeling=E_WOW;look(px,273,6);
        answer=[node,e,ticks];thinking=5;
    }

    // ---- With a message, or a mood that Muse chose ----

    // A mood is a liking. Jolly begins with it when the wrist comes up, comes back to it more often than to anything
    // else, and its face goes with it. All the rest of its life goes on. Only asleep is asleep.
    var liking=null,tint=-1;
    function favour(node,e,begin){
        liking=node;tint=e==E_LAUGH || e==E_WINK?E_SMILE:(e==E_WOW?E_HOPE:e);
        if(node==K_FLOP){if(begin){fresh();amid(node);}part=[node,e];return;}
        if(!begin || node==K_STAND){return;}
        var r=[K_TYPE,K_READ,K_SIP,K_GROOVE].indexOf(node);
        if(r>=0){fresh();open([0,1,3,6][r],1);}
        else if(WITH_A_THING.indexOf(node)>=0){fresh();amid(node);}
        else{perform(node,e);}
    }
    function indifferent(){liking=null;tint=-1;}

    // Beside a message Jolly stands between the choices, all of it to be seen, and does what it is asked to.
    const BESIDE=451;
    const LOWER=467;        // with its arms up, so that they stay under the words
    function beside(node){return (node==K_CHEER || node==K_STRETCH?LOWER:BESIDE).toFloat();}
    function stage(talking){
        scene=talking?WORDS:ALONE;beat=99;spoke=0;lift=0;small=talking?2:0;
        floor=(talking?BESIDE:FLOOR).toFloat();
        if(tick<2){ground=floor.toNumber();}
        if(alone==!talking){return;}
        alone=!talking;
        forget();asleep=false;notes=0;things=[0,0,0];
        if(talking){y=0.0;if((x-227).abs()>2){go(227,2);}else{x=227.0;}}
    }
    // What a hold, or a line, sets off. It is played once, then Jolly lives on as it likes. Asleep it stays asleep.
    var part=null;
    var played=false;
    function perform(node,e){forget();notes=0;played=false;part=[node,e];if(!alone){floor=beside(node);}again();}
    function free(){forget();part=null;notes=0;}
    function changeFeeling(e){feeling=e;if(part!=null){part[1]=e;}}
    function again(){
        var node=part[0];var side=chance(50)?1:-1;
        if(alone && played && node!=K_FLOP){part=null;decide();return;}
        played=true;
        asleep=false;feeling=part[1];look(null,null,60);
        if((x-227).abs()>2){go(227,2);}else{x=227.0;}
        if(node==K_CHEER){(alone?hop(10.0,2):be(node,0).play([1,2,3,2,3,4],2,1)).be(alone?K_LEAN:K_STAND,0).rest(between(20,34));}
        else if(node==K_WAVE){be(node,0).play([1,2,3,4,5],1,4).be(alone?K_LEAN:K_STAND,0).rest(between(20,34));}
        else if(node==K_STRETCH){be(node,0).play([1,2],3,1).play([3,3,2,4,4,2],3,1).play([5],3,1).be(alone?K_LEAN:K_STAND,0).rest(between(40,60));}
        else if(node==K_COVER){be(node,0).play([1,1,2],3,3).play([3],10,1).play([1],6,1).play([3],14,1).be(alone?K_LEAN:K_STAND,0).rest(between(20,34));}
        else if(node==K_STOMP){be(K_HIPS,0).rest(4);stomps(3).be(K_HIPS,0).rest(between(30,44));}
        else if(node==K_STAND){be(alone?K_LEAN:K_STAND,0).rest(60);}
        else if(node==K_SWAY){for(var i=0;i<4;i++){be(node,side).play([1],5,1).be(node,-side).play([1],5,1);}}
        else if(node==K_FLOP || node==K_CHIN){be(node,side).rest(90);}
        else if(node==K_GROOVE){
            if(alone && things[T_LAPTOP]>0){away();}
            if(alone && top()!=K_GROOVE){under().be(node,0).duck(0);}else{be(node,0);}
            add([S_NOTE,1]);for(var i=0;i<6;i++){play([1,1],2,1).shake(-3.0).play([2,3],2,1).shake(-3.0).play([3,2],2,1);}
            play([4,4,2,5,5,2],2,3).play([0],10,1);
        }
        else if(alone && [K_SIP,K_TYPE,K_READ,K_COOL,K_HUG].indexOf(node)>=0){
            act(node==K_SIP?A_COFFEE:(node==K_TYPE?A_TYPE:(node==K_READ?A_READ:(node==K_HUG?A_HUG:A_COOL))));
        }
        else if(node==K_SIP){be(node,0).play([0,1],7,2).play([2],2,1).play([3],3,1).play([4],7,1).play([3,2],2,1).play([5],9,1);}
        else if(node==K_TYPE){be(node,0).play([0,1],2,8).play([2,2,3,3],2,3).play([4],9,1).play([0,1],1,12);}
        else if(node==K_READ){be(node,0).play([0,1],8,3).play([2],4,1).play([0,1],8,2).play([3],12,1);}
        else if(node==K_COOL){be(node,0).play([0],20,1).play([1],12,1).play([0],10,1).play([2],6,1).play([3],12,1).play([2],3,1);}
        else if(node==K_HUG){be(node,0).play([0,1],8,3).play([2],5,1).play([1,0],6,1);}
        else{
            // Held on purpose: `rest` would let the head follow the eyes.
            var last=M_COUNT[node]-1;var before=last>0?last-1:0;
            be(node,side).play([last,before,last,last],14,2);
        }
    }

    // ---- Drawing ----

    var bitmap,last=-1;
    function short(v){v=v&65535;return v>32767?v-65536:v;}
    function byte(v,shift){v=(v>>shift)&255;return v>127?v-256:v;}
    function draw(dc){
        if(shown==null){eyes();}
        var i=picture();
        if(where==null || whose!=i/PART){where=null;art=null;whose=i/PART;where=WatchUi.loadResource(places[whose]);art=movePictures(whose);}
        if(last!=i || bitmap==null){bitmap=null;bitmap=WatchUi.loadResource(art[i%PART]);last=i;}
        var n=i%PART*6;
        var ox=x.toNumber(),oy=close?CLOSE_FLOOR+dip.toNumber():ground+(y-z+dip).toNumber();
        dc.place(ox+short(where[n]>>16),oy+short(where[n]),bitmap);
        var see=where[n+5];
        var mx=ox+short(where[n+1]>>16)/8.0,my=oy+short(where[n+1])/8.0;
        var e=where[n+2],u=where[n+3],m=where[n+4];
        var wx=byte(m,8)*2.0,wy=byte(m,0)*2.0;
        if((see&1)!=0){eye(dc,mx+byte(e,24)/2.0,my+byte(e,16)/2.0,byte(u,24)*2.0,byte(u,16)*2.0,wx,wy,-1);}
        if((see&2)!=0){eye(dc,mx+byte(e,8)/2.0,my+byte(e,0)/2.0,byte(u,8)*2.0,byte(u,0)*2.0,wx,wy,1);}
        if((see&4)!=0){mouth(dc,mx,my,byte(m,24)*2.0,byte(m,16)*2.0,wx,wy);}
        if(asleep){for(var k=0;k<3;k++){zed(dc,ox+66+k*17,oy-190-k*19-(tick/4%5),6+k*3,(tick/6+k)%4!=0);}}
        if(notes>0){note(dc,ox+(tick/12%2==0?98:-98),oy-166-tick%12*3);}
    }
    // The mug stands on the first digit and the book on the last one, further out when the time is narrow.
    function spot(thing){
        var end=marks.size()-1,out=marks.size()<5?14:0;
        return thing==T_BOOK?marks[end]+out:marks[0]-out;
    }
    // The mittens, over the edge of the digits. They go up and down with what they hold. Where the mug or the book
    // is, there is no room for one: that hand stays behind the digits, as it is in the picture.
    var mitts=[null,null];
    function paws(dc){
        var names=gripPictures();
        for(var i=0;i<2;i++){
            var at=x+(i==0?-61:61),thing=i==0?T_MUG:T_BOOK;
            if(things[thing]>0 && (at-spot(thing)).abs()<34){continue;}
            if(mitts[i]==null){mitts[i]=WatchUi.loadResource(names[i]);}
            dc.place(x.toNumber()+GRIP_AT[i][0]+slip.toNumber(),FLOOR+GRIP_AT[i][1]+sunk(at).toNumber(),mitts[i]);
        }
    }
    function ink(dc,c){dc.setColor(c,Graphics.COLOR_TRANSPARENT);}
    function line(dc,p,w){
        dc.setPenWidth(w);
        for(var i=1;i<p.size();i++){dc.drawLine(p[i-1][0],p[i-1][1],p[i][0],p[i][1]);}
        dc.setPenWidth(1);
    }
    function pen(){return close?4:(far()?1:2);}
    // The same shapes as pose_face in the model. u is a step to the right on the face, w a step up.
    function eye(dc,bx,by,ux,uy,wx,wy,side){
        var f=shown;
        var size=f[0]/1000.0,closed=f[3]/1000.0,lid=f[1]/1000.0,slant=side*f[2]/1000.0;
        if(side<0){if(f[12].abs()>closed.abs()*1000){closed=f[12]/1000.0;}if(f[13]>f[1]){lid=f[13]/1000.0;}}
        var ex=0.045*gx,ez=0.035*gz;
        var open=lids*(1-1.9*closed.abs());
        ink(dc,0x1A1210);
        if(open<0.16){
            var bow=closed>0.4?0.046:(closed<-0.7?-0.020:0.002),half=closed>0.4?0.060:0.050;
            var p=[];
            for(var i=-3;i<=3;i++){
                var t=i/3.0;var a=t*half*size;var c=ez-0.008+bow*(1-t*t)*size+a*slant;
                p.add([bx+(ex+a)*ux+c*wx,by+(ex+a)*uy+c*wy]);
            }
            line(dc,p,pen());
        }else{
            var r=0.043*size;
            var cx=bx+ex*ux+ez*wx,cy=by+ex*uy+ez*wy;
            var tall=r*1.10*open;
            var wide=Math.sqrt(ux*ux+uy*uy),high=Math.sqrt(wx*wx+wy*wy);
            if(lid<0.05 && (open>0.9 || uy.abs()<20)){dc.fillEllipse(cx,cy,r*wide,tall*high);}
            else{
                var q=[];
                for(var j=0;j<14;j++){
                    var ang=j*0.4488;
                    var ax=r*Math.cos(ang),az=tall*Math.sin(ang);
                    var cut=tall*(1-2*lid)+slant*ax;
                    if(az>cut){az=cut;}
                    q.add([cx+ax*ux+az*wx,cy+ax*uy+az*wy]);
                }
                dc.fillPolygon(q);
            }
            if(open>0.45 && lid<0.20){
                var sx=0.30*r,sz=0.38*tall;
                ink(dc,0xFFFFFF);dc.fillCircle(cx+sx*ux+sz*wx,cy+sx*uy+sz*wy,close?3:1);
            }
        }
    }
    function mouth(dc,bx,by,ux,uy,wx,wy){
        var f=shown;
        var w=f[4]*0.00112,curve=f[5]/1000.0,open=f[6]/1000.0,round=f[7]/1000.0;
        if(saying>0){open=open*0.35+SOUNDS[(saying*7+spoke)%10]/1000.0;w*=saying%3==0?0.72:0.9;}
        var mx=f[9]/1000.0+0.02*gx,mz=f[10]/1000.0+0.008*gz;
        var low=[],high=[];
        for(var i=-4;i<=4;i++){
            var t=i/4.0;
            var up=curve*t*t*(1+f[8]*t/1000.0)-curve*0.5;
            var a=mx+t*w;
            if(open<0.012){low.add([bx+a*ux+(mz+up)*wx,by+a*uy+(mz+up)*wy]);continue;}
            var side=Math.sqrt(1-t*t);
            var flat=0.45*up-(i.abs()==4?0.020:0);
            var h=mz+flat*(1-round)+round*open*0.5*side;
            var l=mz+(flat-open*Math.sqrt(1-t*t*t.abs()))*(1-round)-round*open*0.5*side;
            low.add([bx+a*ux+l*wx,by+a*uy+l*wy]);
            high=[[bx+a*ux+h*wx,by+a*uy+h*wy]].addAll(high);
        }
        ink(dc,open<0.012?0x2A1714:0x3A1C1B);
        if(open<0.012){line(dc,low,pen());return;}
        dc.fillPolygon(low.addAll(high));
        if(f[11]>400){
            var tz=mz-open*(round>0.5?0.28:0.74);
            ink(dc,0xE2807A);
            dc.fillEllipse(bx+mx*ux+tz*wx,by+mx*uy+tz*wy,w*0.52*ux.abs()+w*0.2*uy.abs(),open*0.17*wy.abs()+1);
        }
    }
    function zed(dc,px,py,r,on){
        if(!on){return;}
        ink(dc,0xF0D7AF);line(dc,[[px,py],[px+r,py],[px,py+r],[px+r,py+r]],2);
    }
    function note(dc,px,py){
        ink(dc,0xF2B8A0);dc.fillEllipse(px,py,5,4);line(dc,[[px+4,py],[px+4,py-18],[px+11,py-14]],2);
    }
}
