# KHC AudioLink (King's House Church, 2026): add the "KHC secure" encryption code + libsodium to the AOO library.
# Included by the top-level CMakeLists.txt and server/CMakeLists.txt right after add_subdirectory(aoo).
# libsodium comes from CMAKE_PREFIX_PATH (macOS: khc/scripts/build-deps-macos.sh; Windows CI: official MSVC build).
find_path(SODIUM_INCLUDE_DIR sodium.h)
find_library(SODIUM_LIBRARY NAMES libsodium.a libsodium sodium)
if (NOT SODIUM_INCLUDE_DIR OR NOT SODIUM_LIBRARY)
    message(FATAL_ERROR "KHC AudioLink needs libsodium (set CMAKE_PREFIX_PATH to the folder that has include/sodium.h and lib/)")
endif()
message(STATUS "KHC secure: libsodium ${SODIUM_LIBRARY}")
target_sources(aoo PRIVATE "${CMAKE_CURRENT_LIST_DIR}/khc_secure.cpp")
target_include_directories(aoo PUBLIC "$<BUILD_INTERFACE:${CMAKE_CURRENT_LIST_DIR}>" "$<BUILD_INTERFACE:${SODIUM_INCLUDE_DIR}>")
target_link_libraries(aoo PUBLIC "$<BUILD_INTERFACE:${SODIUM_LIBRARY}>")
if (WIN32)
    target_compile_definitions(aoo PUBLIC SODIUM_STATIC)
endif()
