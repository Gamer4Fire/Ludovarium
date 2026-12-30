#pragma once
#include <algorithm>
#include <cassert>
#include <cstdint>
#include <vector>
#include <utility>
#include "agenda.hpp"

namespace roads {
using Tick = std::int64_t;
using Id = std::int32_t;
using Count = std::int32_t;
constexpr Tick limit = 9007199254740000LL;
constexpr Id none = -1;
struct Point { std::int32_t x{}, z{}; };
inline Count distance(Point a, Point b) {
    return std::max(a.x,b.x)-std::min(a.x,b.x)+std::max(a.z,b.z)-std::min(a.z,b.z);
}
struct Road { Id a{}, b{}; bool open{}; };
struct Shift {
    Id home{}, destination{}, buyer{none};
    Tick start{}, end{};
    Count price{}, cash{}, food{}, hunger{}, fatigue{}, berth{};
    bool work{};
};
struct Plan {
    std::vector<Point> nodes;
    std::vector<Road> links;
    std::vector<Shift> shifts;
    Tick hunger{}, fatigue{}, meal{}, sleep{}, service{};
    Count relief{}, days{}, pocket{};
};
enum class Job : Count { idle, walk, travel, queue, blocked, post, eat, rest, trade, done, await };
enum class Kind : Count { shift, depart, detour, contention, enter, arrive, eat, sleep, sale, staff, blocked, close, open, off, wage, home, shortfall, purchase, missed, empty };
struct Event { Tick tick{}; Id actor{}, target{}; Kind kind{}; Count amount{}; };
struct Actor {
    Id node{}, lane{none}, owner{}, trading{none};
    Count cash{}, food{}, hunger{}, fatigue{}, revision{};
    Job job{};
    Point from{}, to{};
    Tick start{}, due{};
    bool active{}, left{}, arrived{}, sold{}, retired{}, returning{}, empty{};
    Tick offset{};
};

class Network {
    Plan plan;
    std::vector<Actor> actors;
    std::vector<Event> events, receipts;
    Count stored_cash{}, stored_food{};
    Tick base{}, changes{};
    bool ongoing() const { return plan.days==-1; }
    Tick now{};
    Count meals{}, wallet{}, provisions{};
    static constexpr Tick day=86400;
    static bool index(Id id, std::size_t size) { return id>=0 && static_cast<std::size_t>(id)<size; }
    Id other(Id edge,Id node) const {
        const auto& r=plan.links[edge];
        return r.a==node?r.b:(r.b==node?r.a:none);
    }
    // Small bounded graph. Equal distances settle in node ID order.
    Id route(Id from, Id goal, bool ignore_closures) const {
        constexpr Count inf=10000000;
        const auto size=static_cast<Id>(plan.nodes.size());
        std::vector<Count> cost(plan.nodes.size(),inf);
        std::vector<Id> first(plan.nodes.size(),none);
        std::vector<bool> used(plan.nodes.size());
        cost[from]=0;
        for(Id pass=0;pass<size;++pass){
            Id u=none;
            for(Id v=0;v<size;++v)
                if(!used[v] && cost[v]<inf && (u==none || cost[v]<cost[u])) u=v;
            if(u==none || u==goal) break;
            used[u]=true;
            for(Id e=0;e<static_cast<Id>(plan.links.size());++e){
                const Id v=other(e,u);
                if(v==none || (!ignore_closures && !plan.links[e].open)) continue;
                const Count d=cost[u]+distance(plan.nodes[u],plan.nodes[v]);
                if(d<cost[v]){ cost[v]=d; first[v]=u==from?e:first[u]; }
            }
        }
        return first[goal];
    }
    void record(Id id,Kind kind,Id target=none,Count amount=0) {
        events.push_back({now,id,target,kind,amount});
        if(ongoing() && (kind==Kind::wage || kind==Kind::sale || kind==Kind::purchase || kind==Kind::eat))
            receipts.push_back(events.back());
    }
    Point porch(Id node,Count offset) const {
        auto p=plan.nodes[node];
        p.x+=100; p.z+=offset*100;
        return p;
    }
    void begin(Actor& a,Job job,Tick duration) {
        assert(duration>0 && now<=limit-duration);
        a.job=job; a.start=now; a.due=now+duration;
    }
    bool walk(Actor& a,Point target,Job job=Job::walk) {
        if(!distance(a.from,target)) return false;
        a.to=target;
        if(a.from.x!=target.x) a.to.z=a.from.z;
        begin(a,job,distance(a.from,a.to)/4);
        return true;
    }
    bool available(Id edge) const {
        for(const auto& a:actors) if(a.lane==edge) return false;
        return true;
    }
    void complete(Id id) {
        auto& a=actors[id];
        const auto& s=plan.shifts[id];
        if(!a.due || a.due!=now) return;
        a.due=0;
        a.from=a.to;
        if(a.job==Job::travel){
            a.node=other(a.lane,a.node);
            a.lane=none;
            a.arrived=!a.returning && a.node==s.destination;
            record(id,a.arrived?Kind::arrive:Kind::enter,a.node);
        } else if(a.job==Job::eat){
            settlement::Posting meal;
            if(!meal.prepare(a.food,0,1,true)){ a.job=Job::idle; return; }
            a.food=meal.debit; ++meals; ++a.revision;
            a.hunger=std::max(0,a.hunger-plan.relief);
            record(id,Kind::eat,a.node,1);
        } else if(a.job==Job::rest){
            a.fatigue=std::max(0,a.fatigue-plan.relief);
            record(id,Kind::sleep,a.node);
        } else if(a.job==Job::trade){
            auto& buyer=actors[s.buyer];
            // Both parties reserved until completion. Validate before posting.
            settlement::Trade sale;
            if(settlement::Action::commit(distance(buyer.from,a.from)<=200,buyer.trading==id,a.owner==id) &&
               sale.prepare(buyer.cash,a.cash,s.price,0,0,0)){
                buyer.cash=sale.money.debit; a.cash=sale.money.credit;
                if(!s.work) a.owner=s.buyer;
                a.sold=true;
                ++a.revision; ++buyer.revision;
                record(id,s.work?Kind::wage:Kind::sale,s.buyer,s.price);
            }
            buyer.trading=none;
        }
        a.job=Job::idle;
    }
    void decide(Id id) {
        auto& a=actors[id];
        const auto& s=plan.shifts[id];
        if(a.due || a.trading!=none || a.retired) return;
        const bool seller=s.buyer!=none;
        const settlement::Window hours{a.offset+s.start,a.offset+s.end};
        if(!a.active && !a.returning && hours.contains(now)){
            a.active=true; record(id,Kind::shift,a.node);
        }
        if(now>=hours.last || a.sold || a.returning){
            if(!a.returning && s.work && !a.sold) record(id,Kind::missed,a.node);
            a.returning=true;
            if(plan.days && a.node!=s.home){
                travel(id,s.home);
                return;
            }
            if(walk(a,porch(a.node,s.berth))) return;
            if(plan.days && seller) record(id,Kind::home,a.node);
            record(id,Kind::off,a.node);
            a.job=Job::done;
            a.active=false;
            const Tick next=(now/day+(now%day>=s.start?1:0))*day;
            a.offset=std::max(a.offset+day,next);
            if((!seller || s.work) && (ongoing() || a.offset<day*plan.days)){
                a.left=false; a.arrived=false; a.returning=false; a.sold=false;
            } else a.retired=true;
            return;
        }
        if(a.job==Job::done && !a.active) return;
        if(plan.days && !a.empty && a.hunger>=settlement::hungry && !a.food){
            a.empty=true;
            record(id,Kind::empty,a.node);
        }
        // Same need thresholds, action durations and fixed slots for all roles.
        const Count eat=a.food>0?settlement::need_score(a.hunger,false):0;
        const Count sleep=a.node==s.home?settlement::need_score(a.fatigue,true):0;
        using Goal=settlement::Goal;
        std::vector<settlement::Offer> offers;
        if(eat && settlement::Action{now,plan.meal,true,false}.deadline(hours.last)>=0)
            offers.push_back({Goal::eat,1,-1,0});
        if(sleep && settlement::Action{now,plan.sleep,true,false}.deadline(hours.last)>=0)
            offers.push_back({Goal::sleep,1,0,0});
        if(a.active) offers.push_back({Goal::work,1,0,s.price});
        if(offers.empty()) return;
        const Goal priority=eat>=sleep?Goal::eat:Goal::sleep;
        Goal goal=Goal::work;
        for(const auto& offer:offers){
            if(offer.effect==priority){ goal=priority; break; }
            if(offer.effect!=Goal::work) goal=offer.effect;
        }
        const auto decision=settlement::plan(goal,offers,a.food,a.cash,24);
        if(decision.path.empty()) return;
        const auto selected=offers[decision.path.front()].effect;
        if(selected==Goal::eat){ begin(a,Job::eat,plan.meal); return; }
        if(selected==Goal::sleep){
            if(!walk(a,porch(a.node,s.berth))) begin(a,Job::rest,plan.sleep);
            return;
        }
        if(!seller){
            if(walk(a,porch(a.node,1))) return;
            if(a.job!=Job::post) record(id,Kind::staff,a.node);
            a.job=Job::post;
            return;
        }
        if(a.node!=s.destination){ travel(id,s.destination); return; }
        if(walk(a,plan.nodes[a.node])) return;
        auto& buyer=actors[s.buyer];
        a.job=Job::await;
        if(s.work && buyer.cash<s.price){
            record(id,Kind::shortfall,s.buyer,s.price);
            a.returning=true;
            if(a.node!=s.home) travel(id,s.home);
            else walk(a,porch(s.home,s.berth));
            return;
        }
        const settlement::Action service{now,plan.service,buyer.job==Job::post && buyer.cash>=s.price,buyer.trading!=none};
        if(service.deadline(std::min(hours.last,buyer.offset+plan.shifts[s.buyer].end))>=0){
            buyer.trading=id;
            begin(a,Job::trade,plan.service);
        }
    }
    void travel(Id id,Id goal) {
        auto& a=actors[id];
        if(walk(a,plan.nodes[a.node])) return;
        const Id edge=route(a.node,goal,false);
        if(edge==none || !available(edge)){
            const Job job=edge==none?Job::blocked:Job::queue;
            if(a.job!=job) record(id,edge==none?Kind::blocked:Kind::contention,edge);
            a.job=job;
            return;
        }
        if(!a.left && !a.returning){ record(id,Kind::depart,a.node); a.left=true; }
        if(route(a.node,goal,true)!=edge) record(id,Kind::detour,edge);
        a.lane=edge;
        walk(a,plan.nodes[other(edge,a.node)],Job::travel);
    }
    Id count() const { return static_cast<Id>(actors.size()); }
    void dispatch(bool clock_event) {
        for(Id i=0;i<count();++i){
            auto& a=actors[i];
            if(clock_event && !a.retired){
                a.hunger=settlement::need(a.hunger,now,plan.hunger);
                a.fatigue=settlement::need(a.fatigue,now,plan.fatigue);
            }
            complete(i);
        }
        // Staff before service requests. Ties use immutable author slots.
        for(bool seller:{false,true})
            for(Id i=0;i<count();++i) if((plan.shifts[i].buyer!=none)==seller) decide(i);
    }
    static bool valid(const Plan& p) {
        if(p.nodes.size()<2 || p.nodes.size()>12 || p.shifts.empty() || p.shifts.size()>24 ||
           p.links.empty() || p.links.size()>24 || p.relief<1 || p.relief>1000) return false;
        if(p.days< -1 || p.days>30 || p.pocket<0 || p.pocket>100) return false;
        if(p.days && (p.hunger<60 || p.fatigue<60 || p.relief<10)) return false;
        for(Tick v:{p.hunger,p.fatigue,p.sleep,p.meal,p.service}) if(v<1 || v>3600) return false;
        for(auto n:p.nodes) if(n.x<500 || n.z<500 || n.x>20000 || n.z>20000 || n.x%100 || n.z%100) return false;
        for(const auto& r:p.links){
            if(!index(r.a,p.nodes.size()) || !index(r.b,p.nodes.size())) return false;
            auto u=p.nodes[r.a],v=p.nodes[r.b];
            if((u.x==v.x)==(u.z==v.z)) return false;
        }
        for(const auto& s:p.shifts){
            if(!index(s.home,p.nodes.size()) || !index(s.destination,p.nodes.size()) ||
               s.start<1 || s.end<=s.start || s.end>day || s.berth<2 || s.berth>9) return false;
            for(Count v:{s.cash,s.food,s.hunger,s.fatigue,s.price}) if(v<0 || v>100) return false;
            if(s.work && !p.days) return false;
            if(s.buyer==none){ if(s.work || s.home!=s.destination || s.price) return false; }
            else if(!index(s.buyer,p.shifts.size()) || (s.home==s.destination && !s.work) || !s.price ||
                p.shifts[s.buyer].buyer!=none || p.shifts[s.buyer].home!=s.destination) return false;
        }
        return true;
    }
public:
    bool configure(const Plan& p) {
        if(!valid(p)) return false;
        Network candidate;
        candidate.plan=p;
        candidate.wallet=p.pocket;
        for(const auto& s:p.shifts){
            Actor a;
            a.node=s.home; a.from=a.to=candidate.porch(a.node,s.berth);
            a.food=s.food; a.cash=s.cash; a.hunger=s.hunger; a.fatigue=s.fatigue;
            a.owner=candidate.count();
            candidate.actors.push_back(a);
        }
        candidate.dispatch(false);
        *this=std::move(candidate);
        return true;
    }
    bool advance(Tick target) {
        if(ongoing() && (target>limit-3*day || target>base+day)) return false;
        if(actors.empty() || target<now || target>limit) return false;
        while(now<target){
            Tick next=limit;
            for(Id i=0;i<count();++i){
                const auto& a=actors[i];
                if(a.retired) continue;
                const auto& s=plan.shifts[i];
                if(a.due) next=std::min(next,a.due);
                for(Tick t:{a.offset+s.start,a.offset+s.end}) if(t>now) next=std::min(next,t);
                if(now<a.offset+s.end) for(Tick d:{plan.hunger,plan.fatigue}) next=std::min(next,now+d-now%d);
            }
            if(next>target || next==limit){ now=target; break; }
            now=next;
            dispatch(true);
        }
        return true;
    }
    bool toggle(Id edge) {
        if(!index(edge,plan.links.size()) || !available(edge)) return false;
        auto& r=plan.links[edge];
        r.open=!r.open;
        if(ongoing()) ++changes;
        record(none,r.open?Kind::open:Kind::close,edge);
        dispatch(false);
        return true;
    }
    bool purchase(Id id,Point player) {
        if(!plan.days || !index(id,actors.size()) || player.x<0 || player.x>20000 || player.z<0 || player.z>20000) return false;
        auto& a=actors[id];
        if(distance(player,position(a))>250 || a.job==Job::rest || a.food<=(a.job==Job::eat?1:0)) return false;
        settlement::Trade exchange;
        if(!exchange.prepare(wallet,a.cash,1,1,a.food,provisions)) return false;
        wallet=exchange.money.debit;
        a.cash=exchange.money.credit;
        a.food=exchange.goods.debit;
        provisions=exchange.goods.credit;
        ++a.revision;
        record(id,Kind::purchase,none,1);
        return true;
    }
    #include "checkpoint.inc"
    Count coins() const { return wallet; }
    Count food() const { return provisions; }
    Tick time() const { return now; }
    Count eaten() const { return meals; }
    const auto& residents() const { return actors; }
    const auto& history() const { return events; }
    Point position(const Actor& a) const {
        if(!a.due || !distance(a.from,a.to)) return a.from;
        return {settlement::step(a.from.x,a.to.x,now-a.start),settlement::step(a.from.z,a.to.z,now-a.start)};
    }
};
}
