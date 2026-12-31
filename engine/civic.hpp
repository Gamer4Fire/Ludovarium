#pragma once
#include <algorithm>
#include <cstdint>
#include <map>
#include <set>
#include <vector>
#include <utility>
namespace civic {
using Id=std::int32_t;
using Tick=std::int64_t;
using Pair=std::pair<Id,Id>;
enum class Type:Id { player, person, property, service, reply, chat, faction };
enum class Rule:Id { ranks, member, relation, local, wider, clearance, witness, report,
                     needRank, needLocal, needWider, needEvidence, promote, credit, serviceScore };
enum class Action:Id { take, steal, notify, choice };
struct Record { Rule rule; Id a,b,value; };
struct Event { Action action; Id subject,observer; Tick tick; };
struct Group {Id ranks{},local{},wider{};};
struct Incident { Id source{},observer{}; bool reported{}; };
class Community {
    std::vector<Type> types;
    std::vector<Record> rules;
    std::map<Id,Group> groups;
    std::map<Pair,Id> members,relations;
    std::map<Id,Record> protectedBy,watch,report;
    std::map<Id,Incident> evidence;
    std::set<Id> choices;
    Tick last{};
    Id count{};
    bool is(Id a,Type t) const {return a>=0 && static_cast<std::size_t>(a)<types.size() && types[static_cast<std::size_t>(a)]==t;}
    bool node(Id a) const {return is(a,Type::reply)||is(a,Type::chat);}
    bool valid(const Record& r) const {
        const auto a=r.a,b=r.b,v=r.value;
        const bool grade=groups.count(b) && v>=1 && v<=groups.at(b).ranks;
        const bool score=v>=-100 && v<=100;
        switch(r.rule){
        case Rule::ranks:return groups.count(a) && b==a;
        case Rule::member:return (is(a,Type::person)||a==0) && grade;
        case Rule::relation:return groups.count(a)&&groups.count(b)&&a!=b&&score;
        case Rule::local:case Rule::wider:return groups.count(a)&&a==b&&score;
        case Rule::clearance:return (is(a,Type::property)||is(a,Type::service))&&grade;
        case Rule::witness:return is(a,Type::property)&&is(b,Type::person)&&v>0&&v<=30;
        case Rule::report:return is(a,Type::person)&&is(b,Type::person)&&a!=b&&score&&v<0;
        case Rule::needRank:return node(a)&&grade;
        case Rule::needLocal:case Rule::needWider:return node(a)&&groups.count(b)&&score;
        case Rule::needEvidence:return node(a)&&is(b,Type::person)&&(v==0||v==1);
        case Rule::promote:return is(a,Type::reply)&&grade;
        case Rule::credit:return is(a,Type::reply)&&groups.count(b)&&score;
        case Rule::serviceScore:return is(a,Type::service)&&groups.count(b)&&score;
        }
        return false;
    }
    Id setup(const std::vector<Type>& keys,const std::vector<Record>& rows){
        types=keys;
        if(!is(0,Type::player)||keys.size()>1024||rows.empty()||rows.size()>256) return -1;
        for(std::size_t i=1;i<keys.size();++i) if(keys[i]<=Type::player||keys[i]>Type::faction) return -1;
        Id index{};
        for(const auto& r:rows){
            ++index;
            if(r.rule==Rule::ranks){
                if(!is(r.a,Type::faction)||r.value<1||r.value>12||groups.count(r.a)) return index;
                groups[r.a].ranks=r.value;
            }
        }
        if(groups.empty()||groups.size()>32||static_cast<std::size_t>(std::count(keys.begin(),keys.end(),Type::faction))!=groups.size()) return -1;
        std::set<std::pair<Rule,Pair>> unique;
        index=0;
        for(const auto& r:rows){
            ++index;
            if(!valid(r)||!unique.emplace(r.rule,Pair{r.a,r.b}).second) return index;
            switch(r.rule){
            case Rule::member:members[{r.a,r.b}]=r.value;break;
            case Rule::relation:relations[{r.a,r.b}]=r.value;break;
            case Rule::local:groups.at(r.a).local=r.value;break;
            case Rule::wider:groups.at(r.a).wider=r.value;break;
            case Rule::clearance:if(!protectedBy.emplace(r.a,r).second) return index;break;
            case Rule::witness:if(!watch.emplace(r.a,r).second) return index;break;
            case Rule::report:if(!report.emplace(r.a,r).second) return index;break;
            default:break;
            }
        }
        for(const auto& w:watch) if(!protectedBy.count(w.first)) return -2;
        for(const auto& m:members) if(conflict(m.first.first,m.first.second)) return -3;
        rules=rows;
        return 0;
    }
    bool conflict(Id who,Id group) const {
        for(const auto& m:members) if(m.first.first==who && (relation(m.first.second,group)==-100||relation(group,m.first.second)==-100)) return true;
        return false;
    }
    static Id adjust(Id a,Id b){return std::clamp<Id>(a+b,-100,100);}
    bool apply(const Event& e){
        if(e.tick<last||e.tick>9007199254740000LL||count>=256) return false;
        const auto a=e.subject,b=e.observer;
        switch(e.action){
        case Action::choice:
            if(!is(a,Type::reply)||b!=0||!eligible(a)||!choices.insert(a).second) return false;
            for(const auto& r:rules) if(r.a==a){
                if(r.rule==Rule::promote){
                    if(conflict(0,r.b)) return false;
                    members[{0,r.b}]=std::max(rank(0,r.b),r.value);
                }
                if(r.rule==Rule::credit){
                    auto& g=groups.at(r.b);
                    g.wider=adjust(g.wider,r.value);
                }
            }
            break;
        case Action::take:
            if(!is(a,Type::property)||!protectedBy.count(a)||b!=0||!eligible(a)) return false;
            break;
        case Action::steal:
            if(!is(a,Type::property)||!protectedBy.count(a)||eligible(a)) return false;
            if(b!=0){
                if(!watch.count(a)||watch.at(a).b!=b) return false;
                auto& g=groups.at(protectedBy.at(a).b);
                g.local=adjust(g.local,-10);
            }
            evidence[count+1]={a,b,false};
            break;
        case Action::notify:{
            if(!evidence.count(a)) return false;
            auto& proof=evidence.at(a);
            if(proof.reported||!report.count(proof.observer)||report.at(proof.observer).b!=b) return false;
            proof.reported=true;
            auto& g=groups.at(protectedBy.at(proof.source).b);
            g.wider=adjust(g.wider,report.at(proof.observer).value);
            break;
        }
        default:return false;
        }
        ++count;
        last=e.tick;
        return true;
    }
public:
    Id rank(Id who,Id g) const {auto it=members.find({who,g});return it==members.end()?0:it->second;}
    Id relation(Id a,Id b) const {auto it=relations.find({a,b});return it==relations.end()?0:it->second;}
    bool knows(Id who,Id incident) const {
        if(!is(who,Type::person)||!evidence.count(incident)) return false;
        const auto& e=evidence.at(incident);
        return who==e.observer || (e.reported && report.at(e.observer).b==who);
    }
    bool informed(Id who) const {for(const auto& i:evidence) if(knows(who,i.first)) return true;return false;}
    bool eligible(Id key) const {
        if(key<=0||static_cast<std::size_t>(key)>=types.size()) return false;
        for(const auto& r:rules) if(r.a==key){
            switch(r.rule){
            case Rule::needRank:case Rule::clearance:if(rank(0,r.b)<r.value) return false;break;
            case Rule::needLocal:case Rule::serviceScore:if(groups.at(r.b).local<r.value) return false;break;
            case Rule::needWider:if(groups.at(r.b).wider<r.value) return false;break;
            case Rule::needEvidence:if(informed(r.b)!=(r.value==1)) return false;break;
            default:break;
            }
        }
        return true;
    }
    const auto& factions() const {return groups;}
    const auto& roster() const {return members;}
    const auto& ties() const {return relations;}
    const auto& incidents() const {return evidence;}
    Id load(const std::vector<Type>& keys,const std::vector<Record>& rows,const std::vector<Event>& log,Tick tick){
        if(log.size()>256||tick<0||tick>9007199254740000LL) return -4;
        Community next;
        const auto bad=next.setup(keys,rows);
        if(bad) return bad;
        for(const auto& e:log) if(e.tick>tick||!next.apply(e)) return -4;
        *this=std::move(next);
        return 0;
    }
};
}
