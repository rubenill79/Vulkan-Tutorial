cmake_minimum_required (VERSION 3.29)

set (TEMPLATE_NAME "VulkanTutorial")

project (${TEMPLATE_NAME})

# Add option to enable/disable C++ 20 module
option(ENABLE_CPP20_MODULE "Enable C++ 20 module support for Vulkan" OFF)

# Enable C++ module dependency scanning only if C++ 20 module is enabled
if(ENABLE_CPP20_MODULE)
  set(CMAKE_CXX_SCAN_FOR_MODULES ON)
endif()

list(APPEND CMAKE_MODULE_PATH "${CMAKE_CURRENT_SOURCE_DIR}/../CMake")

find_package(Vulkan 1.4.335 REQUIRED)

# GLFW, GLM, tinyobjloader, tinygltf and KTX are vendored as git submodules
# under ../external/ (see .gitmodules) and built from source instead of being
# found on the system. Run `git submodule update --init --recursive` before
# configuring if attachments/external/* is empty.
set (EXTERNAL_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../external")

# --- KTX ---
set (KTX_FEATURE_TESTS OFF CACHE BOOL "" FORCE)
set (KTX_FEATURE_TOOLS OFF CACHE BOOL "" FORCE)
set (KTX_FEATURE_TOOLS_CTS OFF CACHE BOOL "" FORCE)
set (KTX_FEATURE_DOC OFF CACHE BOOL "" FORCE)
set (KTX_FEATURE_JNI OFF CACHE BOOL "" FORCE)
set (KTX_FEATURE_PY OFF CACHE BOOL "" FORCE)
set (KTX_FEATURE_LOADTEST_APPS OFF CACHE STRING "" FORCE)
set (BUILD_SHARED_LIBS OFF CACHE BOOL "" FORCE)
add_subdirectory ("${EXTERNAL_DIR}/ktx" "${CMAKE_CURRENT_BINARY_DIR}/external/ktx" EXCLUDE_FROM_ALL)
if (NOT TARGET KTX::ktx)
  add_library (KTX::ktx ALIAS ktx)
endif ()

# --- GLFW ---
set (GLFW_BUILD_EXAMPLES OFF CACHE BOOL "" FORCE)
set (GLFW_BUILD_TESTS OFF CACHE BOOL "" FORCE)
set (GLFW_BUILD_DOCS OFF CACHE BOOL "" FORCE)
set (GLFW_INSTALL OFF CACHE BOOL "" FORCE)
add_subdirectory ("${EXTERNAL_DIR}/glfw" "${CMAKE_CURRENT_BINARY_DIR}/external/glfw" EXCLUDE_FROM_ALL)

# GLM 0.9.9.8 and tinyobjloader v2.0.0rc10 both declare
# cmake_minimum_required(VERSION 3.2), below the floor modern CMake still
# supports; raise the policy version just for processing them instead of
# patching the vendored files.
set (CMAKE_POLICY_VERSION_MINIMUM 3.5)

# --- GLM (its own CMakeLists.txt defines the glm::glm target/alias) ---
add_subdirectory ("${EXTERNAL_DIR}/glm" "${CMAKE_CURRENT_BINARY_DIR}/external/glm" EXCLUDE_FROM_ALL)

# --- tinyobjloader ---
set (TINYOBJLOADER_BUILD_TEST_LOADER OFF CACHE BOOL "" FORCE)
set (TINYOBJLOADER_BUILD_OBJ_STICHER OFF CACHE BOOL "" FORCE)
set (TINYOBJLOADER_INSTALL OFF CACHE BOOL "" FORCE)
add_subdirectory ("${EXTERNAL_DIR}/tinyobjloader" "${CMAKE_CURRENT_BINARY_DIR}/external/tinyobjloader" EXCLUDE_FROM_ALL)
if (NOT TARGET tinyobjloader::tinyobjloader)
  add_library (tinyobjloader::tinyobjloader ALIAS tinyobjloader)
endif ()

unset (CMAKE_POLICY_VERSION_MINIMUM)

# --- tinygltf (header-only; ships its own bundled json.hpp/stb_image.h) ---
set (TINYGLTF_HEADER_ONLY ON CACHE BOOL "" FORCE)
set (TINYGLTF_INSTALL OFF CACHE BOOL "" FORCE)
set (TINYGLTF_BUILD_LOADER_EXAMPLE OFF CACHE BOOL "" FORCE)
add_subdirectory ("${EXTERNAL_DIR}/tinygltf" "${CMAKE_CURRENT_BINARY_DIR}/external/tinygltf" EXCLUDE_FROM_ALL)
target_compile_definitions (tinygltf INTERFACE
  TINYGLTF_IMPLEMENTATION
  TINYGLTF_NO_EXTERNAL_IMAGE
  TINYGLTF_NO_STB_IMAGE
  TINYGLTF_NO_STB_IMAGE_WRITE
)
if (NOT TARGET tinygltf::tinygltf)
  add_library (tinygltf::tinygltf ALIAS tinygltf)
endif ()

# Set up Vulkan C++ module only if enabled
if(ENABLE_CPP20_MODULE)
  add_library(VulkanCppModule)
  add_library(Vulkan::cppm ALIAS VulkanCppModule)

  target_compile_definitions(VulkanCppModule PUBLIC VULKAN_HPP_DISPATCH_LOADER_DYNAMIC=1 VULKAN_HPP_NO_STRUCT_CONSTRUCTORS=1)
  target_include_directories(VulkanCppModule PUBLIC "${Vulkan_INCLUDE_DIR}")
  target_link_libraries(VulkanCppModule PUBLIC Vulkan::Vulkan)

  set_target_properties(VulkanCppModule PROPERTIES CXX_STANDARD 20)

  # Add MSVC-specific compiler options for proper C++ module support
  if(MSVC)
    target_compile_options(VulkanCppModule PRIVATE
      /std:c++latest      # Use latest C++ standard for better module support
      /permissive-        # Standards conformance mode
      /Zc:__cplusplus     # Enable correct __cplusplus macro
      /EHsc               # Enable C++ exception handling
      /Zc:preprocessor    # Use conforming preprocessor
      /translateInclude   # Automatically translate #include to import for standard library
    )
  endif()

  target_sources(VulkanCppModule
    PUBLIC
    FILE_SET cxx_modules TYPE CXX_MODULES
    BASE_DIRS
    "${Vulkan_INCLUDE_DIR}"
    FILES
    "${Vulkan_INCLUDE_DIR}/vulkan/vulkan.cppm"
  )


  # Add the vulkan.cppm file directly as a source file
  target_sources(VulkanCppModule
    PRIVATE
    "${Vulkan_INCLUDE_DIR}/vulkan/vulkan.cppm"
  )
else()
  # Create a dummy interface library when C++ 20 module is disabled
  add_library(VulkanCppModule INTERFACE)
  add_library(Vulkan::cppm ALIAS VulkanCppModule)
  target_link_libraries(VulkanCppModule INTERFACE Vulkan::Vulkan)
  target_compile_definitions(VulkanCppModule
    INTERFACE VULKAN_HPP_DISPATCH_LOADER_DYNAMIC=1 VULKAN_HPP_NO_STRUCT_CONSTRUCTORS=1
  )
endif()

# stb is header-only with no CMakeLists.txt of its own; just point at its submodule checkout.
set(STB_INCLUDEDIR "${EXTERNAL_DIR}/stb")

find_program(SLANGC_EXECUTABLE slangc HINTS $ENV{VULKAN_SDK}/bin REQUIRED)

set(TEMPLATE_DIR ${CMAKE_BINARY_DIR}/${TEMPLATE_NAME})

add_executable (${TEMPLATE_NAME} main.cpp)
set_target_properties (${TEMPLATE_NAME} PROPERTIES RUNTIME_OUTPUT_DIRECTORY ${TEMPLATE_DIR})
set_target_properties (${TEMPLATE_NAME} PROPERTIES CXX_STANDARD 20)
target_link_libraries (${TEMPLATE_NAME} Vulkan::cppm glfw)
target_include_directories (${TEMPLATE_NAME} PRIVATE ${STB_INCLUDEDIR})

# Add compile definition if C++ 20 module is enabled
if(ENABLE_CPP20_MODULE)
  target_compile_definitions(${TEMPLATE_NAME} PRIVATE USE_CPP20_MODULES=1)
endif()

# Define VULKAN_HPP_HANDLE_ERROR_OUT_OF_DATE_AS_SUCCESS to treat VK_ERROR_OUT_OF_DATE_KHR as a success code
target_compile_definitions(${TEMPLATE_NAME} PRIVATE "VULKAN_HPP_HANDLE_ERROR_OUT_OF_DATE_AS_SUCCESS" )

if(WIN32)
  if(${CMAKE_GENERATOR} MATCHES "Visual Studio.*")
    set_target_properties(${TEMPLATE_NAME} PROPERTIES VS_DEBUGGER_WORKING_DIRECTORY ${TEMPLATE_DIR})
  endif()
endif()

# Slang shader
set (SHADER_TARGET ${TEMPLATE_NAME}Shader)
set (SHADERS_DIR ${TEMPLATE_DIR}/shaders)
set (SHADER_SOURCES "${CMAKE_CURRENT_SOURCE_DIR}/shader.slang")
set (ENTRY_POINTS -entry vertMain -entry fragMain)
add_custom_command(OUTPUT ${SHADERS_DIR} COMMAND ${CMAKE_COMMAND} -E make_directory ${SHADERS_DIR})
add_custom_command(
  OUTPUT  ${SHADERS_DIR}/slang.spv
  COMMAND ${SLANGC_EXECUTABLE} ${SHADER_SOURCES} -target spirv -profile spirv_1_4 -emit-spirv-directly -fvk-use-entrypoint-name ${ENTRY_POINTS} -o ${TEMPLATE_DIR}/shaders/slang.spv
  WORKING_DIRECTORY ${SHADERS_DIR}
  DEPENDS ${SHADERS_DIR} ${SHADER_SOURCES}
  COMMENT "Compiling Slang Shaders"
  VERBATIM
)
add_custom_target(${SHADER_TARGET} DEPENDS ${SHADERS_DIR}/slang.spv)
add_dependencies(${TEMPLATE_NAME} ${SHADER_TARGET})

# Assets
set (ASSET_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../assets/")
file (COPY ${ASSET_DIR}/viking_room.obj DESTINATION ${TEMPLATE_DIR}/models)
file (COPY ${ASSET_DIR}/viking_room.png DESTINATION ${TEMPLATE_DIR}/textures)
