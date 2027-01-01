#pragma once
#include "melee.hpp"
namespace melee {
enum class Stance:I { neutral, enemy, ally };
struct Candidate {
    bool available,visible,provoked;
    Stance stance;
    I centimetres;
};
// Slot 0 is explicitly controlled. An existing wind-up cannot change victims.
inline I select_target(const std::vector<Candidate>& rows,I actor,I locked,I requested) {
    if(rows.empty()||rows.size()>9)return -2;
    const auto count=static_cast<I>(rows.size());
    if(actor<0||actor>=count||locked< -1||locked>=count||requested< -1||requested>=count||
       locked==actor||requested==actor||(actor!=0&&requested!=-1))return -2;
    I chosen=-1;
    for(I i=0;i<count;++i){
        const auto& r=rows[static_cast<size_t>(i)];
        if(r.centimetres<0||r.centimetres>1000000||r.stance<Stance::neutral||r.stance>Stance::ally)return -2;
        if(i==actor||!r.available)continue;
        if(locked>=0){if(i==locked)chosen=i;continue;}
        if(actor==0){if(i==requested)chosen=i;continue;}
        if(!r.visible||(!r.provoked&&r.stance!=Stance::enemy))continue;
        if(chosen<0){chosen=i;continue;}
        const auto& prev=rows[static_cast<size_t>(chosen)];
        if(r.provoked!=prev.provoked?r.provoked:r.centimetres<prev.centimetres)chosen=i;
    }
    return chosen;
}
inline bool response(bool victim,bool ally,bool saw_source,bool saw_target,bool defend,bool aid){
    return saw_source && (victim?defend:(ally&&saw_target&&aid));
}
inline Stance disposition(I personal,bool together,I strongest,I weakest){
    if(personal)return static_cast<Stance>(personal);
    if(together||strongest>0)return Stance::ally;
    return weakest<0?Stance::enemy:Stance::neutral;
}
}
