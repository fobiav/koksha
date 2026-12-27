# Only `../onnxruntime.cmake`, without the app: the check of the voice processing takes the library
# the way the build does.
cmake_minimum_required(VERSION 3.18)
project(onnxruntime_check NONE)
set(INSTALL_BUNDLE_LIB_DIR "${CMAKE_INSTALL_PREFIX}")
include(../onnxruntime.cmake)
