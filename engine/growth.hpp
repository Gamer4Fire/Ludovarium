#pragma once
#include "modifiers.hpp"
#include <algorithm>
#include <cstdint>
#include <set>
#include <tuple>
#include <vector>
namespace growth {
using I=std::int32_t;
using Total=std::int64_t;
enum class Type:I { attribute, skill, derived, level, perk, reward, chat, pool };
enum class Kind:I { attribute, skill, pool, term, curve, limit, points, award, perk, modifier, need, practice, train, spend, cap, learn, derived };
struct Row {Kind kind; I a,b,value;};
struct View {
    std::vector<I> stats,uses;
    I xp{},points{},fee{},pool{-1},drain{};
};
class Plan {
    std::vector<Type> types;
    std::vector<Row> rows;
    std::vector<I> base,cap;
    I curve{-1},step{},limit{10},points{1};
    bool valid(I k) const {return k>=0 && static_cast<std::size_t>(k)<types.size();}
    bool stat(I k) const {return types[k]<=Type::skill;}
    bool derived(I k) const {return types[k]==Type::derived || types[k]==Type::pool;}
    bool action(I k) const {return types[k]==Type::reward || types[k]==Type::chat;}
    static bool amount(I v,I hi=1000000){return v>=1 && v<=hi;}
    bool permits(I id,const std::vector<I>& values) const {
        for(const auto& r:rows) if(r.kind==Kind::need && r.a==id && values[r.b]<r.value) return false;
        return true;
    }
    I setup(const std::vector<Type>& keys,const std::vector<Row>& lines){
        if(keys.empty()||keys.size()>512||lines.size()>512) return -1;
        types=keys;rows=lines;
        base.assign(keys.size(),0);cap.assign(keys.size(),1000);
        std::set<std::tuple<Kind,I,I>> unique;
        std::set<I> defined,targets;
        std::vector<I> reach(keys.size());
        I index=0;
        for(auto t:types) if(t<Type::attribute||t>Type::pool) return -1;
        for(auto r:rows){
            ++index;
            const auto a=r.a,b=r.b,v=r.value;
            if(!valid(a)||!valid(b)||!unique.emplace(r.kind,a,b).second) return index;
            auto t=types[a];
            switch(r.kind){
            case Kind::attribute:case Kind::skill:case Kind::pool:case Kind::derived:
                if(a!=b||!defined.insert(a).second) return index;
                if(r.kind==Kind::attribute ? t!=Type::attribute : r.kind==Kind::skill ? t!=Type::skill :
                   r.kind==Kind::pool ? t!=Type::pool : t!=Type::derived) return index;
                if(stat(a)? (v<0||v>1000):(v< -100000||v>1000000)) return index;
                base[a]=v;break;
            case Kind::term:if(!derived(a)||!stat(b)||v< -100||v>100) return index;break;
            case Kind::curve:
                if(t!=Type::level||a!=b||curve!=-1||!amount(v)) return index;
                curve=a;step=v;defined.insert(a);break;
            case Kind::limit:if(t!=Type::level||a!=b||!amount(v,1000)) return index;limit=v;break;
            case Kind::points:if(t!=Type::level||a!=b||v<0||v>1000) return index;points=v;break;
            case Kind::award:if(t!=Type::reward||types[b]!=Type::level||!amount(v)) return index;break;
            case Kind::perk:
                if(t!=Type::perk||a!=b||v<0||v>1000000) return index;
                defined.insert(a);break;
            case Kind::modifier:if(t!=Type::perk||!stat(b)||!amount(v,1000)) return index;break;
            case Kind::need:
                if(!(action(a)||t==Type::perk)||action(b)||derived(b)||!amount(v,types[b]==Type::perk?1:1000)) return index;
                break;
            case Kind::practice:case Kind::train:case Kind::learn:
                if(t!=Type::chat||!targets.insert(a).second||!amount(v,r.kind==Kind::learn?1:r.kind==Kind::practice?1000:1000000)) return index;
                if(types[b]!=(r.kind==Kind::learn?Type::perk:Type::skill)) return index;
                break;
            case Kind::spend:if(t!=Type::chat||types[b]!=Type::pool||!amount(v)) return index;break;
            case Kind::cap:if(!stat(a)||a!=b||!amount(v,1000)) return index;cap[a]=v;break;
            default:return index;
            }
        }
        std::set<I> costs;
        for(I i=0;i<static_cast<I>(keys.size());++i){
            if(!action(i)&&!defined.count(i)) return -1;
            if(stat(i)&&base[i]>cap[i]) return -2;
        }
        reach=base;
        if(curve>=0) reach[curve]=limit;
        for(const auto& r:rows){
            if(r.kind==Kind::spend && (!targets.count(r.a)||!costs.insert(r.a).second)) return -3;
            if(r.kind==Kind::practice||r.kind==Kind::train) reach[r.b]=cap[r.b];
            if(r.kind==Kind::perk && r.value>(curve<0?0:(limit-1)*points)) return -4;
        }
        // Monotone closure over obtainable perks. Positive bonuses add once, then saturate.
        for(std::size_t pass=0;pass<types.size();++pass){
            bool changed=false;
            for(const auto& r:rows) if(r.kind==Kind::perk && !reach[r.a] && permits(r.a,reach)){
                reach[r.a]=1;changed=true;
                for(const auto& m:rows) if(m.kind==Kind::modifier&&m.a==r.a) reach[m.b]=std::min(cap[m.b],reach[m.b]+m.value);
            }
            if(!changed) break;
        }
        index=0;
        for(const auto& r:rows){
            ++index;
            if(r.kind==Kind::need && reach[r.b]<r.value) return index;
            if(r.kind==Kind::spend){
                Total maximum=base[r.b];
                for(auto m:rows) if(m.kind==Kind::term&&m.a==r.b) maximum+=Total(m.value)*(m.value>0?reach[m.b]:base[m.b]);
                if(maximum<r.value) return index;
            }
        }
        for(I i=0;i<static_cast<I>(keys.size());++i) if(types[i]==Type::pool){
            Total lo=base[i],hi=base[i];
            for(auto m:rows) if(m.kind==Kind::term&&m.a==i){
                lo+=Total(m.value)*(m.value<0?reach[m.b]:base[m.b]);
                hi+=Total(m.value)*(m.value>0?reach[m.b]:base[m.b]);
            }
            if(lo<1||hi>1000000) return -6;
        }
        return 0;
    }
    bool calculate(View& v) const {
        v.stats=base;
        Total xp=0,spent=0;
        for(std::size_t i=0;i<rows.size();++i){
            auto r=rows[i];auto n=v.uses[i];
            if(n<0||n>1000000) return false;
            if(!n) continue;
            switch(r.kind){
            case Kind::award:if(n!=1) return false;xp+=r.value;break;
            case Kind::practice:case Kind::train:{
                I gain=r.kind==Kind::practice?n/r.value:n;
                if(gain>cap[r.b]-v.stats[r.b]) return false;
                v.stats[r.b]+=gain;break;
            }
            case Kind::learn:
                if(n!=1||v.stats[r.b]) return false;
                v.stats[r.b]=1;break;
            default:return false;
            }
        }
        if(curve>=0){
            v.xp=static_cast<I>(std::min<Total>(xp,Total(step)*(limit-1)));
            v.stats[curve]=1+v.xp/step;
            v.points=(v.stats[curve]-1)*points;
        }
        for(auto r:rows) if(r.kind==Kind::perk && v.stats[r.a]){
            spent+=r.value;
            for(auto m:rows) if(m.kind==Kind::modifier&&m.a==r.a)
                v.stats[m.b]=modifiers::apply(v.stats[m.b],m.value,cap[m.b]);
        }
        if(spent>v.points) return false;
        v.points-=static_cast<I>(spent);
        for(auto r:rows){
            if(r.kind==Kind::term) v.stats[r.a]+=r.value*v.stats[r.b];
            if(r.kind==Kind::need && v.stats[r.a] && v.stats[r.b]<r.value) return false;
        }
        return true;
    }
public:
    I configure(const std::vector<Type>& keys,const std::vector<Row>& lines){
        Plan p;
        auto err=p.setup(keys,lines);
        if(!err) *this=std::move(p);
        return err;
    }
    bool evaluate(const std::vector<I>& counts,I subject,View& out,const std::vector<I>& effective={}) const {
        if(types.empty()||counts.size()!=rows.size()) return false;
        View v;
        v.uses=counts;
        if(!calculate(v)) return false;
        if(subject!=-1){
            auto observed=v.stats;
            if(!effective.empty()){
                if(effective.size()!=types.size()) return false;
                for(I i=0;i<static_cast<I>(types.size());++i) if(stat(i)){
                    if(effective[i]<v.stats[i] || effective[i]>cap[i]) return false;
                    observed[i]=effective[i];
                }
            }
            if(!valid(subject)||!action(subject)||!permits(subject,observed)) return false;
            for(std::size_t i=0;i<rows.size();++i){
                const auto r=rows[i];
                if(r.a!=subject) continue;
                if(r.kind==Kind::spend){v.pool=r.b;v.drain=r.value;continue;}
                if(r.kind==Kind::need) continue;
                if(r.kind==Kind::learn&&!permits(r.b,v.stats)) return false;
                if((r.kind==Kind::train||r.kind==Kind::practice)&&v.stats[r.b]>=cap[r.b]) return false;
                if(r.kind==Kind::train) v.fee=r.value;
                ++v.uses[i];
            }
            if(!calculate(v)) return false;
        }
        out=std::move(v);
        return true;
    }
};
}
