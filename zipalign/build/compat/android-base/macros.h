#pragma once
#include <errno.h>
#include <unistd.h>
#define DISALLOW_COPY_AND_ASSIGN(TypeName) \
    TypeName(const TypeName&) = delete;    \
    void operator=(const TypeName&) = delete
#define DISALLOW_COPY(TypeName) TypeName(const TypeName&) = delete
#define DISALLOW_ASSIGN(TypeName) void operator=(const TypeName&) = delete
#define DISALLOW_MOVE(TypeName) TypeName(TypeName&&) = delete
#define DISALLOW_MOVE_ASSIGN(TypeName) void operator=(TypeName&&) = delete
#define DISALLOW_IMPLICIT_CONSTRUCTORS(TypeName) \
    TypeName() = delete;                        \
    DISALLOW_COPY_AND_ASSIGN(TypeName)
#ifndef TEMP_FAILURE_RETRY
#define TEMP_FAILURE_RETRY(exp)            \
    ({                                     \
        decltype(exp) _rc;                 \
        do {                               \
            _rc = (exp);                   \
        } while (_rc == -1 && errno == EINTR); \
        _rc;                               \
    })
#endif
