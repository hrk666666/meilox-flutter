cmake_minimum_required(VERSION 3.22.1)
project(meilox_quickjs C)

# The Dart QuickJS binding uses the 64-bit JSValue struct ABI.
if(ANDROID_ABI STREQUAL "arm64-v8a" OR ANDROID_ABI STREQUAL "x86_64")
  set(QUICKJS_SOURCE "${CMAKE_CURRENT_SOURCE_DIR}/../../../../../third_party/quickjs")
  add_library(quickjs SHARED
    "${QUICKJS_SOURCE}/quickjs.c"
    "${QUICKJS_SOURCE}/libregexp.c"
    "${QUICKJS_SOURCE}/libunicode.c"
    "${QUICKJS_SOURCE}/cutils.c"
    "${QUICKJS_SOURCE}/libbf.c"
  )
  target_compile_definitions(quickjs PRIVATE _GNU_SOURCE CONFIG_VERSION="2024-01-13")
  target_link_libraries(quickjs PRIVATE m)
endif()
