#include "construction.hpp"
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/godot.hpp>
#include <godot_cpp/core/class_db.hpp>
using namespace godot;

class WorldLedger : public RefCounted {
    GDCLASS(WorldLedger, RefCounted)
    Dictionary flags;
protected:
    static void _bind_methods() {
        ClassDB::bind_method(D_METHOD("construction_plan","design"), &WorldLedger::construction_plan);
        ClassDB::bind_method(D_METHOD("resident","center","count"), &WorldLedger::resident);
        ClassDB::bind_method(D_METHOD("opened","id"), &WorldLedger::opened);
        ClassDB::bind_method(D_METHOD("toggle","id"), &WorldLedger::toggle);
        ClassDB::bind_method(D_METHOD("snapshot"), &WorldLedger::snapshot);
        ClassDB::bind_method(D_METHOD("restore","data"), &WorldLedger::restore);
    }
public:
    Array construction_plan(const PackedInt32Array &v) const {
        Array result;
        if(v.size()!=7) return result;
        const auto plan=construction::build({v[0],v[1],v[2],v[3],v[4],v[5],v[6]});
        if(plan.parts.empty()) return result;
        Array quantities;
        for(auto volume:plan.cubic_cm) quantities.push_back(volume);
        result.push_back(quantities);
        for(const auto &b:plan.parts)
            result.push_back(Array::make(b.id,b.x,b.z,b.width,b.depth,b.height,b.bottom,static_cast<int32_t>(b.finish)));
        return result;
    }
    PackedInt32Array resident(int center,int count) const {
        PackedInt32Array cells;
        if(center==-1) cells.push_back(-1);
        else for(int i=center-1;i<=center+1;++i)
            if(i>=0 && i<count) cells.push_back(i);
        return cells;
    }
    bool opened(String id) const { return flags.get(id,false); }
    bool toggle(String id) { bool next=!opened(id); flags[id]=next; return next; }
    Dictionary snapshot() const { return flags.duplicate(); }
    bool restore(Dictionary data) {
        Array keys=data.keys();
        for(int i=0;i<keys.size();++i)
            if(keys[i].get_type()!=Variant::STRING || String(keys[i]).is_empty() ||
               data[keys[i]].get_type()!=Variant::BOOL) return false;
        flags=data.duplicate();
        return true;
    }
};
#include <cmath>
#include "services.hpp"
#include "planner.hpp"
#include "journey.hpp"
#include "network_bridge.hpp"
#include "story_bridge.hpp"
#include "civic_bridge.hpp"
#include "growth_bridge.hpp"
#include "outfit_bridge.hpp"
#include "effects_bridge.hpp"
static void init(ModuleInitializationLevel level) {
    if(level==MODULE_INITIALIZATION_LEVEL_SCENE) {
        GDREGISTER_CLASS(JourneyWorld);
        GDREGISTER_CLASS(RoadNetwork);
        GDREGISTER_CLASS(StoryGraph);
        GDREGISTER_CLASS(CivicRules);
        GDREGISTER_CLASS(GrowthRules);
        GDREGISTER_CLASS(OutfitRules);
        GDREGISTER_CLASS(EffectRules);
        GDREGISTER_CLASS(WorldLedger);
        GDREGISTER_CLASS(WorldIndex);
        GDREGISTER_CLASS(LifePlanner);
        GDREGISTER_CLASS(SaveCommit);
    }
}
static void finish(ModuleInitializationLevel) {}
extern "C" GDExtensionBool GDE_EXPORT ludovarium_init(GDExtensionInterfaceGetProcAddress get,
        GDExtensionClassLibraryPtr library,GDExtensionInitialization *out) {
    GDExtensionBinding::InitObject obj(get,library,out);
    obj.register_initializer(init);
    obj.register_terminator(finish);
    obj.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);
    return obj.init();
}

