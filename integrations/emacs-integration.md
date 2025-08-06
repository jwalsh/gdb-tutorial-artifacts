# Emacs Integration with GDB

This guide covers how to effectively use GDB with Emacs for a powerful debugging experience.

## Setup

1. **Basic Configuration**
   ```elisp
   ;; Add to your .emacs or init.el
   (setq gdb-many-windows t)
   (setq gdb-show-main t)
   ```

2. **Key Bindings**
   ```elisp
   ;; Useful keybindings for GDB
   (global-set-key (kbd "<f5>") 'gdb)
   (global-set-key (kbd "<f6>") 'gud-next)
   (global-set-key (kbd "<f7>") 'gud-step)
   (global-set-key (kbd "<f8>") 'gud-finish)
   ```

## GDB Window Layout

When running with `gdb-many-windows` set to t, Emacs provides a comprehensive debugging environment:

```
+----------------------------------------------------------------------+
| Source                                 | Locals/Registers            |
|                                        |                             |
|                                        |                             |
|                                        |                             |
+----------------------------------------+-----------------------------+
| GDB Command Buffer                     | Stack Frame                 |
|                                        |                             |
|                                        |                             |
+----------------------------------------+-----------------------------+
| I/O                                    | Breakpoints/Threads         |
|                                        |                             |
|                                        |                             |
+----------------------------------------------------------------------+
```

## Usage Guide

### Starting GDB
```
M-x gdb
```
Enter the path to your executable when prompted.

### Common Commands
- `gud-next` (n) - Next line, skip function calls
- `gud-step` (s) - Step into function calls
- `gud-finish` (finish) - Run until current function returns
- `gud-cont` (c) - Continue execution
- `gud-break` (b) - Set breakpoint at line
- `gud-remove` (d) - Remove breakpoint

### Keyboard Navigation
- `C-x o` - Cycle through windows
- `C-x 1` - Keep only one window
- `C-x 2` - Split horizontally
- `C-x 3` - Split vertically

## Advanced Configurations

### Custom Layout
```elisp
(defun my-gdb-setup()
  (set-window-dedicated-p (selected-window) nil)
  (switch-to-buffer gud-comint-buffer)
  (delete-other-windows)
  (set-window-dedicated-p (selected-window) t)
  (setq gdb-source-window (selected-window))
  (let ((win (split-window nil nil 'right)))
    (select-window win)
    (set-window-dedicated-p win t)
    (gdb-set-window-buffer (gdb-locals-buffer-name)))
  ;; Add more windows as needed
)
(add-hook 'gdb-mode-hook 'my-gdb-setup)
```

### Integration with Project Management
```elisp
;; With projectile
(defun debug-project()
  (interactive)
  (let ((default-directory (projectile-project-root)))
    (call-interactively 'gdb)))
```

### GDB Specific Emacs Commands
- `gdb-restore-windows` - Restore window layout
- `gdb-display-locals-buffer` - Show locals
- `gdb-display-stack-buffer` - Show stack
- `gdb-display-breakpoints-buffer` - Show breakpoints

## Debugging GDB with Emacs

When developing GDB itself, you can use Emacs to debug GDB:

```elisp
(defun debug-gdb()
  (interactive)
  (let ((gdb-path "/path/to/your/built/gdb"))
    (gdb (concat "gdb --args " gdb-path " -q"))))
```

## Additional Resources

- [Official Emacs GDB Mode Documentation](https://www.gnu.org/software/emacs/manual/html_node/emacs/GDB-Graphical-Interface.html)
- [Debugging with Emacs](https://www.gnu.org/software/emacs/manual/html_node/emacs/Debuggers.html)