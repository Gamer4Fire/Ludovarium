#pragma once
#include <algorithm>
#include <cstdint>
#include <vector>
#include <utility>
#include <array>
#include <set>

namespace story {
using Id=std::int32_t;
using Tick=std::int64_t;
constexpr Id none=-1;
enum class Resource:Id { person,place,skill,attribute,item,gate };
enum class Kind:Id { start,stage,setback,ending,reply,visit,chat,read };
enum class Test:Id { always,skill,attribute,knows,trust,carries,completed,incapacitated };
enum class Mark:Id { step,required,optional };
enum class Effect:Id { progress,pay,open };
enum class Reason:Id { ready,invalid,stage,spent,distant,condition,pending,funds,blocked };
struct Node {
    Kind kind{};
    Id from{none},to{none},subject{none};
    Test test{};
    Id ref{none},minimum{};
    Mark mark{};
    Effect effect{};
    Id target{none},amount{},topic{none};
    Id quest{};
    bool action() const {return kind==Kind::reply || kind==Kind::visit || kind==Kind::read;}
};
struct World {
    std::vector<Resource> refs;
    std::vector<Node> graph;
    bool network{};
};
struct Entry { Id action{}; Tick tick{}; Id observation{}; };
struct Request {
    Entry entry;
    Id distance_cm{},funds{};
    bool available{},deliberate{};
};
class Machine {
    World spec;
    std::vector<Id> current;
    std::vector<Id> diagnostic;
    std::vector<Entry> entries;
    static bool index(Id k,std::size_t count){return k>=0 && static_cast<std::size_t>(k)<count;}
    static bool reference(const World& w,Id id,Resource type){
        return index(id,w.refs.size()) && w.refs[id]==type;
    }
    static bool valid(const World& w,const Node& n){
        using R=Resource;
        if(n.kind<Kind::start || n.kind>Kind::read || n.quest<0 || n.quest>=8 || n.test<Test::always || n.test>Test::incapacitated ||
           n.effect<Effect::progress || n.effect>Effect::open || n.mark<Mark::step || n.mark>Mark::optional) return false;
        if(!n.action() && n.kind!=Kind::chat) return n.from==none && n.to==none && n.subject==none && n.test==Test::always &&
            n.ref==none && !n.minimum && n.mark==Mark::step && n.effect==Effect::progress && n.target==none && !n.amount && n.topic==none;
        const auto& g=w.graph;
        if(n.kind==Kind::chat){
            if(n.from!=none || n.to!=none || n.effect!=Effect::progress || n.mark!=Mark::step) return false;
        } else if(!index(n.from,g.size()) || !index(n.to,g.size()) || g[n.from].kind>=Kind::ending || g[n.from].quest!=n.quest || g[n.to].quest!=n.quest ||
           g[n.to].kind>=Kind::reply || (n.from==n.to)!=(n.mark!=Mark::step) || (n.from!=n.to && g[n.to].kind==Kind::start)) return false;
        const bool talk=n.kind!=Kind::visit && n.kind!=Kind::read;
        if(!reference(w,n.subject,talk?R::person:R::place) || n.topic<0 || n.topic>=128 ||
           n.minimum<0 || n.minimum>1000) return false;
        switch(n.test){
        case Test::always: if(n.ref!=none || n.minimum) return false; break;
        case Test::skill: if(!reference(w,n.ref,R::skill) || !n.minimum) return false; break;
        case Test::attribute: if(!reference(w,n.ref,R::attribute) || !n.minimum) return false; break;
        case Test::knows: if(!talk || n.minimum!=1 || !(reference(w,n.ref,R::person)||reference(w,n.ref,R::place))) return false; break;
        case Test::trust: if(!talk || !reference(w,n.ref,R::person) || n.minimum<1 || n.minimum>100) return false; break;
        case Test::carries: if(!reference(w,n.ref,R::item) || !n.minimum) return false; break;
        case Test::incapacitated: if(!reference(w,n.ref,R::person)||n.minimum!=1)return false; break;
        case Test::completed: if(!index(n.ref,g.size()) || !g[n.ref].action() || n.minimum!=1) return false; break;
        }
        if(n.effect==Effect::pay) return !w.network && talk && n.target==n.subject && n.amount>=1 && n.amount<=1000;
        if(n.effect==Effect::open) return w.network && reference(w,n.target,R::gate) && !n.amount;
        return n.target==none && !n.amount;
    }
    bool seen(Id id) const {
        return std::any_of(entries.begin(),entries.end(),[id](const Entry& e){return e.action==id;});
    }
    Reason inspect(const Entry& e) const {
        if(!index(e.action,spec.graph.size()) || e.tick<0 || e.tick>9007199254740000LL ||
           (!entries.empty() && entries.back().tick>e.tick) || e.observation<0 || e.observation>1000000) return Reason::invalid;
        const auto& n=spec.graph[e.action];
        if(n.kind!=Kind::chat && (!n.action() || n.from!=current[n.quest])) return Reason::stage;
        if(seen(e.action)) return Reason::spent;
        if(n.test==Test::completed ? !seen(n.ref) : e.observation<n.minimum) return Reason::condition;
        if((n.test==Test::always || n.test==Test::completed) && e.observation!=0) return Reason::invalid;
        if(((n.test==Test::knows||n.test==Test::incapacitated) && e.observation>1) || (n.test==Test::trust && e.observation>100) ||
           ((n.test==Test::skill || n.test==Test::attribute) && e.observation>1000)) return Reason::invalid;
        if(n.mark==Mark::step)
            for(Id k=0;k<static_cast<Id>(spec.graph.size());++k){
                const auto& row=spec.graph[k];
                if(row.from==n.from && row.mark==Mark::required && !seen(k)) return Reason::pending;
            }
        return Reason::ready;
    }
    void commit(const Entry& e){
        entries.push_back(e);
        const auto& n=spec.graph[e.action];
        current[n.quest]=n.to;
    }
public:
    const auto& issues() const {return diagnostic;}
    using State=std::array<bool,256>;
    Id configure(const World& w){
        return validate(w,[](const State&,State&){return true;});
    }
    template<class Gate> Id validate(const World& w,Gate gate){
        diagnostic.clear();
        if(w.refs.size()>4096 || w.graph.empty() || w.graph.size()>128) return -1;
        for(auto r:w.refs) if(r<Resource::person || r>Resource::gate) return -1;
        const auto size=static_cast<Id>(w.graph.size());
        std::vector<Id> roots;
        std::vector<bool> finish(w.graph.size());
        for(Id i=0;i<size;++i){
            const auto& n=w.graph[i];
            if(!valid(w,n)) return i+1;
            if(static_cast<Id>(roots.size())<=n.quest) roots.resize(static_cast<std::size_t>(n.quest)+1,none);
            if(n.kind==Kind::start){
                if(roots[n.quest]!=none) return -2;
                roots[n.quest]=i;
            }
            finish[i]=n.kind==Kind::ending || n.kind==Kind::chat;
            if(n.kind<Kind::reply) continue;
            for(Id j=0;j<i;++j){
                const auto& other=w.graph[j];
                if(other.kind<Kind::reply || n.subject!=other.subject) continue;
                if(n.from==other.from || n.quest!=other.quest || n.kind==Kind::chat || other.kind==Kind::chat){
                    if((n.kind==Kind::visit && other.kind==Kind::visit) || n.topic==other.topic){
                        diagnostic={i,j}; return -3;
                    }
                }
            }
        }
        if(std::find(roots.begin(),roots.end(),none)!=roots.end()) return -2;
        for(Id pass=0;pass<size;++pass) for(const auto& n:w.graph)
            if(n.action() && finish[n.to]) finish[n.from]=true;
        for(Id i=0;i<size;++i) if(w.graph[i].kind<Kind::reply && !finish[i]){
            diagnostic={i}; return -4;
        }
        // Every non-chat transition consumes a fresh bit. A trapped history therefore has a terminal witness.
        // Keep branch histories separate, including through reconvergence.
        State start{},reached{};
        for(auto root:roots) start[root]=true;
        std::vector<State> pending{start};
        std::set<State> expanded;
        Id work=0;
        std::vector<Id> trap;
        while(!pending.empty()){
            State state=pending.back(); pending.pop_back();
            if(!expanded.insert(state).second) continue;
            if(expanded.size()>4096) return -5;
            bool exits=false;
            State locked{},blocked{};
            if(!gate(state,blocked)) return -5;
            for(Id i=0;i<size;++i){
                if(state[i]) reached[i]=true;
                const auto& n=w.graph[i];
                if(n.mark==Mark::required && !state[128+i]) locked[n.from]=true;
                if(!blocked[i] && n.kind==Kind::chat && (n.test!=Test::completed || state[128+n.ref])) reached[i]=true;
            }
            for(Id i=0;i<size;++i){
                if(++work>2000000) return -5;
                const auto& n=w.graph[i];
                if(blocked[i] || !n.action() || !state[n.from] || (locked[n.from] && n.mark==Mark::step) ||
                   state[128+i] || (n.test==Test::completed && !state[128+n.ref])) continue;
                reached[i]=true;
                exits=true;
                State next=state;
                next[n.from]=false; next[n.to]=true; next[128+i]=true;
                if(pending.size()>=8192) return -5;
                pending.push_back(next);
            }
            if(!exits && trap.empty()){
                for(Id i=0;i<size;++i) if(state[i] && w.graph[i].kind!=Kind::ending) trap.push_back(i);
                if(!trap.empty()){
                    for(Id i=0;i<size;++i) if(state[128+i]) trap.push_back(i);
                    for(Id i=0;i<size;++i){
                        const auto& n=w.graph[i];
                        if(n.action() && state[n.from] && !state[128+i]) trap.push_back(i);
                    }
                }
            }
        }
        for(Id i=0;i<size;++i) if(!reached[i]) diagnostic.push_back(i);
        if(!diagnostic.empty()) return -4;
        if(!trap.empty()){diagnostic=std::move(trap);return -6;}
        spec=w; current=std::move(roots); entries.clear();
        return 0;
    }
    template<class Gate> Id audit(Gate gate){
        Machine probe;
        auto code=probe.validate(spec,gate);
        diagnostic=probe.issues();
        return code;
    }
    Id stage() const {return current.empty()?none:current.front();}
    const auto& stages() const {return current;}
    const auto& history() const {return entries;}
    Reason check(const Request& q) const {
        const auto reason=inspect(q.entry);
        if(reason!=Reason::ready) return reason;
        const auto& n=spec.graph[q.entry.action];
        if((n.kind==Kind::read)!=q.deliberate) return Reason::invalid;
        if(q.distance_cm<0 || q.distance_cm>(n.kind==Kind::visit || n.kind==Kind::read?220:270)) return Reason::distant;
        if(n.effect==Effect::pay && (q.funds<n.amount || q.funds>1000000)) return Reason::funds;
        if(n.effect==Effect::open && !q.available) return Reason::blocked;
        return Reason::ready;
    }
    template<class Post> bool execute(const Request& q,Post post){
        if(check(q)!=Reason::ready) return false;
        if(spec.graph[q.entry.action].kind==Kind::chat) return true;
        Machine candidate=*this;
        candidate.commit(q.entry);
        if(!post(spec.graph[q.entry.action])) return false;
        *this=std::move(candidate);
        return true;
    }
    bool restore(const std::vector<Entry>& journal,Tick tick){
        if(current.empty() || journal.size()>spec.graph.size() || tick<0 || tick>9007199254740000LL) return false;
        Machine candidate;
        if(candidate.configure(spec)) return false;
        for(const auto& e:journal){
            if(e.tick>tick || candidate.inspect(e)!=Reason::ready || spec.graph[e.action].kind==Kind::chat) return false;
            candidate.commit(e);
        }
        *this=std::move(candidate);
        return true;
    }
    bool preview(Id id){
        if(!index(id,spec.graph.size()) || spec.graph[id].kind>=Kind::reply) return false;
        current[spec.graph[id].quest]=id; entries.clear(); return true;
    }
};
}
