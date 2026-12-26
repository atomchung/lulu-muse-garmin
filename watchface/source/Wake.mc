import Toybox.Math;

// Which clip Lulu wakes up with, so that no two raises in a row look alike.
// A catalog gives one group number per clip and a cooldown in seconds per group.
// Lulu keeps moving while the screen is lit, so its four recent opening clips are remembered as well.
class LuluWake {
    var history=[-1,-1,-1,-1],lastAt=null,primed=false;
    var links=null,previousAt=null;
    // Optional list of successor clip indices per clip, given by LuluFace.
    function continueWith(edges){links=edges;}
    var openings=null;
    function choose(groups,seconds,now,busy){
        return selectClip(groups,seconds,now,busy,true);
    }
    function continueAwake(groups,seconds,now,busy){
        if(busy || groups.size()==0){return -1;}
        if(openings==null){openings=[history[0],history[1],history[2],history[3]];}
        return selectClip(groups,seconds,now,false,false);
    }
    function recency(groups,g,opening){
        var gap=distance(groups,g);
        if(opening && openings!=null){
            for(var i=0;i<gap;i++){
                if(openings[i]<0){break;}
                if(groups[openings[i]]==g){return i;}
            }
        }
        return gap;
    }
    function selectClip(groups,seconds,now,busy,opening){
        if(busy || groups.size()==0){return -1;}
        if(lastAt==null){lastAt=new [seconds.size()];}
        // Keep at least two distinct groups in contention after the opening five.
        // Losing a group to cooldown must not force an endless round robin.
        var newest=-1,second=-1,leader=-1;
        for(var k=0;k<groups.size();k++){
            var g=groups[k];
            var last=lastAt[g];
            if(last!=null && now>=last && now-last<seconds[g]){continue;}
            var age=recency(groups,g,opening);
            if(age>newest){second=newest;newest=age;leader=g;}
            else if(g!=leader && age>second){second=age;}
        }
        var limit=primed && second>=2?second:newest;
        var next=null;
        if(links!=null && previousAt!=null && now>=previousAt && now-previousAt<=90){
            next=links[history[0]];
        }
        var count=0,chosen=-1,connected=false;
        for(var i=0;i<groups.size();i++){
            var group=groups[i];
            var seen=lastAt[group];
            if(seen!=null && now>=seen && now-seen<seconds[group]){continue;}
            var gap=recency(groups,group,opening);
            if(gap<limit){continue;}
            // When returning to a group, prefer a different clip within it.
            if(gap<4 && history[gap]==i){
                var another=false;
                for(var n=0;n<groups.size();n++){
                    if(n!=i && groups[n]==group){another=true;break;}
                }
                if(another){continue;}
            }
            if(next!=null){
                var match=false;
                for(var t=0;t<next.size();t++){if(next[t]==i){match=true;break;}}
                if(connected && !match){continue;}
                if(!connected && match){connected=true;count=0;}
            }
            count++;
            if(count==1 || ((Math.rand() & 0x7fffffff)>>5)%count==0){chosen=i;}
        }
        if(chosen>=0){
            if(opening && openings!=null){
                if(openings[3]>=0){primed=true;}
                for(var j=3;j>0;j--){openings[j]=openings[j-1];}
                openings[0]=chosen;
            }else if(opening && history[3]>=0){primed=true;}
            for(var h=3;h>0;h--){history[h]=history[h-1];}
            history[0]=chosen;
            lastAt[groups[chosen]]=now;previousAt=now;
        }
        return chosen;
    }
    function distance(groups,group){
        for(var j=0;j<4;j++){
            var old=history[j];
            if(old<0){break;}
            if(groups[old]==group){return j;}
        }
        return 4;
    }
}
