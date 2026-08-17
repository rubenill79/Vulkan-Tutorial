# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this repository is

This is the source for the **Khronos Vulkan® Tutorial**, a documentation site (not an application/library repo). It is based on Alexander Overvoorde's original vulkan-tutorial.com, extended by Khronos and Holochip with modern Vulkan concepts: Vulkan 1.4 baseline, dynamic rendering (no render passes), timeline semaphores, Slang as the primary shading language, C++20, and Vulkan-Hpp with RAII.

The tutorial is only meant to be rendered as part of the Antora-based [Vulkan-Site](https://github.com/KhronosGroup/Vulkan-Site) multi-repo doc build (see `CONTRIBUTING.adoc`). Things that look broken in GitHub's own `.adoc` preview (e.g. missing images, `link:{attachmentsdir}/...`) are expected and fine.

## Repository structure

- `en/` — tutorial prose in AsciiDoc (`.adoc`). Chapters `00`–`18` are the core tutorial; each chapter is either a single `.adoc` file or a directory of numbered sub-sections (e.g. `en/03_Drawing_a_triangle/00_Setup/01_Instance.adoc`). Code shown in the prose is written by hand inline in fenced `[,c++]` blocks — it is **not** `include::`-pulled from `attachments/`, so when a chapter's C++ changes, the corresponding prose snippets must be updated by hand to match, and vice versa.
  - Extended tracks live in their own subtrees: `Building_a_Simple_Engine/`, `Synchronization/`, `Advanced_glTF/`, `Advanced_Vulkan_Compute/`, `ML_Inference/`, `OpenXR_Vulkan_Spatial_Computing/`, `AI_Assisted_Vulkan/`, `courses/`.
- `attachments/` — the buildable C++ reference implementation. Each core-tutorial checkpoint is one standalone, compilable `.cpp` file named after its chapter (e.g. `attachments/17_swap_chain_recreation.cpp` is the complete, working state of the code through chapter 17 — not a diff). Shaders are paired `.vert`/`.frag`/`.comp` (GLSL) plus an equivalent `.slang` file, numbered to match the chapter that introduces them (e.g. `27_shader_depth.*`). Extended-track engines live in their own subfolders with their own `CMakeLists.txt`: `simple_engine/`, `compute/`, `advanced_gltf/`, `ml_inference/`, `openxr_engine/`, `sync2_engine/`, `siggraph2026_vk_tutorial/`, plus `android/` for the Android build and `template/` as a bare starting scaffold for a new chapter. `external/` holds the git submodules (GLFW, GLM, tinyobjloader, tinygltf, stb, KTX) consumed by `attachments/CMakeLists.txt` and `attachments/template/CMakeLists.txt` — see `.gitmodules` for pinned versions; the extended-track engines do not use this directory.
- `images/` — illustrations/screenshots referenced from `en/`.
- `antora/` — Antora module config for the doc-site build (`antora.yml`, `modules/ROOT/nav.adoc`, `Makefile`/`make_helper.py` used to stage `en/`, `images/`, and `attachments/` into `modules/ROOT` for Antora — not something you normally need to run by hand).
- `scripts/` — dependency install scripts (see below).

## Building and running the tutorial code (`attachments/`)

The core tutorial chapters are all driven by `attachments/CMakeLists.txt`; each is registered via the `add_chapter(NAME SHADER ... TEXTURES ... MODELS ... LIBS ...)` CMake function, which builds `NAME.cpp` into an executable, compiles any associated shaders (both GLSL via `glslangValidator` and Slang via `slangc`) into a `shaders/` folder next to the binary, and copies any textures/models into the binary's output directory. To add a new chapter, follow this same pattern (see `attachments/template/` for a bare starting point).

GLFW, GLM, tinyobjloader, tinygltf, stb and KTX are vendored as git submodules under `attachments/external/` (pinned versions tracked in `.gitmodules`) and built from source by `attachments/CMakeLists.txt` via `add_subdirectory()` — clone with `--recurse-submodules`, or run `git submodule update --init --recursive` if you already cloned without it. Only the Vulkan SDK itself is not vendored and still needs to be found on the system:

```bash
# Linux (apt/dnf/pacman)
./scripts/install_dependencies_linux.sh
# Windows (vcpkg)
scripts\install_dependencies_windows.bat
```

These scripts still install GLFW/GLM/tinyobjloader/tinygltf/stb/KTX too, because the extended-track engines (see below) resolve them via `find_package()` rather than submodules — don't remove those lines when touching the scripts. The Vulkan SDK itself must be installed separately from https://vulkan.lunarg.com/ on both platforms.

GLM 0.9.9.8 and tinyobjloader v2.0.0rc10's vendored `CMakeLists.txt` predate CMake's `cmake_minimum_required` floor, so `attachments/CMakeLists.txt` wraps their `add_subdirectory()` calls in `set(CMAKE_POLICY_VERSION_MINIMUM 3.5)` — needed for CMake ≥ 4.0. KTX-Software's own build is heavier (bundles astc-encoder/basisu/zstd/dfdutils); `attachments/CMakeLists.txt` forces `KTX_FEATURE_TESTS`/`TOOLS`/`DOC`/`LOADTEST_APPS` off and `BUILD_SHARED_LIBS` off to keep it to a static `ktx` lib with no extra tool dependencies (fmt, cxxopts).

Note that `attachments/CMake/FindKTX.cmake` (still used by the extended-track engines) has a latent bug: on Windows/macOS its `find_package_handle_standard_args(KTX REQUIRED_VARS ...)` call inherits `REQUIRED` from the outer `find_package(KTX REQUIRED)` and hard-errors before ever reaching its own `FetchContent` fallback below it — that fallback only actually runs on Linux (where the search is skipped entirely). Not touched, since it's out of scope for the core tutorial's submodule setup.

Configure and build (from `attachments/`):

```bash
cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_CXX_FLAGS="-std=c++20"   # Linux/clang
cmake --build build --config Release --parallel 4
```

```powershell
# Windows (MSVC + vcpkg)
cmake -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_TOOLCHAIN_FILE="$env:VCPKG_INSTALLATION_ROOT/scripts/buildsystems/vcpkg.cmake"
cmake --build build --config Release --parallel 4
```

Each chapter produces its own executable under `build/<chapter_name>/` (e.g. `build/15_hello_triangle/15_hello_triangle`, or `.../Release/15_hello_triangle.exe` on Windows). Run a single chapter's binary directly from there; there is no test suite — CI's "test" step is simply asserting that key chapter binaries (`00_base_code`, `15_hello_triangle`, `31_compute_shader`) were produced.

Optional: `-DENABLE_CPP20_MODULE=ON` builds against the C++20 `vulkan.cppm` module instead of the classic `vulkan_raii.hpp` header (off by default).

The extended-track projects (`simple_engine`, `compute`, `advanced_gltf`, `ml_inference`, `openxr_engine`) are independent CMake projects with their own `CMakeLists.txt` and their own CI workflows (`.github/workflows/*_ci.yml`); build each from within its own subdirectory the same way.

Android chapters (`34_android`, `35_gltf_ktx`) build via Gradle from `attachments/android/`, with supported chapters listed in `attachments/android/app/src/main/cpp/CMakeLists.txt`.

## Formatting and quality checks

- C++ style is enforced by the `.clang-format` in `attachments/` (column-limit 0, 4-space indent, sorted includes). Format changed files before committing, e.g.:
  ```bash
  cd attachments
  clang-format -i -- 15_hello_triangle.*
  ```
  CI (`quality-checks.yml`) runs `clang-format-diff.py` against `main` on `.cpp`/`.h` files and fails the PR if it produces any diff.
- REUSE/SPDX license compliance is checked in CI (`reuse-compliance.yml`); every file's license is declared in `REUSE.toml` by path glob. New files under a path not already covered need a corresponding `[[annotations]]` entry there — note that `attachments/` code is CC0-1.0 while `en/` prose is generally CC-BY-SA-4.0 (core chapters) or Apache-2.0 (extended tracks), and license varies by path.

## Working with the prose (`en/`)

- AsciiDoc format; see the [Antora AsciiDoc primer](https://docs.antora.org/antora/latest/asciidoc/asciidoc/) if unfamiliar. Cross-references use `xref:` with paths relative to the Antora page structure.
- Because prose code blocks are hand-copied rather than included from `attachments/`, any change to a chapter's `.cpp`/shader file should be mirrored in the matching `en/` snippets (and vice versa) so the two stay consistent.
- Small fixes (typos, grammar) are welcome as direct PRs; larger content changes should be coordinated via an issue first (per `CONTRIBUTING.adoc`), since content direction is driven internally within Khronos.

## Licensing model

This repo mixes licenses per-directory/file, tracked via REUSE (`REUSE.toml`): core `en/` chapters are CC-BY-SA-4.0, extended-track `en/` content is Apache-2.0, all `attachments/` code is CC0-1.0 (public-domain-like) except `attachments/CMake/FindVulkan.cmake` (BSD-3-Clause), and `images/` are CC-BY-4.0. Match the license already used for a given path when adding new files, and update `REUSE.toml` accordingly.
