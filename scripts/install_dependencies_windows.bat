@echo off
echo Installing dependencies for Vulkan Tutorial...

:: GLFW, GLM, tinyobjloader, tinygltf, stb and KTX used by the core tutorial
:: chapters (attachments\00_base_code.cpp .. attachments\38_ray_tracing.cpp and
:: attachments\template\) are vendored as git submodules under
:: attachments\external\ and built from source by attachments\CMakeLists.txt,
:: so they no longer need to come from vcpkg for that project. Fetch them now
:: if they haven't been checked out yet:
echo Fetching vendored submodules (attachments\external\)...
git submodule update --init --recursive

:: The vcpkg packages installed below are still required: the extended-track
:: engines (attachments\simple_engine, attachments\compute,
:: attachments\advanced_gltf, attachments\openxr_engine,
:: attachments\sync2_engine) continue to resolve GLFW/GLM/tinyobjloader/
:: tinygltf/stb/KTX via find_package() instead of submodules.

:: Check if vcpkg is installed
where vcpkg >nul 2>nul
if %ERRORLEVEL% neq 0 (
    echo vcpkg not found. Please install vcpkg first.
    echo Visit https://github.com/microsoft/vcpkg for installation instructions.
    echo Typically, you would:
    echo 1. git clone https://github.com/Microsoft/vcpkg.git
    echo 2. cd vcpkg
    echo 3. .\bootstrap-vcpkg.bat
    echo 4. Add vcpkg to your PATH
    exit /b 1
)

:: Enable binary caching for vcpkg
echo Enabling binary caching for vcpkg...
set VCPKG_BINARY_SOURCES=clear;files,%TEMP%\vcpkg-cache,readwrite

:: Create cache directory if it doesn't exist
if not exist %TEMP%\vcpkg-cache mkdir %TEMP%\vcpkg-cache

:: Install all dependencies at once using vcpkg in classic mode
echo Installing all dependencies...
vcpkg install glfw3 glm tinyobjloader stb tinygltf nlohmann-json ktx[vulkan] openal-soft --triplet=x64-windows

:: Remind about Vulkan SDK
echo.
echo Don't forget to install the Vulkan SDK from https://vulkan.lunarg.com/
echo.

echo All dependencies have been installed successfully!
echo You can now use CMake to build your Vulkan project.
echo.
echo Example CMake command:
echo cmake -B build -S . -DCMAKE_TOOLCHAIN_FILE=[path\to\vcpkg]\scripts\buildsystems\vcpkg.cmake
echo cmake --build build

exit /b 0
