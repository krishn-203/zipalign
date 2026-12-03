#pragma once
// Stub for bionic's <android/fdsan.h> when building for API levels without it.
// File descriptor ownership tagging is a debugging aid; no-ops here.
#include <unistd.h>

#define ANDROID_FDSAN_OWNER_TYPE_ZIPARCHIVE 13

static inline uint64_t android_fdsan_create_owner_tag(int, uint64_t tag) { return tag; }
static inline void android_fdsan_exchange_owner_tag(int, uint64_t, uint64_t) {}
static inline int android_fdsan_close_with_tag(int fd, uint64_t) { return close(fd); }
