#pragma once
#include "story.hpp"
#include <godot_cpp/variant/callable.hpp>

class StoryGraph : public RefCounted {
    GDCLASS(StoryGraph,RefCounted)
    story::Machine core;
    bool busy{};
    static bool decode(const Array& row,std::vector<story::Id>& result){
        for(int64_t i=0;i<row.size();++i){
            const Variant value=row[i];
            if(value.get_type()!=Variant::INT) return false;
            const auto n=static_cast<int64_t>(value);
            if(n< -1 || n>1000000) return false;
            result.push_back(static_cast<story::Id>(n));
        }
        return true;
    }
    static bool time_value(const Variant& value,story::Tick& t){
        if(value.get_type()!=Variant::INT) return false;
        t=static_cast<int64_t>(value);
        return t>=0 && t<=9007199254740000LL;
    }
protected:
    static void _bind_methods(){
        ClassDB::bind_method(D_METHOD("compile_graph","refs","matrix","regional"),&StoryGraph::compile_graph);
        ClassDB::bind_method(D_METHOD("attempt","row","tick","handler"),&StoryGraph::attempt);
        ClassDB::bind_method(D_METHOD("journal"),&StoryGraph::journal);
        ClassDB::bind_method(D_METHOD("resume","entries","tick"),&StoryGraph::resume);
        ClassDB::bind_method(D_METHOD("stages"),&StoryGraph::stages);
        ClassDB::bind_method(D_METHOD("audit","gate"),&StoryGraph::audit);
        ClassDB::bind_method(D_METHOD("issues"),&StoryGraph::issues);
        ClassDB::bind_method(D_METHOD("stage"),&StoryGraph::stage);
        ClassDB::bind_method(D_METHOD("preview","index"),&StoryGraph::preview);
    }
public:
    int64_t compile_graph(const Array& refs,const Array& matrix,bool regional){
        if(busy || refs.size()>4096 || matrix.size()>128) return -1;
        story::World spec;
        spec.network=regional;
        std::vector<story::Id> kinds;
        if(!decode(refs,kinds)) return -1;
        for(auto k:kinds) spec.refs.push_back(static_cast<story::Resource>(k));
        for(int64_t i=0;i<matrix.size();++i){
            if(matrix[i].get_type()!=Variant::ARRAY) return -1;
            const Array row=matrix[i];
            std::vector<story::Id> v;
            if((row.size()!=12 && row.size()!=13) || !decode(row,v)) return -1;
            spec.graph.push_back({static_cast<story::Kind>(v[0]),v[1],v[2],v[3],static_cast<story::Test>(v[4]),
                v[5],v[6],static_cast<story::Mark>(v[7]),static_cast<story::Effect>(v[8]),v[9],v[10],v[11],v.size()==13?v[12]:0});
        }
        return core.configure(spec);
    }
    int64_t audit(const Callable& gate){
        if(busy || !gate.is_valid()) return -1;
        busy=true;
        const auto result=core.audit([&gate](const story::Machine::State& state,story::Machine::State& blocked){
            Array consumed;
            for(int i=0;i<128;++i) if(state[128+i]) consumed.append(i);
            const Variant answer=gate.call(consumed);
            if(answer.get_type()!=Variant::ARRAY) return false;
            const Array rows=answer;
            std::vector<story::Id> indices;
            if(rows.size()>128 || !decode(rows,indices)) return false;
            for(auto i:indices){
                if(i<0 || i>=128) return false;
                blocked[i]=true;
            }
            return true;
        });
        busy=false;
        return result;
    }
    Array stages() const {Array out;for(auto i:core.stages()) out.push_back(i);return out;}
    Array issues() const {Array out;for(auto i:core.issues()) out.push_back(i);return out;}
    int64_t stage() const {return core.stage();}
    bool preview(const Variant& index){
        story::Tick value{};
        return !busy && time_value(index,value) && value<128 &&
            core.preview(static_cast<story::Id>(value));
    }
    int64_t attempt(const Array& row,const Variant& tick,const Callable& handler){
        std::vector<story::Id> v;
        story::Tick t{};
        if(busy || (row.size()!=5 && row.size()!=6) || !decode(row,v) || (v.size()==6 && v[5]!=1) || !time_value(tick,t) || v[4]<0 || v[4]>1) return 1;
        const story::Request q{{v[0],t,v[1]},v[2],v[3],v[4]==1,v.size()==6};
        const auto reason=core.check(q);
        if(reason!=story::Reason::ready || handler.is_null()) return static_cast<int64_t>(reason);
        if(!handler.is_valid()) return 1;
        busy=true;
        const bool ok=core.execute(q,[&](const story::Node& node){
            const Variant posted=handler.call(static_cast<int64_t>(node.effect),node.target,node.amount);
            return posted.get_type()==Variant::BOOL && static_cast<bool>(posted);
        });
        busy=false;
        return ok?0:8;
    }
    Array journal() const {
        Array result;
        for(const auto& e:core.history()) result.push_back(Array::make(e.action,e.tick,e.observation));
        return result;
    }
    bool resume(const Array& entries,const Variant& tick){
        story::Tick t{};
        if(busy || entries.size()>128 || !time_value(tick,t)) return false;
        std::vector<story::Entry> data;
        for(int64_t i=0;i<entries.size();++i){
            if(entries[i].get_type()!=Variant::ARRAY) return false;
            const Array row=entries[i];
            story::Tick a{},b{},c{};
            if(row.size()!=3 || !time_value(row[0],a) || !time_value(row[1],b) || !time_value(row[2],c) || a>=128 || c>1000000) return false;
            data.push_back({static_cast<story::Id>(a),b,static_cast<story::Id>(c)});
        }
        return core.restore(data,t);
    }
};
