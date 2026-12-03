#pragma once
// Minimal stand-in for AOSP <android-base/memory.h>: unaligned loads.
#include <cstring>
#include <type_traits>

namespace android {
namespace base {

template <typename T>
inline T get_unaligned(const void* ptr) {
    T result;
    std::memcpy(&result, ptr, sizeof(T));
    return result;
}

template <typename T>
inline void put_unaligned(T value, void* ptr) {
    std::memcpy(ptr, &value, sizeof(T));
}

}  // namespace base
}  // namespace android
