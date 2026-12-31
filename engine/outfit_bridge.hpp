#pragma once
#include "outfit.hpp"
class OutfitRules: public RefCounted {
    GDCLASS(OutfitRules,RefCounted)
    using I=outfit::I;
    static bool read(const Variant& input,int count,I* target){
        if(input.get_type()!=Variant::ARRAY) return false;
        const Array a=input;
        if(a.size()!=count) return false;
        for(int i=0;i<count;++i){
            const Variant v=a[i];
            if(v.get_type()!=Variant::INT||int64_t(v)<-128000||int64_t(v)>1000000) return false;
            target[i]=int32_t(v);
        }
        return true;
    }
    static bool pairs(const Variant& input,std::vector<outfit::Bonus>& target){
        if(input.get_type()!=Variant::ARRAY) return false;
        const Array a=input;
        if(a.size()>512) return false;
        I r[2];
        for(int i=0;i<a.size();++i){
            if(!read(a[i],2,r)) return false;
            target.push_back({r[0],r[1]});
        }
        return true;
    }
protected:
    static void _bind_methods(){
        ClassDB::bind_method(D_METHOD("resolve","actor","stats","formulas","items"),&OutfitRules::resolve);
    }
public:
    Dictionary resolve(const Array& actor,const Array& stats,const Array& formulas,const Array& items) const {
        I id[2],r[8];
        if(!read(actor,2,id)||stats.size()>512||formulas.size()>512||items.size()>1024) return {};
        std::vector<outfit::Stat> values;
        std::vector<outfit::Formula> calculations;
        std::vector<outfit::Item> kit;
        for(int i=0;i<stats.size();++i){
            r[2]=0;
            if(!read(stats[i],2,r)&&!read(stats[i],3,r))return {};
            values.push_back({r[0],r[1],r[2]});
        }
        for(int i=0;i<formulas.size();++i){
            if(formulas[i].get_type()!=Variant::ARRAY) return {};
            const Array row=formulas[i];
            if(row.size()!=2||!read(row[0],2,r)) return {};
            outfit::Formula f{r[0],r[1],{}};
            if(!pairs(row[1],f.terms)) return {};
            calculations.push_back(std::move(f));
        }
        for(int i=0;i<items.size();++i){
            if(items[i].get_type()!=Variant::ARRAY) return {};
            const Array row=items[i];
            if(row.size()!=3||!read(row[0],8,r)||row[1].get_type()!=Variant::ARRAY) return {};
            outfit::Item item{r[0],r[1],r[2],r[3],r[4],r[5],r[6],r[7],{},{}};
            const Array slots=row[1];
            if(slots.size()>8||!pairs(row[2],item.bonuses)) return {};
            for(int j=0;j<slots.size();++j){
                if(!read(slots[j],4,r)) return {};
                item.slots.push_back({r[0],r[1],r[2],r[3]});
            }
            kit.push_back(std::move(item));
        }
        outfit::Result result;
        if(!outfit::resolve(id[0],id[1],values,calculations,kit,result)) return {};
        Array effective,derived;
        for(auto n:result.effective) effective.append(n);
        for(auto n:result.derived) derived.append(n);
        Dictionary out;
        out["grams"]=result.grams;out["value"]=result.value;out["effective"]=effective;out["derived"]=derived;
        return out;
    }
};
