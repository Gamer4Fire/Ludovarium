#pragma once
#include <algorithm>
#include <cstdint>
#include <vector>
namespace encounter {
using I=std::int32_t;
using Tick=std::int64_t;
constexpr Tick ceiling=9007199254740000LL;
// Caller supplies unreserved, owned stacks of one archetype in permanent key order.
inline bool debit(const std::vector<I>& stock,I quantity,std::vector<I>& out){
    if(quantity<1||quantity>1000000||stock.empty()||stock.size()>1024)return false;
    std::vector<I> plan;
    for(I count:stock){
        if(count<1||count>1000000)return false;
        const auto take=std::min(count,quantity);
        quantity-=take;
        plan.push_back(take);
    }
    if(quantity)return false;
    out=std::move(plan);
    return true;
}
enum class Phase:I {enter,stay,exit};
struct Contact {bool inside;Tick next;};
struct Transition {Contact contact;bool fire;};
inline bool sample(Phase policy,I cadence,Tick now,Contact old,bool present,Transition& out){
    if(policy<Phase::enter||policy>Phase::exit||cadence<5||cadence>1000000||cadence%5||
       now<0||now>ceiling||now%5||old.next<0||old.next>ceiling||old.next%5)return false;
    const bool edge=policy==Phase::enter?present&&!old.inside:
        policy==Phase::exit?!present&&old.inside:present;
    const bool fire=edge&&now>=old.next;
    out={{present,fire?std::min(ceiling,now+cadence):old.next},fire};
    return true;
}
}
