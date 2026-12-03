#pragma once
// Minimal stand-in for AOSP <android-base/mapped_file.h>: read-only mmap of a
// region of a file. Only Create() is used by libziparchive.
#include <fcntl.h>
#include <sys/mman.h>
#include <unistd.h>

#include <cstddef>
#include <optional>

namespace android {
namespace base {

class MappedFile {
  public:
    MappedFile() = default;
    MappedFile(MappedFile&& other) noexcept { moveFrom(other); }
    MappedFile& operator=(MappedFile&& other) noexcept {
        if (this != &other) {
            unmap();
            moveFrom(other);
        }
        return *this;
    }
    MappedFile(const MappedFile&) = delete;
    MappedFile& operator=(const MappedFile&) = delete;
    ~MappedFile() { unmap(); }

    void* data() const { return data_; }
    size_t size() const { return size_; }

    static std::optional<MappedFile> Create(int fd, off64_t offset, size_t length, int prot) {
        if (fd < 0 || length == 0) return {};
        const long page_size = sysconf(_SC_PAGESIZE);
        if (page_size <= 0) return {};
        const off64_t page_offset = (offset / page_size) * page_size;
        const size_t delta = static_cast<size_t>(offset - page_offset);
        void* base = mmap(nullptr, length + delta, prot, MAP_PRIVATE, fd, page_offset);
        if (base == MAP_FAILED) return {};
        MappedFile file;
        file.base_ = base;
        file.base_size_ = length + delta;
        file.data_ = static_cast<char*>(base) + delta;
        file.size_ = length;
        return file;
    }

  private:
    void moveFrom(MappedFile& other) {
        base_ = other.base_;
        base_size_ = other.base_size_;
        data_ = other.data_;
        size_ = other.size_;
        other.base_ = nullptr;
        other.base_size_ = 0;
        other.data_ = nullptr;
        other.size_ = 0;
    }
    void unmap() {
        if (base_ != nullptr) munmap(base_, base_size_);
        base_ = nullptr;
        base_size_ = 0;
        data_ = nullptr;
        size_ = 0;
    }

    void* base_ = nullptr;
    size_t base_size_ = 0;
    void* data_ = nullptr;
    size_t size_ = 0;
};

}  // namespace base
}  // namespace android
