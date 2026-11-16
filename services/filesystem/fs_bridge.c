#include "moonbit.h"
#include <stdint.h>

#ifdef _WIN32
#include <windows.h>
#else
#include <stdio.h>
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
