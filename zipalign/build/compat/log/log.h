#pragma once
// Maps AOSP <log/log.h> onto a plain stderr logger.
// On a phone, __android_log_print output only reaches logcat, which a CLI user
// never sees, so warnings and errors go to stderr instead.
#include <android/log.h>
#include <cstdarg>
#include <cstdio>
#include <cstdlib>

static inline void android_shim_log(const char* level, const char* fmt, ...) {
    va_list ap;
    va_start(ap, fmt);
    std::fprintf(stderr, "%s: ", level);
    std::vfprintf(stderr, fmt, ap);
    va_end(ap);
    std::fputc('\n', stderr);
}

// Called by libziparchive on malformed archives; nothing to report.
static inline int android_errorWriteLog(int, const char*) { return 0; }

#define ALOGV(...) ((void)0)
#define LOG_FATAL(...)                                                       \
    do {                                                                     \
        std::fprintf(stderr, "fatal: ");                                     \
        std::fprintf(stderr, __VA_ARGS__);                                   \
        std::fputc('\n', stderr);                                            \
        std::abort();                                                        \
    } while (0)
#define LOG_ALWAYS_FATAL(...) LOG_FATAL(__VA_ARGS__)
#define ALOGD(...) ((void)0)
#define ALOGI(...) ((void)0)
#define ALOGW(...) android_shim_log("W", __VA_ARGS__)
#define ALOGE(...) android_shim_log("E", __VA_ARGS__)
#define ALOG_ASSERT(cond, ...) \
    do { if (!(cond)) android_shim_log("A", __VA_ARGS__); } while (0)
