#pragma once
#include <cstdint>

namespace settlement {
using Count = std::int32_t;
constexpr Count hungry=35;
constexpr Count tired=40;
constexpr Count capacity=1000000;
constexpr Count need_score(Count value, bool sleep) {
    return value>=(sleep?tired:hungry) ? value*10 : 0;
}

// Stage a fixed-slot posting. A missing recipient means consumption.
// Callers validate access and identity before committing all staged legs.
struct Posting {
    Count debit{}, credit{};
    bool prepare(Count source, Count destination, Count amount, bool consume=false) {
        if(source<0 || source>capacity || destination<0 || destination>capacity ||
           amount<1 || amount>source || (!consume && amount>capacity-destination)) return false;
        debit=source-amount;
        credit=consume?destination:destination+amount;
        return true;
    }
};
}
