OUTPUT_FORMAT("elf64-x86-64")
ENTRY(kernel_main)
phys = 0x100000;

SECTIONS {
  . = 0x100000;
  .text : { *(.text*) }
  .rodata : { *(.rodata*) }
  .data : { *(.data*) }
  .bss : { *(.bss*) }
}
