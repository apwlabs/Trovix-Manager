#include <atomic>
#include <cerrno>
#include <cstdint>
#include <fcntl.h>
#include <filesystem>
#include <sys/stat.h>
#include <thread>
#include <unistd.h>
#include <vector>

namespace file_system = std::filesystem;

struct Job {
  std::atomic<uint64_t> done{0}, total{0};
  std::atomic<int> state{0}, error{0};
  std::atomic<bool> cancel{false};
  std::vector<file_system::path> copied;
  std::thread worker;
};

namespace {
struct Fd {
  int fd;

  ~Fd() {
    if (fd >= 0) {
      close(fd);
    }
  }
};

void check(bool ok) {
  if (!ok) {
    throw int(errno);
  }
}

void stop_if_cancelled(Job &j) {
  if (j.cancel) {
    throw int(ECANCELED);
  }
}

void copy_file(Job &j, const file_system::path &from,
               const file_system::path &to, bool move) {
  Fd in{open(from.c_str(), O_RDONLY | O_CLOEXEC | O_NOFOLLOW)};
  check(in.fd >= 0);
  struct stat st;
  check(fstat(in.fd, &st) == 0);
  Fd out{open(to.c_str(), O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC, 0600)};
  check(out.fd >= 0);
  try {
    ssize_t n;
    while ((n = copy_file_range(in.fd, nullptr, out.fd, nullptr, 8 << 20, 0)) >
           0) {
      j.done += n;
      stop_if_cancelled(j);
    }

    std::vector<char> buf(1 << 20);
    while ((n = read(in.fd, buf.data(), buf.size())) != 0) {
      stop_if_cancelled(j);
      if (n < 0) {
        check(errno == EINTR);
        continue;
      }
      for (ssize_t off = 0, w; off < n; off += w) {
        w = write(out.fd, buf.data() + off, n - off);
        if (w < 0) {
          check(errno == EINTR);
          w = 0;
        }
      }
      j.done += n;
    }
    fchmod(out.fd, st.st_mode & 0777);
    const timespec times[2] = {st.st_atim, st.st_mtim};
    futimens(out.fd, times);
    if (move)
      check(fsync(out.fd) == 0);
    const int fd = out.fd;
    out.fd = -1;
    check(close(fd) == 0);
  } catch (...) {
    unlink(to.c_str());
    throw;
  }
}
} // namespace