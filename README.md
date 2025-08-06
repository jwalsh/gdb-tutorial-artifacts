# GDB Internals Workshop

A comprehensive workshop for learning GDB internals, debugging techniques, and tool integration.

## 📚 Overview

This repository contains materials for a 5-day intensive workshop on GDB internals, including:
- GDB architecture and internals
- Advanced debugging techniques
- Emacs integration
- Formal specifications
- LLM integration patterns

## 🗂️ Structure

```
.
├── tutorials/          # Daily workshop materials
├── specs/              # Formal specifications (Coq, TLA+)
├── integrations/       # Tool integration guides
├── scripts/            # Utility scripts
└── binutils-gdb/       # Submodule reference to source code
```

## 🚀 Quick Start

1. Clone with submodules:
   ```bash
   git clone --recursive <repo-url>
   ```

2. Navigate to Day 1:
   ```bash
   cd tutorials/day1
   ```

3. Follow the daily curriculum

## 📖 Workshop Schedule

### Day 1: GDB Architecture
- Build GDB from source
- Understand component structure
- Explore codebase organization

### Day 2: Debugging Mastery
- Advanced breakpoint techniques
- GDB scripting
- Core dump analysis

### Day 3: Internals Deep Dive
- Symbol tables and debug info
- Expression evaluation
- Remote debugging protocols

### Day 4: Advanced Features
- Python extensions
- Custom pretty printers
- Reverse debugging

### Day 5: Tool Integration
- GDB/MI interface
- External tool connections
- LLM integration patterns

## 🛠️ Prerequisites

- C/C++ development environment
- Python 3.8+
- Emacs (optional, for integration guide)
- Git

## 📝 License

Educational materials - see individual components for licensing.

## 🔗 References

- [GDB Documentation](https://sourceware.org/gdb/documentation/)
- [Binutils-GDB Source](https://sourceware.org/git/binutils-gdb.git)