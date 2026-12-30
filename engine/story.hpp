#pragma once
#include <algorithm>
#include <cstdint>
#include <vector>
#include <utility>

namespace story {
using Id=std::int32_t;
using Tick=std::int64_t;
constexpr Id none=-1;
enum class Resource:Id { person,place,skill,attribute,item,gate };
enum class Kind:Id { start,stage,setback,ending,reply,visit };
enum class Test:Id { always,skill,attribute,knows,trust,carries,completed };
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
    bool action() const {return kind==Kind::reply || kind==Kind::visit;}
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
    bool available{};
};
class Machine {
    World spec;
    Id current{none};
    std::vector<Entry> entries;
    static bool index(Id k,std::size_t count){return k>=0 && static_cast<std::size_t>(k)<count;}
    static bool reference(const World& w,Id id,Resource type){
        return index(id,w.refs.size()) && w.refs[id]==type;
    }
    static bool valid(const World& w,const Node& n){
        using R=Resource;
        if(n.kind<Kind::start || n.kind>Kind::visit || n.test<Test::always || n.test>Test::completed ||
           n.effect<Effect::progress || n.effect>Effect::open || n.mark<Mark::step || n.mark>Mark::optional) return false;
        if(!n.action()) return n.from==none && n.to==none && n.subject==none && n.test==Test::always &&
            n.ref==none && !n.minimum && n.mark==Mark::step && n.effect==Effect::progress && n.target==none && !n.amount && n.topic==none;
        const auto& g=w.graph;
        if(!index(n.from,g.size()) || !index(n.to,g.size()) || g[n.from].action() || g[n.from].kind==Kind::ending ||
           g[n.to].action() || (n.from==n.to)!=(n.mark!=Mark::step) || (n.from!=n.to && g[n.to].kind==Kind::start)) return false;
        const bool talk=n.kind==Kind::reply;
        if(!reference(w,n.subject,talk?R::person:R::place) || n.topic<0 || n.topic>=128 ||
           n.minimum<0 || n.minimum>1000) return false;
        switch(n.test){
        case Test::always: if(n.ref!=none || n.minimum) return false; break;
        case Test::skill: if(!reference(w,n.ref,R::skill) || !n.minimum) return false; break;
        case Test::attribute: if(!reference(w,n.ref,R::attribute) || !n.minimum) return false; break;
        case Test::knows: if(!talk || n.minimum!=1 || !(reference(w,n.ref,R::person)||reference(w,n.ref,R::place))) return false; break;
        case Test::trust: if(!talk || !reference(w,n.ref,R::person) || n.minimum<1 || n.minimum>100) return false; break;
        case Test::carries: if(!reference(w,n.ref,R::item) || !n.minimum) return false; break;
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
        if(!n.action() || n.from!=current) return Reason::stage;
        if(seen(e.action)) return Reason::spent;
        if(n.test==Test::completed ? !seen(n.ref) : e.observation<n.minimum) return Reason::condition;
        if((n.test==Test::always || n.test==Test::completed) && e.observation!=0) return Reason::invalid;
        if((n.test==Test::knows && e.observation>1) || (n.test==Test::trust && e.observation>100) ||
           ((n.test==Test::skill || n.test==Test::attribute) && e.observation>1000)) return Reason::invalid;
        if(n.mark==Mark::step)
            for(Id k=0;k<static_cast<Id>(spec.graph.size());++k){
                const auto& row=spec.graph[k];
                if(row.from==current && row.mark==Mark::required && !seen(k)) return Reason::pending;
            }
        return Reason::ready;
    }
    void commit(const Entry& e){
        entries.push_back(e);
        current=spec.graph[e.action].to;
    }
public:
    // 0 success, negative graph-level errors, positive invalid row (one based).
    Id configure(const World& w){
        if(w.refs.size()>4096 || w.graph.empty() || w.graph.size()>128) return -1;
        for(auto r:w.refs) if(r<Resource::person || r>Resource::gate) return -1;
        Id root=none;
        const auto size=static_cast<Id>(w.graph.size());
        bool ending=false;
        for(Id i=0;i<size;++i){
            const auto& n=w.graph[i];
            if(!valid(w,n)) return i+1;
            if(n.kind==Kind::start){if(root!=none) return -2; root=i;}
            if(n.kind==Kind::ending) ending=true;
            if(!n.action()) continue;
            for(Id j=0;j<i;++j){
                const auto& b=w.graph[j];
                if(n.from==b.from && n.subject==b.subject && (n.kind==Kind::visit || n.topic==b.topic)) return -3;
            }
        }
        if(root==none || !ending) return -2;
        std::vector<bool> reachable(w.graph.size()),finish(w.graph.size());
        reachable[root]=true;
        for(Id i=0;i<size;++i) finish[i]=w.graph[i].kind==Kind::ending;
        for(Id pass=0;pass<size;++pass){
            for(Id i=0;i<size;++i){
                const auto& n=w.graph[i];
                if(!n.action()) continue;
                if(reachable[n.from] && (n.test!=Test::completed || reachable[n.ref])){
                    reachable[i]=true; reachable[n.to]=true;
                }
                if(finish[n.to]){finish[i]=true;finish[n.from]=true;}
            }
        }
        for(Id i=0;i<size;++i) if(!reachable[i] || !finish[i]) return -4;
        spec=w; current=root; entries.clear();
        return 0;
    }
    Id stage() const {return current;}
    const auto& history() const {return entries;}
    Reason check(const Request& q) const {
        const auto reason=inspect(q.entry);
        if(reason!=Reason::ready) return reason;
        const auto& n=spec.graph[q.entry.action];
        if(q.distance_cm<0 || q.distance_cm>(n.kind==Kind::reply?270:220)) return Reason::distant;
        if(n.effect==Effect::pay && (q.funds<n.amount || q.funds>1000000)) return Reason::funds;
        if(n.effect==Effect::open && !q.available) return Reason::blocked;
        return Reason::ready;
    }
    template<class Post> bool execute(const Request& q,Post post){
        if(check(q)!=Reason::ready) return false;
        Machine candidate=*this;
        candidate.commit(q.entry);
        if(!post(spec.graph[q.entry.action])) return false;
        *this=std::move(candidate);
        return true;
    }
    bool restore(const std::vector<Entry>& journal,Tick tick){
        if(current==none || journal.size()>spec.graph.size() || tick<0 || tick>9007199254740000LL) return false;
        Machine candidate;
        if(candidate.configure(spec)) return false;
        for(const auto& e:journal){
            if(e.tick>tick || candidate.inspect(e)!=Reason::ready) return false;
            candidate.commit(e);
        }
        *this=std::move(candidate);
        return true;
    }
    bool preview(Id id){
        if(!index(id,spec.graph.size()) || spec.graph[id].action()) return false;
        current=id; entries.clear(); return true;
    }
};
}
