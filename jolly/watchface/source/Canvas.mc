import Toybox.Graphics;
import Toybox.Math;
// The face is laid out on a 454 px circle. This draws it at the size of the watch.
class Canvas {
    var dc,k=1.0,same=true;
    function initialize(size){k=size/454.0;same=size==454;}
    function on(target){dc=target;return self;}
    function n(v){return same?v:Math.round(v*k).toNumber();}
    function r(v){if(same){return v;}var s=Math.round(v*k).toNumber();return s<1?1:s;}
    // A point on the screen, as a point of the layout.
    function back(v){return same?v:(v/k).toNumber();}
    function setColor(a,b){dc.setColor(a,b);}
    function setPenWidth(w){dc.setPenWidth(r(w));}
    function setAntiAlias(on){dc.setAntiAlias(on);}
    function clear(){dc.clear();}
    function getTextWidthInPixels(s,f){return back(dc.getTextWidthInPixels(s,f));}
    function drawText(x,y,f,s,j){dc.drawText(n(x),n(y),f,s,j);}
    function drawLine(a,b,c,d){dc.drawLine(n(a),n(b),n(c),n(d));}
    function fillCircle(x,y,s){dc.fillCircle(n(x),n(y),r(s));}
    function fillEllipse(x,y,a,b){dc.fillEllipse(n(x),n(y),r(a),r(b));}
    function fillRoundedRectangle(x,y,w,h,s){dc.fillRoundedRectangle(n(x),n(y),r(w),r(h),r(s));}
    function fillPolygon(p){
        if(same){dc.fillPolygon(p);return;}
        var q=new [p.size()];
        for(var i=0;i<q.size();i++){q[i]=[n(p[i][0]),n(p[i][1])];}
        dc.fillPolygon(q);
    }
    // From here on it fills with a black that lets the rest shine through: a shadow of 0 to 255.
    function shade(a){
        if(!(dc has :setFill)){return false;}
        dc.setFill(Graphics.createColor(a,0,0,0));return true;
    }
    function fillRectangle(x,y,w,h){dc.fillRectangle(n(x),n(y),r(w),r(h));}
    // Only the part of a picture that begins at `at`.
    function cut(x,y,w,h,at,bitmap){
        // Nothing to do for what has gone over the edge of the screen.
        if(x>=454 || y>=454 || x+w<=0 || y+h<=0){return;}
        dc.setClip(n(x),n(y),r(w),r(h));dc.drawBitmap(n(x)-n(at),n(y),bitmap);dc.clearClip();
    }
    // A bubble of any size out of the one in the picture: its four corners, and between them as much as it takes.
    function slab(x,y,w,h,corner,b){
        var top=n(y),wide=r(w),high=r(h),c=r(corner),left=n(x);
        var tile=b.getHeight()-2*c,half=wide/2;
        if(2*c>high){c=high/2;}
        // Without a middle the lower half takes the odd row.
        var low=tile>0?c:high-c;
        for(var side=0;side<2;side++){
            var at=side==0?left:left+half,own=side==0?half:wide-half,from=side==0?left:left+wide-b.getWidth();
            dc.setClip(at,top,own,c);dc.drawBitmap(from,top,b);
            for(var i=top+c;tile>0 && i<top+high-c;i+=tile){
                var rest=top+high-c-i;
                dc.setClip(at,i,own,rest<tile?rest:tile);dc.drawBitmap(from,i-(b.getHeight()-tile)/2,b);
            }
            dc.setClip(at,top+high-low,own,low);dc.drawBitmap(from,top+high-b.getHeight(),b);
        }
        dc.clearClip();
    }
    // Something that hangs from the lower edge of that, `inside` px of it still on the bubble.
    function hang(x,y,h,inside,b){dc.drawBitmap(n(x),n(y)+r(h)-r(inside),b);}
    // Takes the light from every other row of the screen, and above `edge` from every other column as well. After four
    // turns every point has had its one.
    function weave(turn,edge){
        dc.setColor(0,0);var end=r(454);
        for(var y=turn%2;y<end;y+=2){dc.fillRectangle(0,y,end,1);}
        for(var x=turn/2%2;x<end;x+=2){dc.fillRectangle(x,0,1,n(edge));}
    }
    // Only what is above this row, until `whole`.
    function above(y){dc.setClip(0,0,r(454),n(y));}
    function whole(){dc.clearClip();}
    // Words with x, y in their middle, made smaller to be `room` wide. The Chinese letters of many watches have one size.
    var said=null,art=null;
    function shrink(x,y,f,s,room,ink,paper){
        if(!s.equals(said)){
            said=s;art=Graphics.createBufferedBitmap({:width=>dc.getTextWidthInPixels(s,f),:height=>r(34)}).get();
            var on=art.getDc();on.setColor(ink,paper);on.clear();on.setAntiAlias(true);
            on.drawText(art.getWidth()/2,art.getHeight()/2,f,s,Graphics.TEXT_JUSTIFY_CENTER|Graphics.TEXT_JUSTIFY_VCENTER);
        }
        var small=new Graphics.AffineTransform(),q=r(room).toFloat()/art.getWidth();
        small.setToScale(q,q);
        dc.drawBitmap2(n(x)-r(room)/2,n(y)-(art.getHeight()*q/2).toNumber(),art,{:transform=>small,:filterMode=>Graphics.FILTER_MODE_BILINEAR});
    }
    function place(x,y,bitmap){dc.drawBitmap(n(x),n(y),bitmap);}
}
