#pragma once
// Minimal stand-in for AOSP <android-base/strings.h>.
#include <string>
#include <string_view>

namespace android {
namespace base {

inline bool StartsWith(std::string_view s, std::string_view prefix) {
    return s.substr(0, prefix.size()) == prefix;
}

inline bool EndsWith(std::string_view s, std::string_view suffix) {
    return s.size() >= suffix.size() && s.substr(s.size() - suffix.size()) == suffix;
}

}  // namespace base
}  // namespace android
