add_library(fm_native SHARED native/transfer.cpp)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)
target_compile_features(fm_native PRIVATE cxx_std_17)
find_package(Threads REQUIRED)
target_link_libraries(fm_native PRIVATE Threads::Threads)
add_dependencies(${BINARY_NAME} fm_native)
install(TARGETS fm_native LIBRARY DESTINATION "${INSTALL_BUNDLE_LIB_DIR}"
  COMPONENT Runtime)