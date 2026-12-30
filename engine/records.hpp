#pragma once
// Schema 1. The host resolves scene resources after validating this data graph.
struct RecordSet {
    using Rows=std::map<String,Dictionary>;
    Rows definitions, instances;
    PackedStringArray order;
    static String field(const Dictionary &d,const String &key){
        Variant v=d.get(key,Variant());
        return v.get_type()==Variant::STRING ? String(v) : String();
    }
    static bool number(Variant n,double lo,double hi,bool integral=false){
        if(n.get_type()!=Variant::FLOAT && n.get_type()!=Variant::INT) return false;
        double x=n;
        return std::isfinite(x) && lo<=x && x<=hi && (!integral || std::floor(x)==x);
    }
    static bool token(String s){
        if(s.is_empty() || s.length()>100) return false;
        for(int i=0;i<s.length();i++){
            auto c=s[i];
            if(c>='a' && c<='z') continue;
            if(!i || !((c>='0' && c<='9') || c=='.' || c=='_' || c=='-')) return false;
        }
        return true;
    }
    static String validate_definition(Dictionary d){
        String kind=field(d,"kind"), path=field(d,"scene");
        if(kind!="container" && kind!="door" && kind!="npc" && kind!="prop") return "invalid kind";
        if(!path.begins_with("res://") || path.contains("..") || field(d,"label").strip_edges().is_empty())
            return "missing label or unsafe scene";
        if(kind!="prop" && field(d,"action").is_empty()) return "missing action";
        if(kind=="npc"){
            if(d.get("schedule",Variant()).get_type()!=Variant::ARRAY) return "missing schedule";
            Array stages=d["schedule"];
            if(stages.is_empty() || stages.size()>96) return "invalid schedule length";
            for(int j=0;j<stages.size();j++){
                if(stages[j].get_type()!=Variant::DICTIONARY) return "invalid schedule";
                Dictionary s=stages[j];
                if(!number(s.get("ticks",Variant()),1,5184000,true) || !number(s.get("x",Variant()),-256,256)
                    || field(s,"clip").is_empty() || field(s,"line").is_empty()) return "invalid schedule entry";
            }
        }
        return "";
    }

    // Explicit dependencies precede dependents. Lexicographically first eligible pack wins each turn.
    String build(Array sources,int span,Vector2i extent){
        if(span<1 || span>1024 || extent.x<1 || extent.y<1 || extent.x>4096 || extent.y>4096 || sources.is_empty())
            return "invalid world dimensions or empty pack set";
        Rows packs;
        std::map<String,std::set<String>> deps,closure;
        for(int i=0;i<sources.size();i++){
            if(sources[i].get_type()!=Variant::DICTIONARY) return "pack must be a dictionary";
            Dictionary p=Dictionary(sources[i]).duplicate(true);
            String name=field(p,"id");
            if(!token(name) || packs.count(name)) return "bad or duplicate pack "+name;
            if(!number(p.get("schema",Variant()),1,1)) return "unsupported schema in "+name;
            for(String k: {String("requires"),String("definitions"),String("instances")})
                if(p.get(k,Variant()).get_type()!=Variant::ARRAY) return name+" needs array "+k;
            Array req=p["requires"];
            for(int j=0;j<req.size();j++){
                if(req[j].get_type()!=Variant::STRING || !deps[name].insert(String(req[j])).second)
                    return "invalid dependency in "+name;
            }
            packs[name]=p;
        }
        for(auto &[name,req]:deps) for(auto &dep:req)
            if(!packs.count(dep)) return String(name)+" missing dependency "+dep;
        std::set<String> done;
        std::map<String,String> writers;
        while(done.size()<packs.size()){
            String name;
            for(auto &[candidate,pack]:packs){
                if(done.count(candidate)) continue;
                bool ready=true;
                for(auto &dep:deps[candidate]) if(!done.count(dep)) ready=false;
                if(ready){ name=candidate; break; }
            }
            if(name.is_empty()) return "dependency cycle";
            for(auto &dep:deps[name]){
                closure[name].insert(dep);
                closure[name].insert(closure[dep].begin(),closure[dep].end());
            }
            done.insert(name);
            order.push_back(name);
            std::set<String> seen;
            for(int group=0;group<2;group++){
                Rows &rows=group?instances:definitions;
                Array values=packs[name][group?"instances":"definitions"];
                for(int j=0;j<values.size();j++){
                    if(values[j].get_type()!=Variant::DICTIONARY) return name+" invalid row";
                    Dictionary d=values[j];
                    String id=field(d,"id");
                    String owner=id.get_slice(":",0);
                    if(id.count(":")!=1 || !token(owner) || !token(id.get_slice(":",1)) || !seen.insert(id).second)
                        return name+" bad or duplicate ID "+id;
                    Variant replace=d.get("override",false);
                    if(replace.get_type()!=Variant::BOOL || bool(replace)!=bool(rows.count(id)))
                        return "invalid override for "+id;
                    if(bool(replace)){
                        if(!closure[name].count(owner)) return "undeclared override "+id;
                        if(!group && field(rows[id],"kind")!=field(d,"kind")) return "override changes kind "+id;
                    }else if(owner!=name || writers.count(id)) return "wrong namespace or duplicate "+id;
                    if(!group){
                        String error=validate_definition(d);
                        if(!error.is_empty()) return id+" "+error;
                    }else{
                        String def=field(d,"definition");
                        if(!definitions.count(def)) return id+" unresolved definition "+def;
                        auto ns=def.get_slice(":",0);
                        if(ns!=name && !closure[name].count(ns)) return id+" missing dependency for "+def;
                        if(!number(d.get("x",Variant()),0,span*extent.x) || !number(d.get("z",Variant()),0,span*extent.y)
                            || double(d["x"])>=span*extent.x || double(d["z"])>=span*extent.y
                            || !number(d.get("yaw",0),-360,360) || !number(d.get("phase",0),0,5184000,true))
                            return id+" invalid placement";
                    }
                    writers[id]=name;
                    rows[id]=d;
                }
            }
        }
        for(auto &[id,instance]:instances){
            Dictionary def=definitions.at(field(instance,"definition"));
            if(field(def,"kind")!="npc") continue;
            Array stages=def["schedule"];
            double x=instance["x"];
            for(int j=0;j<stages.size();j++){
                Dictionary step=stages[j];
                if(std::floor((x+double(step["x"]))/span)!=std::floor(x/span)) return String(id)+" patrol leaves cell";
            }
        }
        return "";
    }
    Dictionary combined(String id) const {
        auto row=instances.find(id);
        if(row==instances.end()) return {};
        Dictionary merged=definitions.at(field(row->second,"definition")).duplicate(true);
        merged["id"]=id;
        merged["definition"]=row->second["definition"];
        merged["yaw"]=row->second.get("yaw",0);
        return merged;
    }
};
