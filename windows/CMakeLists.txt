cmake_minimum_required(VERSION 3.14)
project(personal_finance_manager LANGUAGES CXX)

set(BINARY_NAME "personal_finance_manager")
set(APPLICATION_ID "com.example.personalFinanceManager")

cmake_policy(SET CMP0063 NEW)

set(CMAKE_INSTALL_PREFIX "${CMAKE_BINARY_DIR}/run" CACHE PATH "..." FORCE)

if(CMAKE_INSTALL_PREFIX_INITIALIZED_TO_DEFAULT)
  set(CMAKE_INSTALL_PREFIX "${CMAKE_BINARY_DIR}/run" CACHE PATH "..." FORCE)
endif()

set(BUILD_BUNDLE_DIR "${PROJECT_BINARY_DIR}/windows")
set(CMAKE_RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/intermediates_do_not_run")

# Flutter
include(flutter/generated_plugins.cmake)

set(FLUTTER_MANAGED_DIR "${CMAKE_CURRENT_SOURCE_DIR}/flutter")
add_subdirectory(${FLUTTER_MANAGED_DIR})

# Runner
add_subdirectory("runner")

# Standard settings
set_target_properties(${BINARY_NAME} PROPERTIES
  WIN32_EXECUTABLE TRUE
)

# Plugins
set(PLUGIN_BUNDLED_LIBRARIES
  "$<TARGET_FILE:flutter_wrapper_plugin>"
  "${FLUTTER_LIBRARY}"
)
