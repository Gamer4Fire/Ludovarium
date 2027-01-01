#pragma once
#include "effects.hpp"
#include "encounter.hpp"
class EffectRules:public RefCounted {
    GDCLASS(EffectRules,RefCounted)
    using T=effects::T;
    using I=effects::I;
    static bool integer(const Variant& v,T& out,T hi=effects::end){
        if(v.get_type()!=Variant::INT)return false;
        out=int64_t(v);
        return out>=-1000000&&out<=hi;
    }
    static bool read_field(const Variant& v,I& out){
        T n{};
        if(!integer(v,n,1000000))return false;
        out=static_cast<I>(n);return true;
    }
    static bool row(const Variant& v,Array& a,int length){
        if(v.get_type()!=Variant::ARRAY)return false;
        a=v;return a.size()==length;
    }
    static bool values(const Variant& v,std::vector<I>& out){
        if(v.get_type()!=Variant::ARRAY)return false;
        Array a=v;
        if(a.size()>128)return false;
        for(int i=0;i<a.size();++i){I n{};if(!read_field(a[i],n))return false;out.push_back(n);}
        return true;
    }
protected:
    static void _bind_methods(){
        ClassDB::bind_method(D_METHOD("debit","stock","quantity"),&EffectRules::debit);
        ClassDB::bind_method(D_METHOD("contact","event"),&EffectRules::contact);
        ClassDB::bind_method(D_METHOD("evaluate","config","rules","actors","entries","command"),&EffectRules::evaluate);
    }
public:
    Array debit(const Array& stock,const Variant& quantity) const {
        I n{};
        if(stock.size()>1024||!read_field(quantity,n))return {};
        std::vector<I> input,plan;
        for(int i=0;i<stock.size();++i){I v{};if(!read_field(stock[i],v))return {};input.push_back(v);}
        if(!encounter::debit(input,n,plan))return {};
        Array result;
        for(auto take:plan)result.append(take);
        return result;
    }
    Array contact(const Array& args) const {
        T now{},next{};
        I k{},cadence{},before{},present{};
        if(args.size()!=6||!read_field(args[0],k)||!read_field(args[1],cadence)||!integer(args[2],now)||
           !read_field(args[3],before)||!integer(args[4],next,encounter::ceiling)||!read_field(args[5],present)||
           before<0||before>1||present<0||present>1)return {};
        encounter::Transition change{};
        if(!encounter::sample(encounter::Phase(k),cadence,now,{before!=0,next},present!=0,change))return {};
        return Array::make(int(change.contact.inside),change.contact.next,change.fire);
    }
    Dictionary evaluate(const Array& config,const Array& rules,const Array& actors,const Array& entries,const Array& command) const {
        effects::State state;
        effects::Request q{};
        T now{},until{};I stats{},pools{},categories{};
        if(config.size()!=6||command.size()!=5||rules.size()>64||actors.size()>128||entries.size()>128||
           !integer(config[0],now)||!integer(config[1],until)||!integer(config[2],state.sequence)||
           !read_field(config[3],stats)||!read_field(config[4],pools)||!read_field(config[5],categories)||
           !read_field(command[0],q.op)||!read_field(command[1],q.rule)||!read_field(command[2],q.source)||
           !read_field(command[3],q.target)||!integer(command[4],q.serial))return {};
        Array r;
        std::vector<effects::Rule> spec;
        for(int i=0;i<rules.size();++i){
            if(!row(rules[i],r,10))return {};
            I n[10]{};
            for(int j=0;j<10;++j)if(!read_field(r[j],n[j]))return {};
            spec.push_back({effects::Kind(n[0]),n[1],n[2],n[3],n[4],effects::Stack(n[5]),n[6],n[7],n[8],n[9]});
        }
        for(int i=0;i<actors.size();++i){
            effects::Actor a;
            if(!row(actors[i],r,3)||!values(r[0],a.current)||!values(r[1],a.maxima)||!values(r[2],a.resistance))return {};
            state.actors.push_back(std::move(a));
        }
        for(int i=0;i<entries.size();++i){
            effects::Entry e{};
            if(!row(entries[i],r,5)||!integer(r[0],e.serial)||!read_field(r[1],e.rule)||!read_field(r[2],e.source)||
               !read_field(r[3],e.target)||!integer(r[4],e.start))return {};
            state.active.push_back(e);
        }
        effects::Result result;
        if(!effects::run(spec,stats,pools,categories,now,until,state,q,result))return {};
        Dictionary output;
        Array list,bonus,current;
        for(auto& e:result.state.active)list.append(Array::make(e.serial,e.rule,e.source,e.target,e.start));
        for(auto& a:result.state.actors){Array v;for(auto n:a.current)v.append(n);current.append(v);}
        for(auto& a:result.bonus){Array v;for(auto n:a)v.append(n);bonus.append(v);}
        output["sequence"]=result.state.sequence;output["entries"]=list;output["current"]=current;
        output["bonus"]=bonus;output["due"]=result.due;return output;
    }
};
