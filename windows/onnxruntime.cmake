# ONNX Runtime: runs the network that removes noise (`rust/voice`). Comes from the release of its
# authors and lies next to the program.
set(ONNXRUNTIME_VERSION "1.29.1")
set(ONNXRUNTIME_NAME "onnxruntime-win-x64-${ONNXRUNTIME_VERSION}")
set(ONNXRUNTIME_DIR "${CMAKE_BINARY_DIR}/${ONNXRUNTIME_NAME}")
set(ONNXRUNTIME_ZIP "${CMAKE_BINARY_DIR}/${ONNXRUNTIME_NAME}.zip")

if(NOT EXISTS "${ONNXRUNTIME_DIR}/lib/onnxruntime.dll")
  # With a wrong sum the build stops here.
  file(DOWNLOAD
    "https://github.com/microsoft/onnxruntime/releases/download/v${ONNXRUNTIME_VERSION}/${ONNXRUNTIME_NAME}.zip"
    "${ONNXRUNTIME_ZIP}"
    EXPECTED_HASH SHA256=999a6ae6f70cd773b62a407d9a16f41bc2090bfda84f5fcee3a9268938b52a7a
    TLS_VERIFY ON)
  file(ARCHIVE_EXTRACT INPUT "${ONNXRUNTIME_ZIP}" DESTINATION "${CMAKE_BINARY_DIR}"
    PATTERNS "*/LICENSE" "*/ThirdPartyNotices.txt" "*/lib/onnxruntime.dll")
  file(REMOVE "${ONNXRUNTIME_ZIP}")
endif()

install(FILES "${ONNXRUNTIME_DIR}/lib/onnxruntime.dll" DESTINATION "${INSTALL_BUNDLE_LIB_DIR}"
  COMPONENT Runtime)

# The licences of what processes the voice ask to be given together with it.
set(LICENSES_DIR "${CMAKE_INSTALL_PREFIX}/licenses")
set(VOICE_DIR "${CMAKE_CURRENT_LIST_DIR}/../rust/voice")
install(FILES "${ONNXRUNTIME_DIR}/LICENSE" "${ONNXRUNTIME_DIR}/ThirdPartyNotices.txt"
  DESTINATION "${LICENSES_DIR}/onnxruntime" COMPONENT Runtime)
install(FILES "${VOICE_DIR}/models/LICENSE-DPDFNET" "${VOICE_DIR}/bbwenet/LICENSE-OPUS" "${VOICE_DIR}/../tinyasr/LICENSE-TINYASR"
  DESTINATION "${LICENSES_DIR}" COMPONENT Runtime)
