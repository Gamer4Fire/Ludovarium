#pragma once
#include "settlement_rules.hpp"
#include <algorithm>
#include <cstdint>

namespace settlement {
using Tick=std::int64_t;
constexpr Tick day=86400;
constexpr Tick ceiling=9007199254740000LL;
struct Window {
    Tick first{}, last{};
    bool contains(Tick t) const { return first<=t && t<last; }
};
struct Action {
    Tick start{},duration{};
    bool available{},occupied{};
    // Check access and reserve the entire interval before accepting a task.
    Tick deadline(Tick closes=ceiling) const {
        if(!available || occupied || duration<=0 || duration>3600 || start<0 ||
           closes>ceiling || start>closes-duration) return -1;
        return start+duration;
    }
    static bool commit(bool access,bool owns,bool fresh){
        return access && owns && fresh;
    }
};
inline Count step(Count from,Count to,Tick elapsed){
    // Validated centimetres in [0,1,000,000]. Four centimetres per tick.
    const auto cm=static_cast<Count>(std::min<Tick>(elapsed,250000)*4);
    return from+std::clamp(to-from,-cm,cm);
}
inline Count need(Count value, Tick tick, Tick interval){
    return tick%interval==0?std::min(100,value+1):value;
}
struct Trade {
    Posting money,goods;
    bool prepare(Count funds,Count wallet,Count price,Count units,Count stock,Count destination){
        Posting a,b;
        if(!a.prepare(funds,wallet,price) || (units && !b.prepare(stock,destination,units))) return false;
        money=a; goods=b;
        return true;
    }
};
}
