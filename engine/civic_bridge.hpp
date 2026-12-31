#pragma once
#include "civic.hpp"
class CivicRules:public RefCounted {
    GDCLASS(CivicRules,RefCounted)
    civic::Community core;
    static bool number(const Variant& v,int64_t lo,int64_t hi) {
        return v.get_type()==Variant::INT && int64_t(v)>=lo && int64_t(v)<=hi;
    }
    static bool fields(const Variant& raw,Array& row,bool event){
        if(raw.get_type()!=Variant::ARRAY) return false;
        row=raw;
        if(row.size()!=4) return false;
        for(int i=0;i<4;++i)
            if(!number(row[i],i==3 && !event?-100:0,i==3 && event?9007199254740000LL:1024)) return false;
        return true;
    }
protected:
    static void _bind_methods(){
        ClassDB::bind_method(D_METHOD("evaluate","keys","rules","events","tick"),&CivicRules::evaluate);
    }
public:
    Dictionary evaluate(const Array& keys,const Array& rules,const Array& events,const Variant& tick){
        Dictionary out;
        out["error"]=-1;
        if(keys.size()>1024||rules.size()>256||events.size()>256||!number(tick,0,9007199254740000LL)) return out;
        std::vector<civic::Type> types;
        std::vector<civic::Record> records;
        std::vector<civic::Event> history;
        for(int i=0;i<keys.size();++i){
            if(!number(keys[i],0,6)) return out;
            types.push_back(static_cast<civic::Type>(int32_t(keys[i])));
        }
        Array row;
        for(int i=0;i<rules.size();++i){
            if(!fields(rules[i],row,false)) return out;
            records.push_back({static_cast<civic::Rule>(int32_t(row[0])),int32_t(row[1]),int32_t(row[2]),int32_t(row[3])});
        }
        for(int i=0;i<events.size();++i){
            if(!fields(events[i],row,true)) return out;
            history.push_back({static_cast<civic::Action>(int32_t(row[0])),int32_t(row[1]),int32_t(row[2]),int64_t(row[3])});
        }
        const auto status=core.load(types,records,history,int64_t(tick));
        out["error"]=status;
        if(status) return out;
        Array standings,access,known,members,ties;
        for(const auto& g:core.factions()) standings.append(Array::make(g.first,core.rank(0,g.first),g.second.local,g.second.wider));
        for(const auto& m:core.roster()) members.append(Array::make(m.first.first,m.first.second,m.second));
        for(const auto& r:core.ties()) ties.append(Array::make(r.first.first,r.first.second,r.second));
        for(int32_t i=0;i<keys.size();++i){
            access.append(core.eligible(i));
            if(types[static_cast<std::size_t>(i)]==civic::Type::person)
                for(const auto& e:core.incidents()) if(core.knows(i,e.first)) known.append(Array::make(i,e.first));
        }
        out["standings"]=standings;
        out["access"]=access;
        out["known"]=known;
        out["members"]=members;
        out["relations"]=ties;
        return out;
    }
};
