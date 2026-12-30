#pragma once
// One queue entry per named participant. Shared Godot dictionaries are the
// saveable state itself. No Node, viewport, frame clock or random input here.
class JourneyWorld : public RefCounted {
    GDCLASS(JourneyWorld, RefCounted)
    using Tick=int64_t;
    Dictionary spec,plans;
    Array ids;
    static Dictionary dict(const Dictionary &d,String k){return d[k];}
    static Tick num(const Dictionary &d,String k){return d[k];}
    static Array point(int x,int z){Array a; a.push_back(x); a.push_back(z); return a;}
    static int distance(Array a,Array b){
        return std::abs(int(a[0])-int(b[0]))+std::abs(int(a[1])-int(b[1]));
    }
    static Dictionary actor(Dictionary s,String id){return dict(dict(s,"people"),id);}
    static Dictionary cursor(Dictionary s,String id){return dict(dict(dict(s,"region"),"queue"),id);}
    static void log(Dictionary s,String id,String kind){
        Dictionary r=s["region"];
        Array history=r["history"];
        Dictionary c=cursor(s,id),e;
        e["sequence"]=history.size()+1; e["tick"]=s["tick"]; e["actor"]=id;
        e["event"]=kind; e["place"]=c["place"]; e["pos"]=actor(s,id)["pos"];
        history.push_back(e);
    }
    Dictionary leg(String id,int index) const {
        Array list=dict(plans,id)["legs"];
        return list[index];
    }
    void schedule(Dictionary s,String id,int index){
        Dictionary c=cursor(s,id);
        Array list=dict(plans,id)["legs"];
        c["index"]=index; c["due"]=-1; c["moving"]=false; c["waiting"]="";
        if(index==list.size()) return;
        Dictionary l=list[index],a=actor(s,id),gates=s["gates"];
        String gate=l.get("gate","");
        if(!gate.is_empty() && !bool(gates[gate])){
            c["waiting"]=gate; c["wait_since"]=s["tick"]; c["activity"]="waiting";
            log(s,id,"blocked");
            return;
        }
        Array from=a["pos"],to=l["to"];
        Tick length=distance(from,to)/4;
        Tick start=num(s,"tick")+Tick(l.get("delay",0));
        c["from"]=from; c["start"]=start; c["due"]=start+length;
        c["moving"]=length>0;
        if(length) c["activity"]="walking";
    }
    // All eligibility checks precede publication, with no callbacks between
    // the ownership change, two cash writes and durable receipt.
    bool sell(Dictionary s,String id){
        String buyer=spec["buyer"],uid=spec["cargo"];
        Dictionary r=s["region"],stacks=dict(s,"rpg")["stacks"];
        if(bool(r["sold"]) || !stacks.has(uid)) return false;
        Dictionary stack=stacks[uid],a=actor(s,id),b=actor(s,buyer);
        Tick price=spec["price"];
        if(String(stack["bag"])!=id || num(stack,"count")!=1 || num(b,"cash")<price ||
           num(a,"cash")+price>1000000 || distance(a["pos"],b["pos"])>100 ||
           String(cursor(s,buyer)["activity"])!="working") return false;
        stack["bag"]=buyer; a["cash"]=num(a,"cash")+price; b["cash"]=num(b,"cash")-price;
        a["rev"]=num(a,"rev")+1; b["rev"]=num(b,"rev")+1; r["sold"]=true;
        Dictionary receipt;
        receipt["uid"]=uid; receipt["seller"]=id; receipt["buyer"]=buyer;
        receipt["price"]=price; receipt["tick"]=s["tick"];
        r["receipt"]=receipt;
        return true;
    }
    void apply(Dictionary s,String id){
        Dictionary c=cursor(s,id);
        int index=c["index"];
        Dictionary l=leg(id,index);
        actor(s,id)["pos"]=l["to"];
        String kind=l["event"];
        if(l.has("place")) c["place"]=l["place"];
        if(kind=="sale" && !sell(s,id)) kind="declined";
        c["activity"]=kind;
        log(s,id,kind);
        schedule(s,id,index+1);
    }
    void project(Dictionary s,Tick now){
        for(int i=0;i<ids.size();i++){
            String id=ids[i]; Dictionary c=cursor(s,id);
            if(!bool(c["moving"])) continue;
            Array a=c["from"],b=leg(id,c["index"])["to"];
            Tick pause=c.get("resume",-1);
            Tick t=now<pause?pause:now;
            int remaining=int(num(c,"due")-t)*4;
            int x=b[0],z=b[1];
            if(int(a[0])!=x) x+=int(a[0])<x?-remaining:remaining;
            else z+=int(a[1])<z?-remaining:remaining;
            actor(s,id)["pos"]=point(x,z);
        }
    }
protected:
    static void _bind_methods(){
        ClassDB::bind_method(D_METHOD("initialize","state","config"),&JourneyWorld::initialize);
        ClassDB::bind_method(D_METHOD("advance","state","target"),&JourneyWorld::advance);
        ClassDB::bind_method(D_METHOD("command","state","key"),&JourneyWorld::command);
    }
public:
    // Input graph is validated against the live catalog and swept grid by
    // the same compiler in the Kit and runtime before calling initialize.
    void initialize(Dictionary s,Dictionary config){
        spec=config.duplicate(true); plans=spec["plans"]; ids=plans.keys(); ids.sort();
        Dictionary r,q;
        r["schema"]=1; r["commands"]=Array(); r["history"]=Array(); r["queue"]=q;
        r["sold"]=false; r["eta"]=spec["eta"]; r["receipt"]=Dictionary();
        s["region"]=r;
        for(int i=0;i<ids.size();i++){
            String id=ids[i]; Dictionary c;
            c["place"]=dict(plans,id)["home"]; c["activity"]="home"; q[id]=c;
            schedule(s,id,0);
        }
    }
    void advance(Dictionary s,Tick target){
        if(target<num(s,"tick")) return;
        while(true){
            Tick next=target+1;
            String selected;
            for(int i=0;i<ids.size();i++){
                String id=ids[i]; Tick due=num(cursor(s,id),"due");
                if(due>=0 && due<next){ next=due; selected=id; }
            }
            if(selected.is_empty()) break;
            s["tick"]=next; project(s,next); apply(s,selected);
        }
        s["tick"]=target; project(s,target);
    }
    // External commands are ordered after scheduled completions at their tick.
    bool command(Dictionary s,String key){
        Dictionary r=s["region"],gates=s["gates"];
        Array commands=r["commands"];
        if(commands.size()>=512) return false;
        String id=spec["traveler"];
        Dictionary c=cursor(s,id);
        Tick now=s["tick"];
        if(key=="pause"){
            if(!bool(c["moving"]) || String(c["place"])!=String(spec["road"]) ||
               now<Tick(c.get("resume",-1))) return false;
            c["due"]=num(c,"due")+150; c["resume"]=now+150;
            r["eta"]=num(r,"eta")+150;
            log(s,id,"pause");
        }else{
            if(!gates.has(key)) return false;
            bool open=!bool(gates[key]);
            if(!open){
                Array gate=dict(spec,"gates")[key];
                if(distance(actor(s,id)["pos"],gate)<100) return false;
                if(bool(c["moving"]) && String(leg(id,c["index"]).get("gate",""))==key) return false;
            }
            gates[key]=open; s["revision"]=num(s,"revision")+1;
            log(s,id,(open?String("open "):String("bar "))+key);
            if(open && String(c["waiting"])==key){
                r["eta"]=num(r,"eta")+now-num(c,"wait_since");
                schedule(s,id,c["index"]);
            }
        }
        Dictionary cmd; cmd["tick"]=now; cmd["key"]=key; commands.push_back(cmd);
        return true;
    }
};
