#pragma once
#include <algorithm>
#include <cstdint>
namespace modifiers {
// Whole stat points, additive within each source, saturated at the authored cap.
using I=std::int32_t;
using Total=std::int64_t;
inline I apply(I base,Total points,I cap){
    return static_cast<I>(std::clamp<Total>(Total(base)+std::clamp<Total>(points,-1000000,1000000),0,cap));
}
}
