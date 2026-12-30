#pragma once
#include <map>
#include <set>
#include <vector>
#ifdef _WIN32
#include <windows.h>
#endif

#include "records.hpp"

// Immutable map records. Actors can be simulated without scene nodes.
class WorldIndex : public RefCounted {
    GDCLASS(WorldIndex, RefCounted)
    using Cell = std::pair<int,int>;
    struct Record { String kind; Vector3 origin; double phase; };
    std::map<String,Record> rows;
    std::map<Cell,std::vector<String>> buckets;
    std::set<String> actors;
    int64_t ticks = 0;
    int span = 24;
    RecordSet records;
    struct Step {int ticks; double x; String clip,line;};
    struct Routine {int period=0,phase=0; std::vector<Step> steps;};
    std::map<String,Routine> routines;
    const Step *sample(const String &id,double &offset) const {
        auto found=routines.find(id);
        if(found==routines.end()) return nullptr;
        const auto &r=found->second;
        int local=(ticks%r.period+r.phase)%r.period;
        double previous=r.steps.back().x;
        for(const auto &step:r.steps){
            if(local<step.ticks){
                offset=previous+(step.x-previous)*double(local)/step.ticks;
                return &step;
            }
            local-=step.ticks;
            previous=step.x;
        }
        return nullptr;
    }
    Cell cell(Vector3 p) const {
        return {int(std::floor(p.x/span)), int(std::floor(p.z/span))};
    }
protected:
    static void _bind_methods() {
        ClassDB::bind_method(D_METHOD("load_packs","sources","span","extent"),&WorldIndex::load_packs);
        ClassDB::bind_method(D_METHOD("pack_order"),&WorldIndex::pack_order);
        ClassDB::bind_method(D_METHOD("catalog"),&WorldIndex::catalog);
        ClassDB::bind_method(D_METHOD("activity","id"),&WorldIndex::activity);
        ClassDB::bind_method(D_METHOD("configure","size"),&WorldIndex::configure);
        ClassDB::bind_method(D_METHOD("insert_record","id","kind","origin"),&WorldIndex::insert_record);
        ClassDB::bind_method(D_METHOD("lookup","id"),&WorldIndex::lookup);
        ClassDB::bind_method(D_METHOD("at_cell","coord"),&WorldIndex::at_cell);
        ClassDB::bind_method(D_METHOD("around","position","radius"),&WorldIndex::around);
        ClassDB::bind_method(D_METHOD("advance","steps"),&WorldIndex::advance);
        ClassDB::bind_method(D_METHOD("position_at","id"),&WorldIndex::position_at);
        ClassDB::bind_method(D_METHOD("clock_ticks"),&WorldIndex::clock_ticks);
        ClassDB::bind_method(D_METHOD("set_ticks","value"),&WorldIndex::set_ticks);
    }
public:
    String load_packs(Array sources,int size,Vector2i extent){
        RecordSet candidate;
        String error=candidate.build(sources,size,extent);
        if(!error.is_empty()) return error;
        records=std::move(candidate);
        rows.clear();
        buckets.clear();
        actors.clear();
        routines.clear();
        span=size;
        for(auto &[id,item]:records.instances){
            auto d=records.combined(id);
            auto kind=RecordSet::field(d,"kind");
            insert_record(id,kind,Vector3(double(item["x"]),0,double(item["z"])));
            if(kind=="npc"){
                auto &r=routines[id];
                r.phase=int(item.get("phase",0));
                Array stages=d["schedule"];
                for(int i=0;i<stages.size();i++){
                    Dictionary v=stages[i];
                    r.steps.push_back({int(v["ticks"]),double(v["x"]),v["clip"],v["line"]});
                    r.period+=r.steps.back().ticks;
                }
            }
        }
        return "";
    }
    PackedStringArray pack_order() const {return records.order;}
    Dictionary catalog() const {
        Dictionary output;
        for(auto &[id,def]:records.definitions) output[id]=def.duplicate(true);
        return output;
    }
    Dictionary activity(String id) const {
        Dictionary state;
        double offset=0;
        if(auto step=sample(id,offset)){
            state["clip"]=step->clip;
            state["line"]=step->line;
        }
        return state;
    }
    bool configure(int size){
        if(!rows.empty() || size<1) return false;
        span=size;
        return true;
    }
    bool insert_record(String id,String kind,Vector3 origin){
        if(id.is_empty() || kind.is_empty() || !origin.is_finite() || rows.count(id)) return false;
        rows.emplace(id,Record{kind,origin,double(id.hash()%120)/120.0});
        buckets[cell(origin)].push_back(id);
        if(kind=="walker") actors.insert(id);
        return true;
    }
    Dictionary lookup(String id) const {
        Dictionary result=records.combined(id);
        auto row=rows.find(id);
        if(row!=rows.end()){
            result["kind"]=row->second.kind;
            result["origin"]=row->second.origin;
        }
        return result;
    }
    PackedStringArray at_cell(Vector2i coord) const {
        PackedStringArray ids;
        auto found=buckets.find({coord.x,coord.y});
        if(found!=buckets.end()) for(auto &id:found->second) ids.push_back(id);
        return ids;
    }
    Array around(Vector3 position,int radius) const {
        Array result;
        if(radius<0 || radius>32 || !position.is_finite()) return result;
        auto [x,z]=cell(position);
        for(int ring=0;ring<=radius;ring++)
            for(int i=-ring;i<=ring;i++) for(int j=-ring;j<=ring;j++)
                if(std::max(abs(i),abs(j))==ring) result.push_back(Vector2i(x+i,z+j));
        return result;
    }
    int64_t clock_ticks() const { return ticks; }
    void set_ticks(int64_t value){ if(value>=0) ticks=value; }
    void advance(int steps){ if(steps>0 && ticks<=INT64_MAX-steps) ticks+=steps; }
    Vector3 position_at(String id) const {
        auto found=rows.find(id);
        if(found==rows.end()) return Vector3();
        auto &r=found->second;
        double offset=0;
        if(sample(id,offset)) return r.origin+Vector3(offset,0,0);
        if(!actors.count(id)) return r.origin;
        double phase=std::fmod(double(ticks%600)/600.0+r.phase,1.0);
        return r.origin+Vector3(float(4.0-16.0*std::abs(phase-.5)),0,0);
    }
};

// Publish a freshly staged file only after Windows acknowledges a data flush.
class SaveCommit : public RefCounted {
    GDCLASS(SaveCommit,RefCounted)
protected:
    static void _bind_methods(){
        ClassDB::bind_method(D_METHOD("publish","source","target"),&SaveCommit::publish);
    }
public:
    bool publish(String source,String target) const {
#ifdef _WIN32
        auto from=source.wide_string(), to=target.wide_string();
        HANDLE file=CreateFileW(from.get_data(),GENERIC_WRITE,0,nullptr,OPEN_EXISTING,FILE_ATTRIBUTE_NORMAL,nullptr);
        if(file==INVALID_HANDLE_VALUE) return false;
        BOOL ok=FlushFileBuffers(file);
        CloseHandle(file);
        return ok && MoveFileExW(from.get_data(),to.get_data(),MOVEFILE_REPLACE_EXISTING|MOVEFILE_WRITE_THROUGH);
#else
        return false;
#endif
    }
};
