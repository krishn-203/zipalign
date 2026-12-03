#pragma once
// Minimal stand-in for AOSP <android-base/utf8.h>. On Android paths are always
// UTF-8, so the helpers are plain POSIX calls.
#include <fcntl.h>
#include <sys/stat.h>
#include <unistd.h>

#ifndef O_BINARY
#define O_BINARY 0
#endif

namespace android {
namespace base {
namespace utf8 {

inline int open(const char* path, int flags, int mode = 0) { return ::open(path, flags, mode); }

inline int stat(const char* path, struct stat* buf) { return ::stat(path, buf); }

}  // namespace utf8
}  // namespace base
}  // namespace android
