#pragma once
// Minimal stand-in for AOSP <android-base/logging.h>.
// Messages go to stderr, CHECK failures abort. Covers what libziparchive and
// zipalign actually use.
#include <cstdarg>
#include <cstdio>
#include <cstdlib>
#include <ostream>
#include <sstream>
#include <string>

namespace android {
namespace base {

enum LogSeverity { VERBOSE = 0, DEBUG, INFO, WARNING, ERROR, FATAL_WITHOUT_ABORT, FATAL };

class LogMessage {
  public:
    LogMessage(const char* file, unsigned int line, LogSeverity severity)
        : file_(file), line_(line), severity_(severity) {}
    LogMessage(const LogMessage&) = delete;
    LogMessage& operator=(const LogMessage&) = delete;
    ~LogMessage() {
        if (severity_ >= WARNING) {
            std::fprintf(stderr, "%s:%u: %s\n", file_, line_, ss_.str().c_str());
        }
        if (severity_ == FATAL) std::abort();
    }
    std::ostream& stream() { return ss_; }

  private:
    const char* file_;
    unsigned int line_;
    LogSeverity severity_;
    std::ostringstream ss_;
};

// Lets CHECK(...) be followed by << "reason" without evaluating the reason
// when the check passes.
class LogMessageVoidify {
  public:
    void operator&(std::ostream&) {}
};

[[noreturn]] inline void LogFatalFmt(const char* file, unsigned int line, const char* fmt, ...) {
    std::fprintf(stderr, "%s:%u: fatal: ", file, line);
    va_list ap;
    va_start(ap, fmt);
    std::vfprintf(stderr, fmt, ap);
    va_end(ap);
    std::fputc('\n', stderr);
    std::abort();
}

}  // namespace base
}  // namespace android

#define LOG(severity) android::base::LogMessage(__FILE__, __LINE__, android::base::severity).stream()
#define PLOG(severity) android::base::LogMessage(__FILE__, __LINE__, android::base::severity).stream()
#define VLOG(level) android::base::LogMessage(__FILE__, __LINE__, android::base::VERBOSE).stream()
#define LOG_FATAL(...) android::base::LogFatalFmt(__FILE__, __LINE__, __VA_ARGS__)
#define LOG_ALWAYS_FATAL(...) android::base::LogFatalFmt(__FILE__, __LINE__, __VA_ARGS__)

#define CHECK(condition)                                        \
    (condition) ? (void)0                                       \
                : android::base::LogMessageVoidify() &          \
                      android::base::LogMessage(__FILE__, __LINE__, android::base::FATAL).stream()
#define CHECK_EQ(a, b) CHECK((a) == (b))
#define CHECK_NE(a, b) CHECK((a) != (b))
#define CHECK_LT(a, b) CHECK((a) < (b))
#define CHECK_LE(a, b) CHECK((a) <= (b))
#define CHECK_GT(a, b) CHECK((a) > (b))
#define CHECK_GE(a, b) CHECK((a) >= (b))
#define CHECK_STREQ(a, b) CHECK(std::string(a) == std::string(b))
#define CHECK_STRNE(a, b) CHECK(std::string(a) != std::string(b))

#define DCHECK(condition) ((void)0)
#define DCHECK_EQ(a, b) ((void)0)
#define DCHECK_NE(a, b) ((void)0)
#define DCHECK_LT(a, b) ((void)0)
#define DCHECK_LE(a, b) ((void)0)
#define DCHECK_GT(a, b) ((void)0)
#define DCHECK_GE(a, b) ((void)0)
#define DCHECK_STREQ(a, b) ((void)0)
