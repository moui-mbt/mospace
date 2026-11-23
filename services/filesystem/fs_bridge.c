#include "moonbit.h"
#include <stdint.h>
#include <stdio.h>

#ifdef _WIN32
#include <windows.h>
#else
#include <sys/stat.h>
#endif

MOONBIT_FFI_EXPORT int32_t
mospace_rename(moonbit_bytes_t from, moonbit_bytes_t to) {
#ifdef _WIN32
  return MoveFileExA((const char *)from, (const char *)to,
                     MOVEFILE_REPLACE_EXISTING | MOVEFILE_WRITE_THROUGH)
             ? 0
             : 1;
#else
  return rename((const char *)from, (const char *)to) == 0 ? 0 : 1;
#endif
}

// File size and bounded chunk reads back the large-file guard. The UI stats a
// file before opening it and reads only a small preview when it exceeds the
// workspace text ceiling, so a huge note can never be pulled into memory whole.
MOONBIT_FFI_EXPORT int64_t
mospace_file_size(moonbit_bytes_t path) {
#ifdef _WIN32
  WIN32_FILE_ATTRIBUTE_DATA info;
  if (!GetFileAttributesExA((const char *)path, GetFileExInfoStandard, &info)) {
    return -1;
  }
  return ((int64_t)info.nFileSizeHigh << 32) | (int64_t)info.nFileSizeLow;
#else
  struct stat st;
  if (stat((const char *)path, &st) != 0) {
    return -1;
  }
  return (int64_t)st.st_size;
#endif
}

// Return at most `length` bytes starting at `offset`. A null-length result
// means EOF (or an open/seek failure; the caller treats a short read before
// the expected total as an error). The bytes object is allocated by the
// MoonBit runtime so the GC owns it.
MOONBIT_FFI_EXPORT moonbit_bytes_t
mospace_read_chunk(moonbit_bytes_t path, int64_t offset, int32_t length) {
  if (length <= 0) {
    return moonbit_make_bytes(0, 0);
  }
#ifdef _WIN32
  FILE *file = fopen((const char *)path, "rb");
  if (file == NULL) {
    return moonbit_make_bytes(0, 0);
  }
  if (_fseeki64(file, offset, SEEK_SET) != 0) {
    fclose(file);
    return moonbit_make_bytes(0, 0);
  }
#else
  FILE *file = fopen((const char *)path, "rb");
  if (file == NULL) {
    return moonbit_make_bytes(0, 0);
  }
  if (fseeko(file, (off_t)offset, SEEK_SET) != 0) {
    fclose(file);
    return moonbit_make_bytes(0, 0);
  }
#endif
  moonbit_bytes_t buffer = moonbit_make_bytes_raw(length);
  size_t got = fread(buffer, 1, (size_t)length, file);
  fclose(file);
  if (got == (size_t)length) {
    return buffer;
  }
  // A short read needs an object whose MoonBit length matches the payload.
  moonbit_bytes_t trimmed = moonbit_make_bytes((int32_t)got, 0);
  for (size_t i = 0; i < got; i++) {
    trimmed[i] = buffer[i];
  }
  return trimmed;
}
