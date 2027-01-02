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

void copy_tree(Job &j, const file_system::path &from,
               const file_system::path &to, bool move) {
  stop_if_cancelled(j);
  struct stat st;
  check(lstat(from.c_str(), &st) == 0);
  if (S_ISLNK(st.st_mode)) {
    file_system::copy_symlink(from, to);
  } else if (S_ISDIR(st.st_mode)) {
    check(mkdir(to.c_str(), 0700) == 0);
    for (const auto &e : file_system::directory_iterator(from))
      copy_tree(j, e.path(), to / e.path().filename(), move);
    chmod(to.c_str(), st.st_mode & 0777);
  } else if (S_ISREG(st.st_mode)) {
    copy_file(j, from, to, move);
  } else {
    throw int(ENOTSUP);
  }
  if (move)
    j.copied.push_back(from);
}

uint64_t size_of(Job &j, const file_system::path &p) {
  stop_if_cancelled(j);
  const auto s = file_system::symlink_status(p);
  if (file_system::is_regular_file(s))
    return file_system::file_size(p);
  uint64_t sum = 0;
  if (file_system::is_directory(s))
    for (const auto &e : file_system::directory_iterator(p))
      sum += size_of(j, e.path());
  return sum;
}

void run(Job &j, const file_system::path &from, const file_system::path &to,
         bool move) {
  try {
    const auto real =
        file_system::canonical(from.parent_path()) / from.filename();
    const auto rel = file_system::weakly_canonical(to).lexically_relative(real);
    if (!rel.empty() && *rel.begin() != "..")
      throw int(EINVAL);
    if (move) {
      if (renameat2(AT_FDCWD, from.c_str(), AT_FDCWD, to.c_str(),
                    RENAME_NOREPLACE) == 0) {
        j.state = 1;
        return;
      }
      check(errno == EXDEV || errno == EINVAL || errno == ENOSYS);
    }
    j.total = size_of(j, from);
    copy_tree(j, from, to, move);
    // remove() refuses non-empty folders, so files added meanwhile survive.
    for (const auto &p : j.copied)
      check(::remove(p.c_str()) == 0);
    j.state = 1;
  } catch (int e) {
    j.error = e;
    j.state = e == ECANCELED ? 3 : 2;
  } catch (const file_system::filesystem_error &e) {
    j.error = e.code().value();
    j.state = 2;
  } catch (...) {
    j.error = ENOMEM;
    j.state = 2;
  }
}
} // namespace

#define API extern "C" __attribute__((visibility("default")))
API Job *fm_start(const char *from, const char *to, int move) {
  auto *j = new Job;
  j->worker =
      std::thread([j, a = file_system::path(from), b = file_system::path(to),
                   move] { run(*j, a, b, move); });
  return j;
}
API int fm_state(Job *j) { return j->state; }
API int fm_error(Job *j) { return j->error; }
API uint64_t fm_done(Job *j) { return j->done; }
API uint64_t fm_total(Job *j) { return j->total; }
API void fm_cancel(Job *j) { j->cancel = true; }
API void fm_free(Job *j) {
  j->worker.join();
  delete j;
}