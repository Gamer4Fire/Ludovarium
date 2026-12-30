#pragma once
#include "actions.hpp"
#include <algorithm>
#include <set>
#include <tuple>
#include <vector>

namespace settlement {
// Offers arrive in permanent-key order. All domain callers use this same
// bounded, stable uniform-cost search, including direct single-action goals.
enum class Goal : Count { eat, sleep, work, escape, supply };
struct Offer { Goal effect{}; Count cost{}, food{}, cash{}; };
struct Decision {
    std::vector<Count> path;
    Count cost{}, expanded{}, checks{}, peak{1};
    bool limited{};
};
struct Frontier {
    Count cost{}, food{}, cash{}, used{};
    std::vector<Count> path;
    bool done{};
    bool operator<(const Frontier& other) const {
        return std::tie(cost,path)<std::tie(other.cost,other.path);
    }
};
inline Decision plan(Goal goal,const std::vector<Offer>& list,Count food,Count cash,Count budget){
    if(list.size()>24 || food<0 || cash<0 || food>10000000 || cash>10000000 || budget<0 || budget>24) return {};
    for(const auto& o:list)
        if(o.cost<1 || o.cost>100000 || o.food < -10000 || o.food>10000 || o.cash < -10000 || o.cash>10000) return {};
    Decision result;
    std::vector<Frontier> queue{{0,food,cash,0,{},false}};
    std::set<std::tuple<Count,Count,Count>> seen;
    while(!queue.empty()){
        auto s=queue.front();
        queue.erase(queue.begin());
        if(s.done){
            result.path=s.path;
            result.cost=s.cost;
            break;
        }
        if(s.path.size()==4 || !seen.emplace(s.food,s.cash,s.used).second) continue;
        if(result.expanded>=budget){ result.limited=true; break; }
        ++result.expanded;
        for(Count i=0;i<static_cast<Count>(list.size());++i){
            ++result.checks;
            const auto& a=list[i];
            if((s.used&(1<<i)) || s.food+a.food<0 || s.cash+a.cash<0) continue;
            const bool finish=a.effect==goal;
            if(!finish && (goal!=Goal::eat || s.food || (a.food<=0 && a.cash<=0))) continue;
            Frontier child{s.cost+a.cost,s.food+a.food,s.cash+a.cash,s.used|(1<<i),s.path,finish};
            child.path.push_back(i);
            auto at=std::lower_bound(queue.begin(),queue.end(),child);
            if(queue.size()<64) queue.insert(at,child);
            else {
                result.limited=true;
                if(at!=queue.end()){
                    const auto index=at-queue.begin();
                    queue.pop_back();
                    queue.insert(queue.begin()+index,child);
                }
            }
            result.peak=std::max(result.peak,static_cast<Count>(queue.size()));
        }
    }
    return result;
}
}
