#include "moonbit.h"
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <stdlib.h>

#ifdef _WIN32
#include <process.h>
#else
#include <spawn.h>
#include <sys/wait.h>
#include <unistd.h>
extern char **environ;
#endif

#define MOSPACE_MAX_PATH 2048

static void mospace_make_at_arg(char *out, size_t cap, const char *path) {
  snprintf(out, cap, "@%s", path);
}

MOONBIT_FFI_EXPORT int32_t
mospace_curl_post(moonbit_bytes_t url, moonbit_bytes_t headers_path,
                  moonbit_bytes_t body_path, moonbit_bytes_t out_path,
                  int32_t timeout_seconds) {
  const char *curl_url = (const char *)url;
  const char *headers = (const char *)headers_path;
  const char *body = (const char *)body_path;
  const char *out = (const char *)out_path;
  char timeout_arg[32];
  char headers_arg[MOSPACE_MAX_PATH];
  char body_arg[MOSPACE_MAX_PATH];
  snprintf(timeout_arg, sizeof(timeout_arg), "%d", (int)timeout_seconds);
  mospace_make_at_arg(headers_arg, sizeof(headers_arg), headers);
  mospace_make_at_arg(body_arg, sizeof(body_arg), body);
#ifdef _WIN32
  intptr_t status = _spawnlp(
      _P_WAIT, "curl.exe", "curl", "-sS", "--max-time", timeout_arg, "-X",
      "POST", curl_url, "-H", headers_arg, "--data-binary", body_arg, "-o",
      out, (char *)NULL);
  return status == 0 ? 0 : 1;
#else
  pid_t pid = 0;
  char *argv[] = {
      "curl",       "-sS",         "--max-time", timeout_arg,
      "-X",         "POST",        (char *)curl_url,
      "-H",         headers_arg,   "--data-binary",
      body_arg,     "-o",          (char *)out,
      (char *)NULL,
  };
  int spawn_status = posix_spawnp(&pid, "curl", NULL, NULL, argv, environ);
  if (spawn_status != 0) {
    return 2;
  }
  int status = 0;
  if (waitpid(pid, &status, 0) < 0) {
    return 3;
  }
  if (!WIFEXITED(status)) {
    return 4;
  }
  return WEXITSTATUS(status) == 0 ? 0 : 1;
#endif
}
