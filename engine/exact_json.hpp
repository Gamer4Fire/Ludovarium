#pragma once
#include <cstdint>
#include <set>
#include <string>
#include <string_view>

// Validate the source spelling before Godot parses values as doubles.
// Paths are schema paths, never constructed by unescaping a JSON pointer.
namespace interchange {
class Scanner {
    using View=std::u32string_view;
    using Text=std::u32string;
    View text;
    std::size_t pos{};
    bool content{};
    char32_t peek() const { return pos<text.size()?text[pos]:U'\0'; }
    bool take(char32_t c) { if(peek()!=c) return false; ++pos; return true; }
    void space() { while(take(U' ') || take(U'\t') || take(U'\n') || take(U'\r')) {} }
    static bool digit(char32_t c){ return c>=U'0' && c<=U'9'; }
    bool hex(char32_t& value){
        value=0;
        for(std::int32_t i=0;i<4;++i){
            const auto c=peek();
            value*=16;
            if(digit(c)) value+=c-U'0';
            else if(c>=U'a' && c<=U'f') value+=c-U'a'+10;
            else if(c>=U'A' && c<=U'F') value+=c-U'A'+10;
            else return false;
            ++pos;
        }
        return true;
    }
    bool string(Text* result){
        if(!take(U'"')) return false;
        while(!take(U'"')){
            char32_t c=peek();
            if(c<32) return false;
            ++pos;
            if(c==U'\\'){
                c=peek();
                if(!c) return false;
                ++pos;
                if(c==U'u'){
                    if(!hex(c) || !c) return false;
                    if(c>=0xd800 && c<=0xdbff){
                        char32_t low{};
                        if(!take(U'\\') || !take(U'u') || !hex(low) || low<0xdc00 || low>0xdfff) return false;
                        c=0x10000+(c-0xd800)*1024+(low-0xdc00);
                    } else if(c>=0xdc00 && c<=0xdfff) return false;
                } else {
                    constexpr View escapes=U"\"\\/bfnrt";
                    const auto index=escapes.find(c);
                    if(index==View::npos) return false;
                    c=U"\"\\/\b\f\n\r\t"[index];
                }
            }
            if(result){
                if(result->size()>=256) return false;
                result->push_back(c);
            }
        }
        return true;
    }
    bool real(View path) const {
        if(!content) return path==U".position[]";
        if(path.substr(0,6)==U".world") path.remove_prefix(6);
        else if(path.substr(0,5)==U".pack") path.remove_prefix(5);
        return path==U".spawn[]" || path==U".player.height" || path==U".player.radius" ||
            path==U".player.speed" || path==U".player.run_speed" || path==U".player.sensitivity" ||
            path==U".definitions[].size[]" || path==U".definitions[].schedule[].x" || path==U".instances[].x" || path==U".instances[].z" ||
            path==U".instances[].yaw" || path==U".rules.navigation.geometry[][]" ||
            path==U".rules.navigation.paint[][]";
    }
    bool number(View path){
        take(U'-');
        if(!digit(peek())) return false;
        Text digits;
        if(take(U'0')) digits=U"0";
        else while(digit(peek()) && digits.size()<128) digits+=text[pos++];
        std::int32_t scale=0;
        if(take(U'.')){
            if(!digit(peek())) return false;
            while(digit(peek()) && digits.size()<128){ digits+=text[pos++]; --scale; }
        }
        if(take(U'e') || take(U'E')){
            const bool negative=take(U'-');
            if(!negative) take(U'+');
            if(!digit(peek())) return false;
            std::int32_t exponent=0;
            while(digit(peek())){
                if(exponent>100) return false;
                exponent=10*exponent+static_cast<std::int32_t>(text[pos++]-U'0');
            }
            if(exponent>308) return false;
            scale+=negative?-exponent:exponent;
        }
        const auto first=digits.find_first_not_of(U'0');
        if(first==Text::npos) return true;
        digits.erase(0,first);
        while(digits.back()==U'0'){ digits.pop_back(); ++scale; }
        const auto width=static_cast<std::int32_t>(digits.size())+scale;
        if(real(path)){
            if(content) return width<=308 && width>=-306;
            return width<7 || (width==7 && digits==U"1");
        }
        if(scale<0 || width>16) return false;
        digits.append(static_cast<std::size_t>(scale),U'0');
        return width<16 || digits<=U"9007199254740991";
    }
    bool value(const Text& path,std::int32_t depth){
        if(depth>48) return false;
        space();
        if(peek()==U'"') return string(nullptr);
        if(take(U'{')){
            space();
            if(take(U'}')) return true;
            std::set<Text> keys;
            do {
                space();
                Text key;
                if(!string(&key) || !keys.insert(key).second) return false;
                space();
                if(key.find_first_of(U".[]")!=Text::npos) key=U"*";
                if(!take(U':') || !value(path+U"."+key,depth+1)) return false;
                space();
            } while(take(U','));
            return take(U'}');
        }
        if(take(U'[')){
            space();
            if(take(U']')) return true;
            const auto child=path+U"[]";
            do {
                if(!value(child,depth+1)) return false;
                space();
            } while(take(U','));
            return take(U']');
        }
        for(View literal:{U"true",U"false",U"null"}){
            if(text.substr(pos,literal.size())==literal){ pos+=literal.size(); return true; }
        }
        return number(path);
    }
public:
    Scanner(View source,bool pack):text(source),content(pack){}
    bool check(View prefix={}){
        if(text.size()>8388608 || !value(Text(prefix),0)) return false;
        space();
        return pos==text.size();
    }
};
}
