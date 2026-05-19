/*
 * GNU ld linker script for nRF5340 application core, NON-SECURE mode
 * (TrustZone NS partition, sandboxed under the swarmit bootloader).
 *
 * Memory map (from dotbot-swarmit's SES setup, nRF5340_xxAA_Application_
 * MemoryMap.xml + flash_placement.xml):
 *   FLASH1  0x00010000   960 KiB   ← NS app starts 64 KiB past flash zero
 *                                    (low 64 KiB is the swarmit secure
 *                                    bootloader + NSC region 0xFF00–0xFFFF)
 *   RAM1    0x20020000   128 KiB   ← NS RAM partition
 *                                    (low 128 KiB of RAM1 is reserved
 *                                    for the secure side + shared_data
 *                                    IPC region at 0x20004000)
 *
 * No `.shared_data` section here — NS code accesses the IPC region by
 * absolute address (0x20004000), the secure side owns its placement.
 * dotbot-libs's cpu.c gates the __shared_data_*__ symbol references
 * under !NRF_TRUSTZONE_NONSECURE, so the symbols are unreferenced for
 * NS builds (verified in DotBot-libs/nRF/System/cpu.c:145).
 */

MEMORY
{
    FLASH (rx)  : ORIGIN = 0x00010000, LENGTH = 960K
    RAM   (rwx) : ORIGIN = 0x20020000, LENGTH = 128K
}

ENTRY(reset_handler)

__STACKSIZE__         = 8K;
__STACKSIZE_PROCESS__ = 0;
__HEAPSIZE__          = 0;

SECTIONS
{
    /* ── FLASH ─────────────────────────────────────────────────── */

    .vectors :
    {
        KEEP(*(.vectors))
        KEEP(*(.isr_vector))
    } > FLASH

    .text :
    {
        *(.text*)
        *(.init)
        *(.init_rodata)
        . = ALIGN(4);
    } > FLASH

    .rodata :
    {
        *(.rodata*)
        . = ALIGN(4);
    } > FLASH

    /* ── Initialized data: copied flash → RAM by reset_handler ──── */

    .data :
    {
        . = ALIGN(4);
        __data_start__ = .;
        *(.data*)
        *(.data_run)
        . = ALIGN(4);
        __data_end__ = .;
    } > RAM AT > FLASH
    __data_load_start__ = LOADADDR(.data);

    .fast :
    {
        . = ALIGN(4);
        __fast_start__ = .;
        *(.fast*)
        *(.fast_run)
        . = ALIGN(4);
        __fast_end__ = .;
    } > RAM AT > FLASH
    __fast_load_start__ = LOADADDR(.fast);

    .ctors :
    {
        . = ALIGN(4);
        __ctors_start__ = .;
        KEEP(*(SORT(.ctors.*)))
        KEEP(*(.ctors))
        __ctors_end__ = .;
    } > RAM AT > FLASH
    __ctors_load_start__ = LOADADDR(.ctors);

    .dtors :
    {
        . = ALIGN(4);
        __dtors_start__ = .;
        KEEP(*(SORT(.dtors.*)))
        KEEP(*(.dtors))
        __dtors_end__ = .;
    } > RAM AT > FLASH
    __dtors_load_start__ = LOADADDR(.dtors);

    __rodata_start__       = .;
    __rodata_end__         = .;
    __rodata_load_start__  = .;

    .tdata :
    {
        . = ALIGN(4);
        __tdata_start__ = .;
        *(.tdata*)
        *(.tdata_run)
        . = ALIGN(4);
        __tdata_end__ = .;
    } > RAM AT > FLASH
    __tdata_load_start__ = LOADADDR(.tdata);

    /* ── Uninitialized data: zero'd by reset_handler ────────────── */

    .bss (NOLOAD) :
    {
        . = ALIGN(4);
        __bss_start__ = .;
        *(.bss*)
        *(COMMON)
        . = ALIGN(4);
        __bss_end__ = .;
    } > RAM

    .tbss (NOLOAD) :
    {
        . = ALIGN(4);
        __tbss_start__ = .;
        *(.tbss*)
        __tbss_end__ = .;
    } > RAM

    /* ── Heap (empty for now) ──────────────────────────────────── */

    .heap (NOLOAD) :
    {
        . = ALIGN(8);
        __heap_start__ = .;
        . = . + __HEAPSIZE__;
        __heap_end__ = .;
    } > RAM

    PROVIDE(end  = __heap_start__);
    PROVIDE(_end = __heap_start__);

    /* ── Process stack (empty — no RTOS) ───────────────────────── */

    .stack_process (NOLOAD) :
    {
        . = ALIGN(8);
        __stack_process_start__ = .;
        . = . + __STACKSIZE_PROCESS__;
        __stack_process_end__ = .;
    } > RAM

    /* ── Main stack at top of NS RAM partition ─────────────────── */

    .stack ORIGIN(RAM) + LENGTH(RAM) - __STACKSIZE__ (NOLOAD) :
    {
        . = ALIGN(8);
        __stack_start__ = .;
        . = . + __STACKSIZE__;
        __stack_end__ = .;
    } > RAM

    /DISCARD/ :
    {
        *(.ARM.exidx*)
        *(.ARM.extab*)
    }
}
