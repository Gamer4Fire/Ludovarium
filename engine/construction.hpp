#pragma once
#include <array>
#include <cstdint>
#include <vector>

namespace construction {
using I = std::int32_t;
enum Material : I { brick, mortar, wood, stone, slate, clay, count };
struct Assembly { Material primary, binder; I binder_percent; };
constexpr Assembly masonry{brick,mortar,20}, timber{wood,wood,0}, rubble{stone,mortar,10};
constexpr Assembly tile{clay,wood,20}, shingles{slate,wood,20};
struct Design {
    I width, depth, door, window, wall, roof, base;
};
struct Piece { I id, x, z, width, depth, height, bottom; Material finish; };
struct Plan {
    std::vector<Piece> parts;
    std::array<std::int64_t,count> cubic_cm{};
};
// Metres from NW. South entry, north window. Integer cm output.
// At most 18 boxes, each at most 1200 * 1200 * 300 cm.
inline Plan build(const Design& d) {
    if (d.width<5 || d.width>12 || d.depth<5 || d.depth>12 ||
        d.door<2 || d.door>d.width-2 ||
        (d.window!=0 && (d.window<2 || d.window>d.width-2)) ||
        d.wall<0 || d.wall>1 || d.roof<0 || d.roof>1 || d.base<0 || d.base>1) return {};
    Plan p;
    const I w=d.width*100, h=d.depth*100, door=d.door*100, win=d.window*100;
    const Assembly wall=d.wall ? timber : masonry;
    const Assembly base=d.base ? masonry : rubble;
    const auto box=[&](I id,I x,I z,I width,I depth,I height,I bottom,Assembly a) {
        p.parts.push_back({id,x,z,width,depth,height,bottom,a.primary});
        const std::int64_t v=std::int64_t{width}*depth*height;
        const auto binder=v*a.binder_percent/100;
        p.cubic_cm[a.primary]+=v-binder;
        p.cubic_cm[a.binder]+=binder;
    };
    // Flush boards use the existing ground support, no coincident collider.
    box(0,w/2,h/2,w-20,h-20,4,-4,timber);
    box(1,w/2,h/2,w+40,h+40,20,300,d.roof ? tile : shingles);
    const auto span=[&](I id,I x,I z,I width,I depth,I height) {
        box(id,x,z,width,depth,30,0,base);
        box(id+1,x,z,width,depth,height-30,30,wall);
    };
    span(2,0,h/2,20,h-20,300);
    span(4,w,h/2,20,h-20,300);
    span(6,(door-110)/2,h,door-90,20,300);
    span(8,(door+110+w)/2,h,w-door-90,20,300);
    box(10,door,h,200,20,60,240,wall);
    if (!win) span(11,w/2,0,w+20,20,300);
    else {
        span(13,(win-90)/2,0,win-70,20,300);
        span(15,(win+90+w)/2,0,w-win-70,20,300);
        span(17,win,0,160,20,100);
        box(19,win,0,160,20,80,220,wall);
    }
    return p;
}
}
