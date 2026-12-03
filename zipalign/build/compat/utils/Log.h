#pragma once
// Minimal stand-in for AOSP <utils/Log.h>: only the ALOG* macros are used.
#include <cstdarg>
#include <cstdio>

static inline void zipalign_shim_log(const char* level, const char* fmt, ...) {
    va_list ap;
    va_start(ap, fmt);
    std::fprintf(stderr, "%s: ", level);
    std::vfprintf(stderr, fmt, ap);
    va_end(ap);
    std::fputc('\n', stderr);
}

#define ALOGV(...) ((void)0)
#define ALOGD(...) ((void)0)
#define ALOGI(...) ((void)0)
#define ALOGW(...) zipalign_shim_log("W", __VA_ARGS__)
#define ALOGE(...) zipalign_shim_log("E", __VA_ARGS__)
