#pragma once
#include "modifiers.hpp"
#include <vector>
#include <set>
#include <array>
#include <utility>
namespace outfit {
using I=modifiers::I;
using Total=modifiers::Total;
struct Stat {I earned,cap; I temporary{};};
struct Slot {I profile,zone,layer,exclusive;};
struct Bonus {I stat,points;};
struct Item {
    I instance,owner,grams,price,count,limit,condition,worn;
    std::vector<Slot> slots;
    std::vector<Bonus> bonuses;
};
struct Formula {I base,pool;std::vector<Bonus> terms;};
struct Result {
    Total grams{},value{};
    std::vector<I> effective,derived;
};
inline bool between(I x,I lo,I hi){return x>=lo && x<=hi;}
inline bool resolve(I actor,I profile,const std::vector<Stat>& stats,const std::vector<Formula>& formulas,
                    const std::vector<Item>& inventory,Result& result){
    if(!between(actor,0,4095)||!between(profile,0,127)||stats.size()>512||formulas.size()>512||inventory.size()>1024) return false;
    Result candidate;
    std::vector<Total> points(stats.size());
    std::set<I> identities;
    std::array<std::array<bool,8>,32> occupied{};
    std::array<bool,32> exclusive{};
    for(const auto& item:inventory){
        if(!between(item.instance,0,1023)||!identities.insert(item.instance).second||item.owner!=actor||
           !between(item.grams,0,1000000)||!between(item.price,0,1000000)||!between(item.limit,1,1000000)||
           !between(item.count,1,item.limit)||!between(item.condition,0,10000)||!between(item.worn,0,1)||
           item.slots.size()>8||item.bonuses.size()>32) return false;
        candidate.grams+=Total(item.count)*item.grams;
        candidate.value+=Total(item.count)*item.price;
        if(!item.worn) continue;
        if(!profile||item.limit!=1||!item.condition||item.slots.empty()) return false;
        for(auto s:item.slots){
            if(s.profile!=profile||!between(s.zone,0,31)||!between(s.layer,0,7)||!between(s.exclusive,0,1)) return false;
            auto& layers=occupied[s.zone];
            if(layers[s.layer]||exclusive[s.zone]||(s.exclusive&&std::find(layers.begin(),layers.end(),true)!=layers.end())) return false;
            layers[s.layer]=true;
            exclusive[s.zone]=s.exclusive!=0;
        }
        std::set<I> seen;
        for(auto b:item.bonuses){
            if(!between(b.stat,0,static_cast<I>(stats.size())-1)||!between(b.points,1,1000)||!seen.insert(b.stat).second) return false;
            points[b.stat]+=b.points;
        }
    }
    for(std::size_t i=0;i<stats.size();++i){
        const auto s=stats[i];
        if(!between(s.cap,1,1000)||!between(s.earned,0,s.cap)) return false;
        if(!between(s.temporary,-128000,128000))return false;
        candidate.effective.push_back(modifiers::apply(modifiers::apply(s.earned,points[i],s.cap),s.temporary,s.cap));
    }
    for(const auto& f:formulas){
        if(!between(f.base,-100000,1000000)||!between(f.pool,0,1)||f.terms.size()>512) return false;
        Total sum=f.base;
        for(auto t:f.terms){
            if(!between(t.stat,0,static_cast<I>(stats.size())-1)||!between(t.points,-100,100)) return false;
            sum+=Total(t.points)*candidate.effective[t.stat];
        }
        if(f.pool && (sum<1||sum>1000000)) return false;
        candidate.derived.push_back(static_cast<I>(sum));
    }
    result=std::move(candidate);
    return true;
}
}
