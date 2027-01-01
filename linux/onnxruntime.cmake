# ONNX Runtime: runs the network that removes noise (`rust/voice`). Comes from the release of its
# authors and lies with the other libraries of the program. Only the computers the app is released
# for have it: on others the voice goes without the network, and the settings say so.
if(NOT CMAKE_SYSTEM_PROCESSOR STREQUAL "x86_64")
  return()
endif()
set(ONNXRUNTIME_VERSION "1.29.1")
set(ONNXRUNTIME_NAME "onnxruntime-linux-x64-${ONNXRUNTIME_VERSION}")
set(ONNXRUNTIME_DIR "${CMAKE_BINARY_DIR}/${ONNXRUNTIME_NAME}")
set(ONNXRUNTIME_ARCHIVE "${CMAKE_BINARY_DIR}/${ONNXRUNTIME_NAME}.tgz")
set(ONNXRUNTIME_LIBRARY "${ONNXRUNTIME_DIR}/lib/libonnxruntime.so.${ONNXRUNTIME_VERSION}")

if(NOT EXISTS "${ONNXRUNTIME_LIBRARY}")
  # With a wrong sum the build stops here.
  file(DOWNLOAD
    "https://github.com/microsoft/onnxruntime/releases/download/v${ONNXRUNTIME_VERSION}/${ONNXRUNTIME_NAME}.tgz"
    "${ONNXRUNTIME_ARCHIVE}"
    EXPECTED_HASH SHA256=a28d7d65acafc06fb0f416cb409998773f5314c7eebf77caf907812831cdfc67
    TLS_VERIFY ON)
  execute_process(COMMAND "${CMAKE_COMMAND}" -E tar xzf "${ONNXRUNTIME_ARCHIVE}"
    WORKING_DIRECTORY "${CMAKE_BINARY_DIR}" COMMAND_ERROR_IS_FATAL ANY)
  file(REMOVE "${ONNXRUNTIME_ARCHIVE}")
endif()

install(FILES "${ONNXRUNTIME_LIBRARY}" DESTINATION "${INSTALL_BUNDLE_LIB_DIR}"
  RENAME "libonnxruntime.so.1" COMPONENT Runtime)

# The licences of what processes the voice ask to be given together with it.
set(LICENSES_DIR "${CMAKE_INSTALL_PREFIX}/licenses")
set(VOICE_DIR "${CMAKE_CURRENT_LIST_DIR}/../rust/voice")
install(FILES "${ONNXRUNTIME_DIR}/LICENSE" "${ONNXRUNTIME_DIR}/ThirdPartyNotices.txt"
  DESTINATION "${LICENSES_DIR}/onnxruntime" COMPONENT Runtime)
install(FILES "${VOICE_DIR}/models/LICENSE-DPDFNET" "${VOICE_DIR}/bbwenet/LICENSE-OPUS" "${VOICE_DIR}/../tinyasr/LICENSE-TINYASR"
  DESTINATION "${LICENSES_DIR}" COMPONENT Runtime)
