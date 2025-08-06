# Day 4: Advanced GDB Features

## Objectives
- Work with GDB Python scripting
- Understand custom pretty printers
- Learn about reverse debugging
- Study non-stop debugging

## GDB Python Scripting

GDB provides a comprehensive Python API:
- Access to symbols, frames, breakpoints
- Event handling
- Command creation
- Value pretty printing

Example Python script:
```python
import gdb

class HelloCommand(gdb.Command):
    """Prints hello world"""
    def __init__(self):
        super(HelloCommand, self).__init__("hello", gdb.COMMAND_USER)
    
    def invoke(self, arg, from_tty):
        print("Hello, World!")

HelloCommand()
```

## Custom Pretty Printers

```python
class VectorPrinter:
    """Print a std::vector"""
    def __init__(self, val):
        self.val = val
    
    def to_string(self):
        return f"std::vector of size {self.val['_M_impl']['_M_finish'] - self.val['_M_impl']['_M_start']}"
    
    def children(self):
        start = self.val['_M_impl']['_M_start']
        finish = self.val['_M_impl']['_M_finish']
        count = 0
        while start != finish:
            yield f"[{count}]", start.dereference()
            start += 1
            count += 1

def register_printers(obj):
    gdb.printing.register_pretty_printer(obj, lookup_function)

def lookup_function(val):
    if val.type.tag and val.type.tag.startswith('std::vector<'):
        return VectorPrinter(val)
    return None
```

## Reverse Debugging

Record execution for "time travel" debugging:
```gdb
record full
continue
# After a crash or error
reverse-continue
reverse-step
reverse-next
```

Implementation details:
- `gdb/record.c`: Generic record functionality
- `gdb/record-full.c`: Full record/replay
- `gdb/btrace.c`: Branch trace recording

## Non-Stop Debugging

Debug multiple threads independently:
```gdb
set non-stop on
set target-async on
thread 1 continue
thread 2 step
```

Implementation:
- `gdb/infrun.c`: Control of program execution
- `gdb/target.c`: Target system interface

## Exercises

1. Write a Python pretty printer for a complex data structure
2. Create a GDB Python script that analyzes call patterns
3. Set up record/replay debugging and practice "time travel"
4. Debug a multi-threaded application using non-stop mode