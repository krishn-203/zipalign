#pragma once
// Minimal stand-in for AOSP <utils/Vector.h> (libutils).
// zipalign only uses add/size/clear/removeAt/operator[] on Vector<ZipEntry*>.
#include <cstddef>
#include <vector>

namespace android {

template <typename T>
class Vector {
  public:
    using iterator = typename std::vector<T>::iterator;
    using const_iterator = typename std::vector<T>::const_iterator;

    Vector() = default;
    explicit Vector(size_t n) : v_(n) {}

    size_t size() const { return v_.size(); }
    bool isEmpty() const { return v_.empty(); }

    T& operator[](size_t i) { return v_[i]; }
    const T& operator[](size_t i) const { return v_[i]; }
    T& itemAt(size_t i) { return v_[i]; }
    const T& itemAt(size_t i) const { return v_[i]; }
    T& editItemAt(size_t i) { return v_[i]; }
    const T& top() const { return v_.back(); }

    void add(const T& x) { v_.push_back(x); }
    void push_back(const T& x) { v_.push_back(x); }
    void insertAt(const T& x, size_t i) { v_.insert(v_.begin() + i, x); }
    void removeAt(size_t i) { v_.erase(v_.begin() + i); }
    void removeItemsAt(size_t i, size_t n = 1) { v_.erase(v_.begin() + i, v_.begin() + i + n); }
    void clear() { v_.clear(); }
    void setCapacity(size_t n) { v_.reserve(n); }

    iterator begin() { return v_.begin(); }
    iterator end() { return v_.end(); }
    const_iterator begin() const { return v_.begin(); }
    const_iterator end() const { return v_.end(); }

  private:
    std::vector<T> v_;
};

}  // namespace android
