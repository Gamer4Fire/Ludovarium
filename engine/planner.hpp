#pragma once
#include <algorithm>
#include <tuple>
#include "agenda.hpp"
#include "exact_json.hpp"
// Bounded uniform-cost search over immutable, already grounded offers.
// Resource deltas encode prerequisites (food and funds must stay nonnegative).
class LifePlanner : public RefCounted {
    GDCLASS(LifePlanner, RefCounted)
    static settlement::Goal effect(const String& value){
        using Goal=settlement::Goal;
        if(value=="eat") return Goal::eat;
        if(value=="sleep") return Goal::sleep;
        if(value=="work") return Goal::work;
        if(value=="escape") return Goal::escape;
        return Goal::supply;
    }
protected:
    static void _bind_methods() {
        ClassDB::bind_method(D_METHOD("validate_source","text","kind"),&LifePlanner::validate_source);
        ClassDB::bind_method(D_METHOD("on_shift","tick","first","last"),&LifePlanner::on_shift);
        ClassDB::bind_method(D_METHOD("claim","tick","duration","available","occupied"),&LifePlanner::claim);
        ClassDB::bind_method(D_METHOD("commit_action","access","owns","fresh"),&LifePlanner::commit_action);
        ClassDB::bind_method(D_METHOD("motion","from","to","ticks"),&LifePlanner::motion);
        ClassDB::bind_method(D_METHOD("accrue","value","tick","interval"),&LifePlanner::accrue);
        ClassDB::bind_method(D_METHOD("score_need","value","sleep"),&LifePlanner::score_need);
        ClassDB::bind_method(D_METHOD("posting","source","destination","amount","consume"),&LifePlanner::posting);
        ClassDB::bind_method(D_METHOD("plan","goal","offers","food","cash","budget"),&LifePlanner::plan);
    }
public:
    bool validate_source(const String& source,const String& kind) const {
        const std::u32string_view view(source.ptr(),static_cast<std::size_t>(source.length()));
        interchange::Scanner reader(view,kind!="save");
        if(kind=="instances") return reader.check(U".instances[]");
        if(kind=="definitions") return reader.check(U".definitions[]");
        return (kind=="save" || kind=="content") && reader.check();
    }
    static bool tick_value(const Variant& v,settlement::Tick& t) {
        if(v.get_type()!=Variant::INT) return false;
        t=static_cast<std::int64_t>(v);
        return t>=0 && t<=settlement::ceiling;
    }
    bool on_shift(const Variant& tick,const Variant& first,const Variant& last) const {
        settlement::Tick t{},a{},b{};
        if(!tick_value(tick,t) || !tick_value(first,a) || !tick_value(last,b) || b>settlement::day) return false;
        return settlement::Window{a,b}.contains(t%settlement::day);
    }
    std::int64_t claim(const Variant& tick,const Variant& duration,const Variant& access,const Variant& busy) const {
        settlement::Tick t{},d{};
        if(!tick_value(tick,t) || !tick_value(duration,d) || access.get_type()!=Variant::BOOL || busy.get_type()!=Variant::BOOL) return -1;
        return settlement::Action{t,d,static_cast<bool>(access),static_cast<bool>(busy)}.deadline();
    }
    bool commit_action(const Variant& access,const Variant& owns,const Variant& fresh) const {
        return access.get_type()==Variant::BOOL && owns.get_type()==Variant::BOOL && fresh.get_type()==Variant::BOOL &&
            settlement::Action::commit(static_cast<bool>(access),static_cast<bool>(owns),static_cast<bool>(fresh));
    }
    std::int32_t motion(const Variant& from,const Variant& to,const Variant& ticks) const {
        settlement::Count a{},b{};
        settlement::Tick t{};
        if(!quantity(from,a) || !quantity(to,b) || !tick_value(ticks,t)) return -1;
        return settlement::step(a,b,t);
    }
    std::int32_t accrue(const Variant& value,const Variant& tick,const Variant& interval) const {
        settlement::Count a{},d{};
        settlement::Tick t{};
        if(!quantity(value,a) || a>100 || !quantity(interval,d) || !d || !tick_value(tick,t)) return -1;
        return settlement::need(a,t,d);
    }
    static bool quantity(const Variant& input, settlement::Count& out) {
        if(input.get_type()!=Variant::INT) return false;
        const auto value=static_cast<std::int64_t>(input);
        if(value<0 || value>settlement::capacity) return false;
        out=static_cast<settlement::Count>(value);
        return true;
    }
    std::int32_t score_need(const Variant& value,const Variant& sleep) const {
        settlement::Count n{};
        if(!quantity(value,n) || n>100 || sleep.get_type()!=Variant::BOOL) return -1;
        return settlement::need_score(n,static_cast<bool>(sleep));
    }
    Array posting(const Variant& source,const Variant& destination,const Variant& amount,const Variant& consume) const {
        settlement::Count a{}, b{}, n{};
        settlement::Posting leg;
        if(!quantity(source,a) || !quantity(destination,b) || !quantity(amount,n) ||
           consume.get_type()!=Variant::BOOL || !leg.prepare(a,b,n,static_cast<bool>(consume))) return {};
        return Array::make(leg.debit,leg.credit);
    }
    Dictionary plan(String goal, Array offers,const Variant& food,const Variant& cash,const Variant& budget) const {
        using namespace settlement;
        std::vector<std::pair<String,Offer>> records;
        Count meals{},coins{},cap{};
        if(offers.size()>24 || !quantity(food,meals) || !quantity(cash,coins) ||
           !quantity(budget,cap) || cap>24 || effect(goal)==Goal::supply) return {};
        for(std::int64_t i=0;i<offers.size();++i){
            if(offers[i].get_type()!=Variant::DICTIONARY) return {};
            const Dictionary d=offers[i];
            if(d.get("key",Variant()).get_type()!=Variant::STRING || d.get("effect",Variant()).get_type()!=Variant::STRING ||
               !RecordSet::number(d.get("cost",Variant()),1,100000,true) ||
               !RecordSet::number(d.get("food",Variant()),-10000,10000,true) ||
               !RecordSet::number(d.get("cash",Variant()),-10000,10000,true)) return {};
            records.emplace_back(String(d["key"]),Offer{effect(d["effect"]),Count(d["cost"]),Count(d["food"]),Count(d["cash"])});
        }
        std::sort(records.begin(),records.end(),[](const auto& a,const auto& b){return a.first<b.first;});
        std::vector<Offer> list;
        for(const auto& entry:records) list.push_back(entry.second);
        const auto answer=settlement::plan(effect(goal),list,meals,coins,cap);
        Dictionary result;
        Array path;
        for(Count i:answer.path) path.append(records[i].first);
        if(!answer.path.empty()) result["cost"]=answer.cost;
        result["path"]=path;
        result["expanded"]=answer.expanded;
        result["checks"]=answer.checks;
        result["peak"]=answer.peak;
        result["limited"]=answer.limited;
        return result;
    }
};
