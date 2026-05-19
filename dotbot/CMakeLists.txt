# dotbot — full sandbox app: motor control, position-based control
# loop, advertisements, secure entries for battery / localization,
# rgbled-pwm heartbeat. Largest dotbot-swarmit app.
#
# Sources beyond dotbot_libs INTERFACE: control_loop.c (waypoint
# follower + pure-pursuit), protocol.c (wire-protocol pack/unpack),
# rgbled_pwm.c (PWM-driven RGB LED). When dotbot_libs's INTERFACE
# grows to include them, this list shrinks.

add_executable(swarmit_dotbot
    main.c
    ${DOTBOT_LIBS}/drv/control_loop/control_loop.c
    ${DOTBOT_LIBS}/drv/protocol/protocol.c
    ${DOTBOT_LIBS}/drv/rgbled_pwm/rgbled_pwm.c
)

target_link_libraries(swarmit_dotbot PRIVATE
    dotbot_libs
    ${CMSE_IMPLIB}
    m   # newlib's libm — control_loop.c uses sqrtf/powf/atan2f
)

target_include_directories(swarmit_dotbot PRIVATE
    # Nordic MDK + ARM CMSIS-Core headers come transitively via dotbot_libs.
    ${DOTBOT_LIBS}/drv/control_loop
    ${DOTBOT_LIBS}/drv/protocol
    ${DOTBOT_LIBS}/drv/rgbled_pwm
)

target_compile_definitions(swarmit_dotbot PRIVATE
    NRF5340_XXAA
    NRF_APPLICATION
    __NRF_FAMILY
    NRF_TRUSTZONE_NONSECURE
    USE_SWARMIT
    BOARD_DOTBOT_V3
    DOTBOT_CONTROL_LOOP_USE_PURE_PURSUIT
)

target_link_options(swarmit_dotbot PRIVATE
    -T${NS_LINKER_SCRIPT}
    -Wl,-Map=${CMAKE_CURRENT_BINARY_DIR}/swarmit_dotbot.map
)

set_target_properties(swarmit_dotbot PROPERTIES LINK_DEPENDS ${NS_LINKER_SCRIPT})

add_custom_command(TARGET swarmit_dotbot POST_BUILD
    COMMAND ${CMAKE_OBJCOPY} -O ihex   $<TARGET_FILE:swarmit_dotbot> ${CMAKE_CURRENT_BINARY_DIR}/swarmit_dotbot.hex
    COMMAND ${CMAKE_OBJCOPY} -O binary $<TARGET_FILE:swarmit_dotbot> ${CMAKE_CURRENT_BINARY_DIR}/swarmit_dotbot.bin
    COMMAND ${CMAKE_SIZE} $<TARGET_FILE:swarmit_dotbot>
    BYPRODUCTS ${CMAKE_CURRENT_BINARY_DIR}/swarmit_dotbot.hex ${CMAKE_CURRENT_BINARY_DIR}/swarmit_dotbot.bin
    COMMENT "swarmit_dotbot: hex + bin"
)
