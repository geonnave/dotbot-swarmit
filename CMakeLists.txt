# dotbot-swarmit — opt-in CMake build (additive, SES projects unchanged).
#
# Quick start:
#
#   # Use the bundled dotbot-libs submodule (default — what CI does):
#   cmake -B build -DCMAKE_TOOLCHAIN_FILE=cmake/arm-none-eabi.cmake -G Ninja
#   cmake --build build
#
#   # Use a local dotbot-libs checkout (cross-repo iteration):
#   cmake -B build -DCMAKE_TOOLCHAIN_FILE=cmake/arm-none-eabi.cmake \
#         -DDOTBOT_LIBS=/path/to/local/DotBot-libs -G Ninja
#
# This is the TrustZone non-secure (NS) side: every app here is sandboxed
# under the swarmit secure bootloader and links against the bootloader's
# NSC import library (`cmse_implib.a`, committed at the repo root by
# convention — the bootloader build copies it here as a post-build step).
#
# First-cut apps with CMakeLists.txt: dotbot, spin, rgbled. The other
# four (dotbot-simple, motors, move, timer) keep their .emProject files
# and can be opted into CMake later by adding their own CMakeLists.txt.

cmake_minimum_required(VERSION 3.20)

project(dotbot-swarmit
    LANGUAGES C ASM
    VERSION 0.0.1
)

set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

# Cortex-M33 hard-float (NS side; same FPU profile as the secure side).
set(CPU_FLAGS
    -mcpu=cortex-m33
    -mthumb
    -mfloat-abi=hard
    -mfpu=fpv5-sp-d16
)

set(COMMON_FLAGS
    ${CPU_FLAGS}
    -ffunction-sections
    -fdata-sections
    -Wall
    -Wextra
    -Wpedantic
    -Wno-missing-attributes
    -O0
    -g3
)

add_compile_options(${COMMON_FLAGS})
add_link_options(
    ${CPU_FLAGS}
    -Wl,--gc-sections
    -Wl,--print-memory-usage
    --specs=nosys.specs
    -nostartfiles
)

# ── Nordic MDK + ARM CMSIS-Core via FetchContent ─────────────────────
include(FetchContent)

FetchContent_Declare(nrfx
    GIT_REPOSITORY https://github.com/NordicSemiconductor/nrfx.git
    GIT_TAG        v3.5.0
    GIT_SHALLOW    TRUE
)
FetchContent_Declare(cmsis_core
    GIT_REPOSITORY https://github.com/ARM-software/CMSIS_5.git
    GIT_TAG        5.9.0
    GIT_SHALLOW    TRUE
)
FetchContent_MakeAvailable(nrfx cmsis_core)

set(NRFX_MDK_INCLUDE   ${nrfx_SOURCE_DIR}/mdk                       CACHE INTERNAL "Nordic MDK headers")
set(CMSIS_CORE_INCLUDE ${cmsis_core_SOURCE_DIR}/CMSIS/Core/Include  CACHE INTERNAL "ARM CMSIS-Core headers")

# ── dotbot-libs (bundled submodule by default) ───────────────────────
set(DOTBOT_LIBS "${CMAKE_CURRENT_SOURCE_DIR}/dotbot-libs"
    CACHE PATH "Path to dotbot-libs. Defaults to the bundled submodule.")

if(NOT EXISTS "${DOTBOT_LIBS}/CMakeLists.txt")
    message(FATAL_ERROR
        "DOTBOT_LIBS=${DOTBOT_LIBS} has no CMakeLists.txt. "
        "Either initialize the bundled submodule "
        "(git submodule update --init --recursive) or override "
        "-DDOTBOT_LIBS=/path/to/your/DotBot-libs checkout.")
endif()

add_subdirectory(${DOTBOT_LIBS} dotbot-libs-build EXCLUDE_FROM_ALL)

# ── NSC import library from the swarmit bootloader ───────────────────
# cmse_implib.a is committed at the repo root by convention — the
# swarmit bootloader build emits it and copies it here as a post-build
# step. NS apps link against it to reach the bootloader's secure
# entries (swarmit_keep_alive, swarmit_localization_handle_isr, ...).
set(CMSE_IMPLIB "${CMAKE_CURRENT_SOURCE_DIR}/cmse_implib.a"
    CACHE FILEPATH "Path to the swarmit bootloader's NSC import library.")

if(NOT EXISTS "${CMSE_IMPLIB}")
    message(FATAL_ERROR
        "CMSE_IMPLIB=${CMSE_IMPLIB} not found. The committed copy at the "
        "repo root should exist; if missing, rebuild the swarmit "
        "bootloader and copy its output here, or override "
        "-DCMSE_IMPLIB=/path/to/cmse_implib.a.")
endif()

# Linker script path (shared by all NS apps below).
set(NS_LINKER_SCRIPT ${CMAKE_CURRENT_SOURCE_DIR}/cmake/targets/nrf5340-app-ns/nrf5340_app_ns.ld
    CACHE FILEPATH "Linker script for nRF5340 NS apps.")

# ── Apps ─────────────────────────────────────────────────────────────
# Apps without a CMakeLists.txt are still buildable via their existing
# .emProject files in SES.

add_subdirectory(spin)
add_subdirectory(rgbled)
add_subdirectory(dotbot)
