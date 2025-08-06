# Day 1: Introduction to GDB Architecture

## Objectives
- Understand the high-level architecture of GDB
- Build GDB from source
- Learn about GDB's component structure
- Set up development environment

## Key Components

GDB's architecture consists of several key components:

1. **Command-Line Interface (CLI)**: The traditional text interface
2. **Machine Interface (MI)**: For programmatic control of GDB
3. **Symbol Processing**: Reading debugging information
4. **Target System Interface**: Connection to the program being debugged
5. **Expression Evaluation**: Parsing and evaluating expressions
6. **Core Components**: Event handling, breakpoints, etc.

## Building GDB from Source

```bash
# Configure GDB
./configure --prefix=/path/to/install

# Build
make

# Install
make install
```

## Exploring the Codebase

Important directories:
- `gdb/`: Main GDB source code
- `gdbserver/`: Remote debugging server
- `gdbsupport/`: Shared support code
- `bfd/`: Binary File Descriptor library

## Exercises

1. Build GDB from source with Python support enabled
2. Examine the main data structures in `gdb/target.h` and `gdb/inferior.h`
3. Create a simple C program with debugging symbols and analyze how GDB loads it
4. Trace the execution path of a simple GDB command like `break main`