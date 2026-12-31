#pragma once
#include "growth.hpp"
class GrowthRules: public RefCounted {
    GDCLASS(GrowthRules,RefCounted)
    growth::Plan plan;
    static bool decode(const Array& input,std::vector<growth::I>& values){
        if(input.size()>512) return false;
        for(int i=0;i<input.size();++i){
            const Variant v=input[i];
            if(v.get_type()!=Variant::INT || int64_t(v)<-100000 || int64_t(v)>1000000) return false;
            values.push_back(int32_t(v));
        }
        return true;
    }
protected:
    static void _bind_methods(){
        ClassDB::bind_method(D_METHOD("setup","types","rules"),&GrowthRules::setup);
        ClassDB::bind_method(D_METHOD("evaluate","counts","action","effective"),&GrowthRules::evaluate,DEFVAL(Array()));
    }
public:
    int64_t setup(const Array& tags,const Array& lines){
        std::vector<growth::I> ints;
        if(!decode(tags,ints)||lines.size()>512) return -1;
        std::vector<growth::Type> keys;
        for(auto i:ints) keys.push_back(static_cast<growth::Type>(i));
        std::vector<growth::Row> rows;
        for(int i=0;i<lines.size();++i){
            ints.clear();
            if(lines[i].get_type()!=Variant::ARRAY) return -1;
            const Array line=lines[i];
            if(line.size()!=4||!decode(line,ints)) return -1;
            rows.push_back({static_cast<growth::Kind>(ints[0]),ints[1],ints[2],ints[3]});
        }
        return plan.configure(keys,rows);
    }
    Dictionary evaluate(const Array& counts,const Variant& action,const Array& effective) const {
        Dictionary result;
        std::vector<growth::I> values;
        growth::View view;
        std::vector<growth::I> observed;
        if(!decode(effective,observed)) return result;
        if(action.get_type()!=Variant::INT||int64_t(action)<-1||int64_t(action)>511||
           !decode(counts,values)||!plan.evaluate(values,int32_t(action),view,observed)) return result;
        Array stats,uses;
        for(auto v:view.stats) stats.append(v);
        for(auto v:view.uses) uses.append(v);
        result["values"]=stats;result["counts"]=uses;result["xp"]=view.xp;
        result["points"]=view.points;result["fee"]=view.fee;
        result["pool"]=view.pool;result["drain"]=view.drain;
        return result;
    }
};
