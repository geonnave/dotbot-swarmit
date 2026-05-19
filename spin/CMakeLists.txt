# spin — minimal sandbox app: spin the motors, blink the LED, keep
# alive via the bootloader, then stop and reboot.
#
# This is the simplest NS-mode CMake target. Its dependency surface is
# entirely within the dotbot_libs INTERFACE (board, gpio, timer,
# motors) plus the NSC entries from cmse_implib.a (swarmit_keep_alive,
# swarmit_localization_handle_isr — forward-declared inline in main.c).

add_executable(spin main.c)

target_link_libraries(spin PRIVATE
    dotbot_libs
    ${CMSE_IMPLIB}
)

target_include_directories(spin PRIVATE
    ${NRFX_MDK_INCLUDE}
    ${CMSIS_CORE_INCLUDE}
)

target_compile_definitions(spin PRIVATE
    NRF5340_XXAA
    NRF_APPLICATION
    __NRF_FAMILY
    NRF_TRUSTZONE_NONSECURE      # critical: flips bsp/gpio.h to NRF_P0_NS aliases
    USE_SWARMIT
    BOARD_DOTBOT_V3
)

target_link_options(spin PRIVATE
    -T${NS_LINKER_SCRIPT}
    -Wl,-Map=${CMAKE_CURRENT_BINARY_DIR}/spin.map
)

set_target_properties(spin PROPERTIES LINK_DEPENDS ${NS_LINKER_SCRIPT})

add_custom_command(TARGET spin POST_BUILD
    COMMAND ${CMAKE_OBJCOPY} -O ihex   $<TARGET_FILE:spin> ${CMAKE_CURRENT_BINARY_DIR}/spin.hex
    COMMAND ${CMAKE_OBJCOPY} -O binary $<TARGET_FILE:spin> ${CMAKE_CURRENT_BINARY_DIR}/spin.bin
    COMMAND ${CMAKE_SIZE} $<TARGET_FILE:spin>
    BYPRODUCTS ${CMAKE_CURRENT_BINARY_DIR}/spin.hex ${CMAKE_CURRENT_BINARY_DIR}/spin.bin
    COMMENT "spin: hex + bin"
)
