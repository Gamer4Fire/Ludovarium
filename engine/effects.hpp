#pragma once
#include "modifiers.hpp"
#include <vector>
#include <array>
#include <algorithm>
namespace effects {
using I=std::int32_t;
using T=std::int64_t;
constexpr T end=9007199254740000LL;
enum class Kind:I { resource,stat };
enum class Stack:I { add,refresh,exclusive };
struct Rule {
    Kind kind;
    I field,amount,duration,period;
    Stack policy;
    I limit,cost_pool,cost,category;
};
struct Entry { T serial; I rule,source,target; T start; };
enum class Life:I {ordinary,permanent,recoverable,protected_actor};
struct Actor {
    std::vector<I> current,maxima,resistance;
    I health=-1;
    Life policy=Life::ordinary;
    bool fell=false;
};
struct State { T sequence{}; std::vector<Entry> active; std::vector<Actor> actors; };
struct Request { I op,rule,source,target; T serial; };
inline bool index(I n,std::size_t count){return n>=0&&static_cast<std::size_t>(n)<count;}
inline bool valid(const Rule& r,I stats,I pools,I categories){
    const bool stat=r.kind==Kind::stat;
    return (stat||r.kind==Kind::resource)&&r.field>=0&&r.field<(stat?stats:pools)&&
      r.amount!=0&&r.amount>=-1000000&&r.amount<=1000000&&(!stat||(r.amount>=-1000&&r.amount<=1000))&&
      r.duration>=0&&r.duration<=1000000&&r.period>=0&&r.period<=r.duration&&
      (stat?r.period==0:((r.duration==0)==(r.period==0)))&&
      r.policy>=Stack::add&&r.policy<=Stack::exclusive&&r.limit>=1&&r.limit<=16&&
      (r.policy==Stack::add||r.limit==1)&&r.cost>=0&&r.cost<=1000000&&
      (r.cost==0?r.cost_pool==-1:(r.cost_pool>=0&&r.cost_pool<pools))&&
      r.category>=-1&&r.category<categories&&(r.category<0||r.amount<0);
}
inline I adjusted(const Rule& r,const Actor& a){
    return r.category<0?r.amount:static_cast<I>(T(r.amount)*(10000-a.resistance[r.category])/10000);
}
inline T next(const Rule& r,const Entry& e,T now){
    if(!r.duration)return end+1;
    const auto expiry=e.start+r.duration;
    return r.period?std::min(expiry,e.start+((now-e.start)/r.period+1)*r.period):expiry;
}
inline void apply(const Rule& r,Actor& a){
    auto& v=a.current[r.field];
    const bool health=r.field==a.health;
    if(health&&v==0&&a.policy==Life::permanent)return;
    const I floor=health&&a.policy==Life::protected_actor?1:0;
    const auto next_value=std::clamp(v+adjusted(r,a),floor,a.maxima[r.field]);
    if(health&&v>0&&!next_value)a.fell=true;
    v=next_value;
}
struct Result {State state; std::vector<std::vector<I>> bonus; T due=end+1;};
// op 0 restore/project, 1 apply, 2 cancel by original source, 3 process next deadline.
inline bool run(const std::vector<Rule>& rules,I stats,I pools,I categories,T now,T until,
                const State& original,const Request& q,Result& result){
    if(now<0||until<now||until>end||q.op<0||q.op>3||(q.op!=3&&until!=now)||
       original.sequence<0||original.sequence>end||original.active.size()>128||original.actors.empty()||
       original.actors.size()>128||rules.size()>64||stats<1||stats>512||pools<1||pools>128||categories<0||categories>32)return false;
    for(auto& r:rules)if(!valid(r,stats,pools,categories))return false;
    for(auto& a:original.actors){
        if(a.current.size()!=std::size_t(pools)||a.maxima.size()!=a.current.size()||a.resistance.size()!=std::size_t(categories))return false;
        for(I i=0;i<pools;++i)if(a.current[i]<0||a.current[i]>1000000||a.maxima[i]<1||a.maxima[i]>1000000)return false;
        if(a.policy<Life::ordinary||a.policy>Life::protected_actor||
           (a.policy==Life::ordinary?a.health!=-1:!index(a.health,a.current.size())))return false;
        if(a.policy==Life::protected_actor&&!a.current[a.health])return false;
        for(auto n:a.resistance)if(n<0||n>10000)return false;
    }
    Result candidate;
    auto& state=candidate.state;
    state=original;
    auto& live=state.active;
    auto& people=state.actors;
    T last=0;
    for(auto& e:live){
        if(e.serial<=last||e.serial>state.sequence||e.start<0||e.start>now||!index(e.rule,rules.size())||
           !index(e.source,people.size())||!index(e.target,people.size()))return false;
        const auto& r=rules[e.rule];
        if((r.kind==Kind::resource&&!r.duration)||(r.duration&&e.start+r.duration<=now)||
            !adjusted(r,people[e.target])||next(r,e,now)<until)return false;
        last=e.serial;
        I count=0;
        for(auto& x:live)if(x.rule==e.rule&&x.target==e.target&&(r.policy!=Stack::refresh||x.source==e.source))++count;
        if(count>r.limit)return false;
    }
    if(q.op==3){
        // The final pulse is included. Resolve same-tick pulses before removing expired records.
        for(auto& e:live){
            const auto& r=rules[e.rule];
            if(r.period&&until>now&&(until-e.start)%r.period==0)apply(r,people[e.target]);
        }
        live.erase(std::remove_if(live.begin(),live.end(),[&](const Entry& e){
            const auto d=rules[e.rule].duration;return d&&e.start+d==until;
        }),live.end());
    }else if(q.op){
        if(!index(q.rule,rules.size())||!index(q.source,people.size())||!index(q.target,people.size()))return false;
        const auto& r=rules[q.rule];
        auto matches=[&](const Entry& e){return e.target==q.target&&e.rule==q.rule;};
        if(q.op==2){
            auto it=std::find_if(live.begin(),live.end(),[&](const Entry& e){return matches(e)&&e.source==q.source&&e.serial==q.serial;});
            if(it==live.end())return false;
            live.erase(it);
        }else{
            if(q.serial!=state.sequence+1||q.serial>end||!adjusted(r,people[q.target])||r.duration>end-now)return false;
            auto& target=people[q.target];
            if(r.kind==Kind::resource&&r.field==target.health&&target.policy==Life::permanent&&!target.current[r.field])return false;
            if(r.cost){
                auto& v=people[q.source].current[r.cost_pool];
                if(v<r.cost)return false;
                auto& source=people[q.source];
                if(r.cost_pool==source.health&&v==r.cost){
                    if(source.policy==Life::protected_actor)return false;
                    source.fell=true;
                }
                v-=r.cost;
            }
            if(r.kind==Kind::resource&&!r.duration)apply(r,people[q.target]);
            else{
                if(r.policy==Stack::refresh){
                    live.erase(std::remove_if(live.begin(),live.end(),[&](const Entry& e){return matches(e)&&e.source==q.source;}),live.end());
                }else if(std::count_if(live.begin(),live.end(),matches)>=r.limit)return false;
                if(live.size()>=128)return false;
                live.push_back({q.serial,q.rule,q.source,q.target,now});
            }
            state.sequence=q.serial;
        }
    }
    candidate.bonus.assign(people.size(),std::vector<I>(std::size_t(stats)));
    for(auto& e:live){
        const auto& r=rules[e.rule];
        if(r.kind==Kind::stat)candidate.bonus[e.target][r.field]+=adjusted(r,people[e.target]);
        candidate.due=std::min(candidate.due,next(r,e,until));
    }
    result=std::move(candidate);
    return true;
}
}
