#pragma once
// Minimal stand-in for AOSP <android-base/file.h>: the two fd helpers
// libziparchive uses.
#include <fcntl.h>
#include <sys/stat.h>
#include <unistd.h>

#include <cstddef>
#include <cstdint>
#include <cstring>
#include <string>

namespace android {
namespace base {

inline bool WriteFully(int fd, const void* data, size_t byte_count) {
    const uint8_t* p = static_cast<const uint8_t*>(data);
    size_t remaining = byte_count;
    while (remaining > 0) {
        ssize_t n = write(fd, p, remaining);
        if (n <= 0) {
            if (n == -1 && errno == EINTR) continue;
            return false;
        }
        p += n;
        remaining -= static_cast<size_t>(n);
    }
    return true;
}

inline bool ReadFullyAtOffset(int fd, void* data, size_t byte_count, off64_t offset) {
    uint8_t* p = static_cast<uint8_t*>(data);
    size_t remaining = byte_count;
    while (remaining > 0) {
        ssize_t n = pread(fd, p, remaining, offset);
        if (n <= 0) {
            if (n == -1 && errno == EINTR) continue;
            return false;
        }
        p += n;
        remaining -= static_cast<size_t>(n);
        offset += n;
    }
    return true;
}

inline bool ReadFully(int fd, void* data, size_t byte_count) {
    return ReadFullyAtOffset(fd, data, byte_count, lseek(fd, 0, SEEK_CUR));
}

inline bool WriteStringToFd(const std::string& content, int fd) {
    return WriteFully(fd, content.data(), content.size());
}

}  // namespace base
}  // namespace android
