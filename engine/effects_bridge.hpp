#pragma once
#include "effects.hpp"
#include "targeting.hpp"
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
        ClassDB::bind_method(D_METHOD("pick_target","candidates","actor","locked","requested"),&EffectRules::pick_target);
        ClassDB::bind_method(D_METHOD("respond","facts"),&EffectRules::respond);
        ClassDB::bind_method(D_METHOD("stance","facts"),&EffectRules::stance);
        ClassDB::bind_method(D_METHOD("fight","rule","state","tick","input"),&EffectRules::fight);
        ClassDB::bind_method(D_METHOD("debit","stock","quantity"),&EffectRules::debit);
        ClassDB::bind_method(D_METHOD("contact","event"),&EffectRules::contact);
        ClassDB::bind_method(D_METHOD("evaluate","config","rules","actors","entries","command"),&EffectRules::evaluate);
    }
public:
    I pick_target(const Array& rows,const Variant& actor,const Variant& locked,const Variant& requested) const {
        I a{},l{},q{};
        if(rows.size()>9||!read_field(actor,a)||!read_field(locked,l)||!read_field(requested,q))return -2;
        std::vector<melee::Candidate> options;
        for(int i=0;i<rows.size();++i){
            std::vector<I> v;
            if(!values(rows[i],v)||v.size()!=5)return -2;
            for(size_t j=0;j<3;++j)if(v[j]<0||v[j]>1)return -2;
            options.push_back({v[0]!=0,v[1]!=0,v[2]!=0,melee::Stance(v[3]),v[4]});
        }
        return melee::select_target(options,a,l,q);
    }
    bool respond(const Array& facts) const {
        std::vector<I> v;
        if(!values(facts,v)||v.size()!=6)return false;
        for(auto n:v)if(n<0||n>1)return false;
        return melee::response(v[0]!=0,v[1]!=0,v[2]!=0,v[3]!=0,v[4]!=0,v[5]!=0);
    }
    I stance(const Array& facts) const {
        std::vector<I> v;
        if(!values(facts,v)||v.size()!=4||v[0]<0||v[0]>2||v[1]<0||v[1]>1||
           v[2]<0||v[2]>100||v[3]>0||v[3]<-100)return -1;
        return I(melee::disposition(v[0],v[1]!=0,v[2],v[3]));
    }
    Array fight(const Array& spec,const Array& data,const Variant& tick,const Array& command) const {
        std::vector<I> r,v;
        T t{},start{},until{};
        I spent{},down{};
        if(!values(spec,r)||r.size()!=4||data.size()!=4||!integer(tick,t)||!integer(data[0],start)||
           !integer(data[1],until)||!read_field(data[2],spent)||!read_field(data[3],down)||
           spent<0||spent>1||down<0||down>1||!values(command,v)||v.size()!=6||v[0]<0||v[0]>3)return {};
        for(size_t j=1;j<v.size();++j)if(v[j]<0||v[j]>1)return {};
        melee::Rule rule{r[0],r[1],r[2],r[3]};
        melee::State s{start,until,spent!=0,down!=0};
        const bool ai=v[1]!=0;
        if(!melee::valid(rule,s,t,ai)&&(v[0]==3||!melee::valid(rule,s,t-1,ai)))return {};
        auto e=melee::Event::none;
        if(v[0]!=3)e=melee::advance(rule,s,t,{melee::Command(v[0]),ai,v[2]!=0,v[3]!=0,v[4]!=0,v[5]!=0});
        return Array::make(s.start,s.seen_until,int(s.spent),int(s.down),int(e));
    }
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
            if(!row(actors[i],r,5)||!values(r[0],a.current)||!values(r[1],a.maxima)||!values(r[2],a.resistance))return {};
            I policy{};
            if(!read_field(r[3],a.health)||!read_field(r[4],policy))return {};
            a.policy=effects::Life(policy);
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
        Array fell;
        for(auto& actor:result.state.actors)fell.append(actor.fell);
        output["fell"]=fell;
        output["sequence"]=result.state.sequence;output["entries"]=list;output["current"]=current;
        output["bonus"]=bonus;output["due"]=result.due;return output;
    }
};
