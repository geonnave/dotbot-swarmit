# rgbled — sandbox app exercising the PWM-driven RGB LED.
#
# Adds rgbled_pwm.c on top of the dotbot_libs INTERFACE (which already
# carries board.c, timer.c, etc.). rgbled_pwm.c is not (yet) part of
# the dotbot_libs INTERFACE target_sources; when that catches up, this
# explicit list can shrink.

add_executable(rgbled
    main.c
    ${DOTBOT_LIBS}/drv/rgbled_pwm/rgbled_pwm.c
)

target_link_libraries(rgbled PRIVATE
    dotbot_libs
    ${CMSE_IMPLIB}
)

target_include_directories(rgbled PRIVATE
    # Nordic MDK + ARM CMSIS-Core headers come transitively via dotbot_libs.
    ${DOTBOT_LIBS}/drv/rgbled_pwm    # rgbled_pwm.h is under its own dir
)

target_compile_definitions(rgbled PRIVATE
    NRF5340_XXAA
    NRF_APPLICATION
    __NRF_FAMILY
    NRF_TRUSTZONE_NONSECURE
    USE_SWARMIT
    BOARD_DOTBOT_V3
)

target_link_options(rgbled PRIVATE
    -T${NS_LINKER_SCRIPT}
    -Wl,-Map=${CMAKE_CURRENT_BINARY_DIR}/rgbled.map
)

set_target_properties(rgbled PROPERTIES LINK_DEPENDS ${NS_LINKER_SCRIPT})

add_custom_command(TARGET rgbled POST_BUILD
    COMMAND ${CMAKE_OBJCOPY} -O ihex   $<TARGET_FILE:rgbled> ${CMAKE_CURRENT_BINARY_DIR}/rgbled.hex
    COMMAND ${CMAKE_OBJCOPY} -O binary $<TARGET_FILE:rgbled> ${CMAKE_CURRENT_BINARY_DIR}/rgbled.bin
    COMMAND ${CMAKE_SIZE} $<TARGET_FILE:rgbled>
    BYPRODUCTS ${CMAKE_CURRENT_BINARY_DIR}/rgbled.hex ${CMAKE_CURRENT_BINARY_DIR}/rgbled.bin
    COMMENT "rgbled: hex + bin"
)
