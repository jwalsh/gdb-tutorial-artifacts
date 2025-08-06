# Day 3: GDB Internals Deep Dive

## Objectives
- Understand symbol tables and debug info
- Learn about GDB's expression handling
- Study the execution control mechanisms
- Explore remote debugging protocols

## Symbol Tables and Debug Info

GDB supports multiple debug formats:
- DWARF (most common)
- STABS
- COFF
- XCOFF

Key files to study:
- `gdb/dwarf2read.c`: DWARF debug format reader
- `gdb/symtab.c`: Symbol table management
- `gdb/psymtab.c`: Partial symbol tables for quick loading

## Expression Handling

GDB expression evaluation involves:
1. Parsing (`gdb/expression.c`, `gdb/parse.c`)
2. Type checking (`gdb/gdbtypes.c`)
3. Evaluation (`gdb/eval.c`)
4. Value processing (`gdb/value.c`)

## Execution Control

Breakpoint implementation:
- `gdb/breakpoint.c`: Breakpoint management
- `gdb/target.c`: Target system interface
- `gdb/infrun.c`: Control of program execution

## Remote Debugging Protocol

The GDB Remote Serial Protocol (RSP):
- Text-based packet protocol
- Commands for memory/register access, execution control
- Implemented in `gdb/remote.c` and `gdbserver/remote-utils.c`

Sample packet:
```
$m800,10#45    (read 16 bytes from address 0x800)
$OK#9A         (success response)
```

## Exercises

1. Trace how GDB loads DWARF information using `readelf` and GDB logging
2. Implement a simple expression parser extension for GDB
3. Set up a remote debugging session with gdbserver and analyze the packet exchange
4. Study the implementation of a specific breakpoint type (e.g., hardware breakpoints)