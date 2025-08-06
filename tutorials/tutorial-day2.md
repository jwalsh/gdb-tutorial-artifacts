# Day 2: Debugging with GDB

## Objectives
- Learn GDB command syntax
- Understand breakpoints and watchpoints
- Work with GDB scripting
- Debug real examples

## GDB Command Categories

1. **Running Programs**: `run`, `start`, `continue`, `step`, `next`, `finish`
2. **Breakpoints**: `break`, `watch`, `catch`, `condition`, `commands`
3. **Stack Manipulation**: `backtrace`, `frame`, `up`, `down`
4. **Data Examination**: `print`, `display`, `x`, `info`
5. **Control Flow**: `call`, `return`, `jump`

## Advanced Breakpoints

```gdb
# Conditional breakpoint
break file.c:123 if count > 5

# Breakpoint with commands
break main
commands
  print argc
  print argv[0]
  continue
end

# Watchpoint on expression
watch *ptr + offset

# Catchpoint for exceptions
catch throw
```

## GDB Scripting

Create a file `script.gdb`:
```gdb
define print_list
  set $node = $arg0
  while $node
    print *$node
    set $node = $node->next
  end
end

document print_list
Print all elements in a linked list.
Usage: print_list first_node
end
```

Load with: `source script.gdb`

## Exercises

1. Create a program with a linked list and write a GDB script to traverse and print it
2. Set up complex conditional breakpoints with commands
3. Use watchpoints to catch memory corruption
4. Create a GDB initialization file (.gdbinit) with custom commands and settings