;;; gdb-tutorial-artifacts.el --- GDB Tutorial Workshop Support -*- lexical-binding: t; -*-

;; Copyright (C) 2025 DSP Research Lab

;; Author: DSP Research Lab
;; Version: 1.0.0
;; Package-Requires: ((emacs "27.1"))
;; Keywords: tools, debugging, gdb, tutorial
;; URL: https://github.com/jwalsh/gdb-tutorial-artifacts

;;; Commentary:

;; This package provides comprehensive support for GDB tutorial workshops,
;; including demo creation, interactive debugging sessions, and educational
;; materials management.

;;; Code:

(require 'gud)
(require 'compile)
(require 'project)
(require 'org)
(require 'cl-lib)  ; For advanced list operations

(eval-when-compile
  (require 'subr-x))  ; For string manipulation functions

(defgroup gdb-tutorial nil
  "GDB tutorial workshop support."
  :group 'tools
  :prefix "gdb-tutorial-")

(defcustom gdb-tutorial-artifacts-dir
  (expand-file-name "artifacts" default-directory)
  "Directory for storing tutorial artifacts."
  :type 'directory
  :group 'gdb-tutorial)

(defcustom gdb-tutorial-demo-dir
  (expand-file-name "demos" default-directory)
  "Directory for storing demo sessions."
  :type 'directory
  :group 'gdb-tutorial)

(defcustom gdb-tutorial-examples
  '(("buffer-overflow" . "examples/buffer_overflow.c")
    ("segfault" . "examples/segfault.c")
    ("memory-leak" . "examples/memory_leak.c")
    ("race-condition" . "examples/race_condition.c")
    ("stack-corruption" . "examples/stack_corruption.c"))
  "Alist of tutorial example names and their file paths."
  :type '(alist :key-type string :value-type string)
  :group 'gdb-tutorial)

(defvar gdb-tutorial-demo-recording nil
  "Non-nil when recording a demo session.")

(defvar gdb-tutorial-demo-buffer nil
  "Buffer for recording demo sessions.")

(defvar gdb-tutorial-breakpoint-history '()
  "History of breakpoints set during tutorial.")

(defvar gdb-tutorial-session-state nil
  "Current debugging session state with metadata.")

(defvar gdb-tutorial-performance-markers '()
  "Performance measurement markers for profiling.")

(defvar gdb-tutorial-error-log '()
  "Log of errors encountered during tutorial sessions.")

;;; Utility Functions

(defun gdb-tutorial--ensure-directory (dir)
  "Ensure directory DIR exists, creating if necessary.

Signals an error if DIR cannot be created or accessed."
  (condition-case err
      (progn
        (unless (file-exists-p dir)
          (make-directory dir t))
        (unless (file-writable-p dir)
          (error "Directory not writable: %s" dir))
        dir)
    (error
     (push (list 'directory-error (current-time) (error-message-string err))
           gdb-tutorial-error-log)
     (signal (car err) (cdr err)))))

(defun gdb-tutorial--validate-binary (binary-path)
  "Validate that BINARY-PATH exists and is executable.

Returns the validated path or signals an error."
  (unless (and binary-path (file-exists-p binary-path))
    (error "Binary not found: %s" binary-path))
  (unless (file-executable-p binary-path)
    (error "Binary not executable: %s" binary-path))
  binary-path)

(defun gdb-tutorial--log-performance (marker)
  "Log performance MARKER with timestamp."
  (push (cons marker (float-time)) gdb-tutorial-performance-markers))

;;; Demo Recording Functions

(defun gdb-tutorial-start-demo (name)
  "Start recording a GDB demo session with NAME.

Validates input and ensures proper environment setup before starting.
Signals an error if demo recording cannot be started."
  (interactive "sDemo name: ")
  (when (string-empty-p (string-trim name))
    (error "Demo name cannot be empty"))
  (when gdb-tutorial-demo-recording
    (error "Demo already recording. Stop current demo first"))
  
  (condition-case err
      (let* ((sanitized-name (replace-regexp-in-string "[^a-zA-Z0-9-_]" "_" name))
             (demo-file (expand-file-name
                        (format "%s-%s.org" sanitized-name 
                               (format-time-string "%Y%m%d-%H%M%S"))
                        (gdb-tutorial--ensure-directory gdb-tutorial-demo-dir))))
        (gdb-tutorial--log-performance 'demo-start)
        (setq gdb-tutorial-demo-buffer (find-file-noselect demo-file))
        (setq gdb-tutorial-demo-recording t)
        (setq gdb-tutorial-session-state
              (list :name sanitized-name
                    :start-time (current-time)
                    :commands-count 0))
        (with-current-buffer gdb-tutorial-demo-buffer
          (org-mode)
          (insert (format "#+TITLE: GDB Tutorial Demo - %s\n" name))
          (insert (format "#+DATE: %s\n" (format-time-string "%Y-%m-%d %H:%M")))
          (insert (format "#+AUTHOR: %s\n" (user-full-name)))
          (insert "#+OPTIONS: toc:t num:t\n")
          (insert "#+PROPERTY: header-args:gdb :session *gud*\n\n")
          (insert "* Demo Session\n\n")
          (insert "** Environment\n\n")
          (insert (format "- Emacs Version: %s\n" emacs-version))
          (insert (format "- System: %s\n" system-configuration))
          (insert "\n"))
        (message "Started recording demo: %s" sanitized-name))
    (error
     (setq gdb-tutorial-demo-recording nil
           gdb-tutorial-demo-buffer nil
           gdb-tutorial-session-state nil)
     (push (list 'demo-start-error (current-time) (error-message-string err))
           gdb-tutorial-error-log)
     (signal (car err) (cdr err)))))

(defun gdb-tutorial-stop-demo ()
  "Stop recording the current demo session."
  (interactive)
  (when gdb-tutorial-demo-recording
    (setq gdb-tutorial-demo-recording nil)
    (when gdb-tutorial-demo-buffer
      (with-current-buffer gdb-tutorial-demo-buffer
        (save-buffer))
      (message "Demo recording saved to %s" (buffer-file-name gdb-tutorial-demo-buffer)))
    (setq gdb-tutorial-demo-buffer nil)))

(defun gdb-tutorial-record-command (command output)
  "Record a GDB COMMAND and its OUTPUT to the demo buffer."
  (when (and gdb-tutorial-demo-recording gdb-tutorial-demo-buffer)
    (with-current-buffer gdb-tutorial-demo-buffer
      (goto-char (point-max))
      (insert (format "** Command: %s\n\n" command))
      (insert "#+BEGIN_SRC gdb\n")
      (insert command "\n")
      (insert "#+END_SRC\n\n")
      (when output
        (insert "*** Output:\n\n")
        (insert "#+BEGIN_EXAMPLE\n")
        (insert output "\n")
        (insert "#+END_EXAMPLE\n\n")))))

;;; Workshop Setup Functions

(defun gdb-tutorial-setup-workshop ()
  "Set up the workshop environment."
  (interactive)
  (let ((dirs '("artifacts" "demos" "examples" "solutions")))
    (dolist (dir dirs)
      (let ((path (expand-file-name dir default-directory)))
        (unless (file-exists-p path)
          (make-directory path t)
          (message "Created directory: %s" path)))))
  (gdb-tutorial-compile-examples)
  (message "Workshop environment setup complete"))

(defun gdb-tutorial-compile-examples (&optional force)
  "Compile all tutorial examples with debug symbols.

If FORCE is non-nil, recompile even if output is newer than source.
Uses multiple compiler configurations for different debugging scenarios."
  (interactive "P")
  (gdb-tutorial--ensure-directory gdb-tutorial-artifacts-dir)
  (gdb-tutorial--log-performance 'compile-start)
  
  (let ((compile-configs
         '(("debug" . "-g -O0 -fno-stack-protector -fno-omit-frame-pointer")
           ("asan" . "-g -O1 -fsanitize=address -fno-omit-frame-pointer")
           ("ubsan" . "-g -O1 -fsanitize=undefined")
           ("msan" . "-g -O1 -fsanitize=memory"))))
    
    (dolist (example gdb-tutorial-examples)
      (let* ((name (car example))
             (source (expand-file-name (cdr example)))
             (base-output (expand-file-name name gdb-tutorial-artifacts-dir)))
        
        (unless (file-exists-p source)
          (warn "Source file not found: %s" source)
          (next))
        
        (dolist (config compile-configs)
          (let* ((config-name (car config))
                 (flags (cdr config))
                 (output (format "%s_%s" base-output config-name))
                 (should-compile (or force
                                   (not (file-exists-p output))
                                   (file-newer-than-file-p source output))))
            
            (when should-compile
              (let ((compile-command 
                     (format "gcc %s -o %s %s" flags output source)))
                (message "Compiling %s (%s)..." name config-name)
                (compile compile-command)))))
        
        (message "Compiled variants for %s" name)))
    
    (gdb-tutorial--log-performance 'compile-end)
    (message "Compilation complete. Use gdb-tutorial-show-performance for timing details.")))

;;; Interactive Tutorial Functions

(defun gdb-tutorial-start-example (example-name &optional variant)
  "Start debugging EXAMPLE-NAME from the tutorial examples.

VARIANT can be 'debug', 'asan', 'ubsan', or 'msan' to select
specific compiled version. Defaults to 'debug'."
  (interactive
   (let* ((example (completing-read "Select example: "
                                   (mapcar #'car gdb-tutorial-examples)))
          (variants '("debug" "asan" "ubsan" "msan"))
          (variant (completing-read "Select variant: " variants nil t "debug")))
     (list example variant)))
  
  (setq variant (or variant "debug"))
  (let* ((binary-name (format "%s_%s" example-name variant))
         (binary-path (expand-file-name binary-name gdb-tutorial-artifacts-dir))
         (source-file (cdr (assoc example-name gdb-tutorial-examples))))
    
    (gdb-tutorial--validate-binary binary-path)
    (gdb-tutorial--log-performance 'debug-session-start)
    
    ;; Set up environment based on variant
    (pcase variant
      ("asan" 
       (setenv "ASAN_OPTIONS" "abort_on_error=1:print_stats=1"))
      ("msan"
       (setenv "MSAN_OPTIONS" "abort_on_error=1:print_stats=1"))
      ("ubsan"
       (setenv "UBSAN_OPTIONS" "abort_on_error=1:print_summary=1")))
    
    ;; Start GDB with enhanced configuration
    (let ((gdb-command (format "gdb -i=mi --args %s" binary-path)))
      (gdb gdb-command)
      
      ;; Auto-load source file for context
      (when (and source-file (file-exists-p source-file))
        (find-file-other-window source-file))
      
      ;; Record session start
      (when gdb-tutorial-demo-recording
        (plist-put gdb-tutorial-session-state :commands-count
                   (1+ (or (plist-get gdb-tutorial-session-state :commands-count) 0)))
        (gdb-tutorial-record-command
         (format "gdb %s (%s variant)" example-name variant)
         (format "Starting GDB session with %s binary" variant)))
      
      (message "Started debugging %s (%s variant)" example-name variant))))

(defun gdb-tutorial-set-smart-breakpoint ()
  "Set a breakpoint with annotation for tutorial purposes."
  (interactive)
  (let* ((line (line-number-at-pos))
         (file (buffer-file-name))
         (reason (read-string "Breakpoint reason: ")))
    (gud-break nil)
    (push (list file line reason) gdb-tutorial-breakpoint-history)
    (when gdb-tutorial-demo-recording
      (gdb-tutorial-record-command
       (format "break %s:%d" (file-name-nondirectory file) line)
       (format "Breakpoint set: %s" reason)))))

(defun gdb-tutorial-explain-current-frame ()
  "Provide detailed analysis of current stack frame with DSP analogies.

Uses signal processing concepts to explain debugging information."
  (interactive)
  (let* ((buffer-name (buffer-name))
         (frame-info (gdb-tutorial--get-frame-info))
         (explanation
          (cond
           ((string-match "segfault" buffer-name)
            (concat "SIGNAL CORRUPTION DETECTED: Like noise in a digital signal, "
                   "a segmentation fault indicates memory corruption. "
                   "Use 'info registers' and 'x/20x $rsp' to examine the signal path. "
                   "Check for null pointer dereferences and array bounds violations."))
           ((string-match "overflow" buffer-name)
            (concat "BUFFER OVERFLOW - SIGNAL CLIPPING: Similar to audio clipping, "
                   "buffer overflow occurs when input exceeds capacity. "
                   "Examine stack with 'x/40x $rsp-40' to see memory corruption pattern. "
                   "Look for return address modification and canary values."))
           ((string-match "leak" buffer-name)
            (concat "MEMORY LEAK - DC OFFSET: Like DC bias in analog circuits, "
                   "memory leaks represent persistent resource consumption. "
                   "Use 'info proc mappings' and consider running with AddressSanitizer. "
                   "Monitor heap growth patterns."))
           ((string-match "race" buffer-name)
            (concat "RACE CONDITION - PHASE INTERFERENCE: Multiple signals (threads) "
                   "interfering with each other. Use 'info threads' and 'thread apply all bt' "
                   "to analyze concurrent execution paths. Consider mutex synchronization."))
           (t (concat "GENERAL DEBUGGING - SIGNAL ANALYSIS: Treat program state as a signal. "
                     "Sample local variables with 'info locals', analyze frequency (call patterns) "
                     "with 'backtrace', and use 'watch' for real-time monitoring.")))))
    
    (message "%s" explanation)
    
    ;; Enhanced logging for demo
    (when gdb-tutorial-demo-recording
      (gdb-tutorial-record-command 
       "info frame" 
       (concat explanation "\n\nFrame Analysis:\n" 
              (or frame-info "No frame information available"))))
    
    ;; Display in dedicated buffer for reference
    (with-output-to-temp-buffer "*Frame Analysis*"
      (princ "DSP-Inspired Frame Analysis\n")
      (princ "==========================\n\n")
      (princ explanation)
      (princ "\n\nSuggested Commands:\n")
      (princ "- info locals     : Sample current variables\n")
      (princ "- info registers  : Check signal state\n")
      (princ "- x/20x $rsp     : Memory dump (signal buffer)\n")
      (princ "- backtrace      : Call chain analysis\n")
      (princ "- disassemble    : Low-level signal inspection\n"))))

(defun gdb-tutorial--get-frame-info ()
  "Extract current frame information for analysis."
  (condition-case nil
      (with-temp-buffer
        (shell-command "echo 'info frame' | gdb --batch --ex 'attach' 2>/dev/null" t)
        (buffer-string))
    (error "Frame information not available")))

;;; Presentation Mode

(defun gdb-tutorial-presentation-mode ()
  "Enable presentation mode for workshops."
  (interactive)
  (set-face-attribute 'default nil :height 140)
  (global-hl-line-mode 1)
  (setq truncate-lines nil)
  (setq word-wrap t)
  (message "Presentation mode enabled"))

(defun gdb-tutorial-normal-mode ()
  "Disable presentation mode."
  (interactive)
  (set-face-attribute 'default nil :height 100)
  (global-hl-line-mode -1)
  (message "Presentation mode disabled"))

;;; Snippet Generation

(defun gdb-tutorial-generate-snippet (type)
  "Generate a code snippet of TYPE for tutorial purposes."
  (interactive
   (list (completing-read "Snippet type: "
                          '("buffer-overflow" "null-pointer" "off-by-one"
                            "use-after-free" "double-free" "uninitialized"))))
  (let ((snippet
         (pcase type
           ("buffer-overflow"
            "#include <stdio.h>\n#include <string.h>\n\nint main() {\n    char buffer[10];\n    strcpy(buffer, \"This string is too long!\");\n    printf(\"%s\\n\", buffer);\n    return 0;\n}\n")
           ("null-pointer"
            "#include <stdio.h>\n\nint main() {\n    int *ptr = NULL;\n    *ptr = 42;  // Segmentation fault\n    return 0;\n}\n")
           ("off-by-one"
            "#include <stdio.h>\n\nint main() {\n    int arr[5] = {1, 2, 3, 4, 5};\n    for (int i = 0; i <= 5; i++) {  // Off-by-one\n        printf(\"%d\\n\", arr[i]);\n    }\n    return 0;\n}\n")
           ("use-after-free"
            "#include <stdio.h>\n#include <stdlib.h>\n\nint main() {\n    int *ptr = malloc(sizeof(int));\n    *ptr = 42;\n    free(ptr);\n    *ptr = 100;  // Use after free\n    return 0;\n}\n")
           ("double-free"
            "#include <stdio.h>\n#include <stdlib.h>\n\nint main() {\n    int *ptr = malloc(sizeof(int));\n    free(ptr);\n    free(ptr);  // Double free\n    return 0;\n}\n")
           ("uninitialized"
            "#include <stdio.h>\n\nint main() {\n    int x;\n    if (x > 0) {  // Using uninitialized variable\n        printf(\"Positive\\n\");\n    }\n    return 0;\n}\n"))))
    (let ((file (expand-file-name
                 (format "%s.c" type)
                 (expand-file-name "examples" default-directory))))
      (with-temp-file file
        (insert snippet))
      (find-file file)
      (message "Generated snippet: %s" file))))

;;; GDB Command Helpers

(defun gdb-tutorial-common-commands ()
  "Display common GDB commands for tutorial reference."
  (interactive)
  (let ((commands
         '(("run" . "Start program execution")
           ("break <location>" . "Set breakpoint")
           ("continue" . "Continue execution")
           ("next" . "Step over")
           ("step" . "Step into")
           ("finish" . "Step out")
           ("print <var>" . "Print variable value")
           ("info locals" . "Show local variables")
           ("backtrace" . "Show call stack")
           ("frame <n>" . "Select stack frame")
           ("watch <var>" . "Set watchpoint")
           ("display <var>" . "Auto-display variable")
           ("x/<n><f><u> <addr>" . "Examine memory")
           ("disassemble" . "Show assembly")
           ("info registers" . "Show registers"))))
    (with-output-to-temp-buffer "*GDB Commands*"
      (princ "Common GDB Commands for Tutorial\n")
      (princ "=================================\n\n")
      (dolist (cmd commands)
        (princ (format "%-20s : %s\n" (car cmd) (cdr cmd)))))))

;;; Memory Visualization

(defun gdb-tutorial-visualize-stack (&optional detailed)
  "Create enhanced visual representation of the current stack.

If DETAILED is non-nil, includes memory addresses and hex dumps.
Uses signal processing metaphors for explanation."
  (interactive "P")
  (let ((buffer (get-buffer-create "*Stack Visualization*"))
        (stack-info (when detailed (gdb-tutorial--get-stack-info))))
    (with-current-buffer buffer
      (erase-buffer)
      (insert "Stack Frame Visualization - Signal Processing View\n")
      (insert "================================================\n\n")
      
      (insert "STACK AS SIGNAL BUFFER (Memory Layout)\n")
      (insert "High Address (Signal End)\n")
      (insert "┌─────────────────────┐\n")
      (insert "│  Return Address     │ <- Signal Continuation Point\n")
      (insert "├─────────────────────┤\n")
      (insert "│  Saved Frame Ptr    │ <- Reference Signal Level\n")
      (insert "├─────────────────────┤\n")
      (insert "│  Local Variables    │ <- Primary Signal Data\n")
      (insert "│       ...           │\n")
      (insert "├─────────────────────┤\n")
      (insert "│  Function Params    │ <- Input Signal Parameters\n")
      (insert "├─────────────────────┤\n")
      (insert "│  Previous Frame     │ <- Previous Sample\n")
      (insert "└─────────────────────┘\n")
      (insert "Low Address (Signal Start)\n\n")
      
      ;; DSP-inspired analysis
      (insert "SIGNAL ANALYSIS COMMANDS:\n")
      (insert "========================\n")
      (insert "Sampling:     info locals          (current signal state)\n")
      (insert "Frequency:    backtrace           (call pattern analysis)\n")
      (insert "Spectral:     disassemble        (low-level components)\n")
      (insert "Buffer Dump:  x/40x $rsp         (memory signal inspection)\n")
      (insert "Watch Point:  watch variable     (signal monitoring)\n")
      (insert "Step Through: next/step          (sample-by-sample analysis)\n\n")
      
      (when detailed
        (insert "DETAILED MEMORY ANALYSIS:\n")
        (insert "========================\n")
        (if stack-info
            (insert stack-info)
          (insert "Run from GDB session for live memory analysis\n"))
        (insert "\n"))
      
      ;; Add interactive controls
      (insert "INTERACTIVE CONTROLS:\n")
      (insert "====================\n")
      (insert "Press 'r' to refresh | 'q' to quit | 'd' for detailed view\n")
      
      ;; Set up local keymap
      (let ((map (make-sparse-keymap)))
        (define-key map (kbd "r") (lambda () (interactive) (gdb-tutorial-visualize-stack detailed)))
        (define-key map (kbd "d") (lambda () (interactive) (gdb-tutorial-visualize-stack t)))
        (define-key map (kbd "q") 'quit-window)
        (use-local-map map))
      
      (goto-char (point-min)))
    (display-buffer buffer)))

(defun gdb-tutorial--get-stack-info ()
  "Get detailed stack information for visualization."
  (condition-case nil
      (with-temp-buffer
        (shell-command "echo -e 'info frame\ninfo locals\nx/20x $rsp' | gdb --batch 2>/dev/null" t)
        (buffer-string))
    (error "Stack information not available - run from active GDB session")))

;;; Performance Profiling and Analysis

(defun gdb-tutorial-show-performance ()
  "Display performance analysis of tutorial session."
  (interactive)
  (with-output-to-temp-buffer "*Performance Analysis*"
    (princ "GDB Tutorial Performance Profile\n")
    (princ "===============================\n\n")
    
    (if gdb-tutorial-performance-markers
        (let ((sorted-markers (sort (copy-sequence gdb-tutorial-performance-markers)
                                   (lambda (a b) (< (cdr a) (cdr b))))))
          (princ "Timeline:\n")
          (dolist (marker sorted-markers)
            (princ (format "%-20s : %.3f seconds\n" 
                          (car marker)
                          (- (cdr marker) 
                            (cdr (car sorted-markers)))))))
      (princ "No performance data available\n"))))

(defun gdb-tutorial-profile-command (command)
  "Execute COMMAND with performance profiling."
  (let ((start-time (float-time))
        result)
    (condition-case err
        (setq result (call-interactively command))
      (error 
       (push (list 'command-error (current-time) command (error-message-string err))
             gdb-tutorial-error-log)
       (signal (car err) (cdr err))))
    (let ((duration (- (float-time) start-time)))
      (push (cons (format "command-%s" command) (float-time)) 
            gdb-tutorial-performance-markers)
      (when (> duration 1.0)
        (message "Slow command detected: %s took %.2f seconds" command duration)))
    result))

;;; Advanced Debugging Integration

(defcustom gdb-tutorial-valgrind-command
  "valgrind --tool=memcheck --leak-check=full --show-leak-kinds=all"
  "Default valgrind command for memory analysis."
  :type 'string
  :group 'gdb-tutorial)

(defcustom gdb-tutorial-perf-command
  "perf record -g"
  "Default perf command for performance profiling."
  :type 'string
  :group 'gdb-tutorial)

(defun gdb-tutorial-run-with-valgrind (example-name)
  "Run EXAMPLE-NAME under valgrind for memory analysis."
  (interactive 
   (list (completing-read "Select example for valgrind: "
                         (mapcar #'car gdb-tutorial-examples))))
  (let* ((binary (expand-file-name (format "%s_debug" example-name)
                                  gdb-tutorial-artifacts-dir))
         (output-file (expand-file-name 
                      (format "%s-valgrind.log" example-name)
                      gdb-tutorial-artifacts-dir))
         (command (format "%s --log-file=%s %s"
                         gdb-tutorial-valgrind-command
                         output-file
                         binary)))
    (gdb-tutorial--validate-binary binary)
    (gdb-tutorial--log-performance 'valgrind-start)
    
    (compile command)
    
    (when gdb-tutorial-demo-recording
      (gdb-tutorial-record-command
       command
       (format "Running %s under valgrind - check %s for results" 
              example-name output-file)))
    
    (message "Valgrind analysis started. Results will be in %s" output-file)))

(defun gdb-tutorial-run-with-perf (example-name)
  "Run EXAMPLE-NAME under perf for performance analysis."
  (interactive
   (list (completing-read "Select example for perf: "
                         (mapcar #'car gdb-tutorial-examples))))
  (let* ((binary (expand-file-name (format "%s_debug" example-name)
                                  gdb-tutorial-artifacts-dir))
         (perf-data (format "perf-%s.data" example-name))
         (command (format "%s -o %s %s" 
                         gdb-tutorial-perf-command
                         perf-data
                         binary)))
    (gdb-tutorial--validate-binary binary)
    (gdb-tutorial--log-performance 'perf-start)
    
    (compile command)
    
    (when gdb-tutorial-demo-recording
      (gdb-tutorial-record-command
       command
       (format "Performance profiling %s - use 'perf report -i %s' to analyze"
              example-name perf-data)))
    
    (message "Performance profiling started. Use 'perf report -i %s' for analysis" perf-data)))

;;; Workshop Progress Tracking

(defvar gdb-tutorial-progress nil
  "Current workshop progress.")

(defun gdb-tutorial-track-progress (checkpoint)
  "Track workshop progress at CHECKPOINT."
  (push (cons checkpoint (current-time)) gdb-tutorial-progress)
  (message "Checkpoint reached: %s" checkpoint))

(defun gdb-tutorial-show-progress ()
  "Show workshop progress."
  (interactive)
  (with-output-to-temp-buffer "*Workshop Progress*"
    (princ "Workshop Progress\n")
    (princ "================\n\n")
    (dolist (item (reverse gdb-tutorial-progress))
      (princ (format "%s - %s\n"
                     (car item)
                     (format-time-string "%H:%M:%S" (cdr item)))))))

;;; Mode Definition

(define-minor-mode gdb-tutorial-mode
  "Minor mode for GDB tutorial workshops with DSP-inspired debugging."
  :lighter " GDB-DSP"
  :keymap (let ((map (make-sparse-keymap)))
            ;; Core demo functions
            (define-key map (kbd "C-c t s") 'gdb-tutorial-start-demo)
            (define-key map (kbd "C-c t e") 'gdb-tutorial-stop-demo)
            
            ;; Debugging sessions
            (define-key map (kbd "C-c t x") 'gdb-tutorial-start-example)
            (define-key map (kbd "C-c t b") 'gdb-tutorial-set-smart-breakpoint)
            (define-key map (kbd "C-c t f") 'gdb-tutorial-explain-current-frame)
            
            ;; Visualization and analysis
            (define-key map (kbd "C-c t v") 'gdb-tutorial-visualize-stack)
            (define-key map (kbd "C-c t V") (lambda () (interactive) 
                                             (gdb-tutorial-visualize-stack t)))
            
            ;; External tool integration
            (define-key map (kbd "C-c t m") 'gdb-tutorial-run-with-valgrind)
            (define-key map (kbd "C-c t r") 'gdb-tutorial-run-with-perf)
            
            ;; Information and reference
            (define-key map (kbd "C-c t c") 'gdb-tutorial-common-commands)
            (define-key map (kbd "C-c t h") 'gdb-tutorial-dsp-help)
            
            ;; Performance and progress
            (define-key map (kbd "C-c t P") 'gdb-tutorial-show-progress)
            (define-key map (kbd "C-c t T") 'gdb-tutorial-show-performance)
            (define-key map (kbd "C-c t E") 'gdb-tutorial-show-errors)
            
            ;; Presentation and utilities
            (define-key map (kbd "C-c t p") 'gdb-tutorial-presentation-mode)
            (define-key map (kbd "C-c t n") 'gdb-tutorial-normal-mode)
            (define-key map (kbd "C-c t g") 'gdb-tutorial-generate-snippet)
            (define-key map (kbd "C-c t C") 'gdb-tutorial-compile-examples)
            
            map)
  
  ;; Mode initialization
  (when gdb-tutorial-mode
    (message "GDB Tutorial DSP mode enabled. Press C-c t h for DSP debugging help")))

;;; DSP-Inspired Help System

(defun gdb-tutorial-dsp-help ()
  "Show DSP-inspired debugging concepts and commands."
  (interactive)
  (with-output-to-temp-buffer "*GDB DSP Help*"
    (princ "GDB Tutorial - Signal Processing Approach to Debugging\n")
    (princ "=====================================================\n\n")
    
    (princ "SIGNAL PROCESSING CONCEPTS IN DEBUGGING:\n")
    (princ "========================================\n")
    (princ "• Program State as Signal: Variables change over time\n")
    (princ "• Sampling: Breakpoints capture signal at specific points\n")
    (princ "• Filtering: Conditional breakpoints filter noise\n")
    (princ "• Frequency Analysis: Call patterns and loops\n")
    (princ "• Noise: Uninitialized data, race conditions\n")
    (princ "• Distortion: Buffer overflows, memory corruption\n")
    (princ "• Signal Chain: Function call stack\n\n")
    
    (princ "KEY BINDINGS:\n")
    (princ "=============\n")
    (princ "C-c t s  - Start demo recording\n")
    (princ "C-c t x  - Start debugging example\n")
    (princ "C-c t f  - Analyze current frame (DSP perspective)\n")
    (princ "C-c t v  - Visualize stack (signal buffer)\n")
    (princ "C-c t V  - Detailed stack visualization\n")
    (princ "C-c t m  - Run with Valgrind (memory signal analysis)\n")
    (princ "C-c t r  - Run with Perf (performance profiling)\n")
    (princ "C-c t T  - Show performance timeline\n")
    (princ "C-c t E  - Show error log\n\n")
    
    (princ "DEBUGGING AS SIGNAL ANALYSIS:\n")
    (princ "============================\n")
    (princ "1. Capture: Set breakpoints to sample program state\n")
    (princ "2. Analyze: Examine variables like signal amplitudes\n")
    (princ "3. Filter: Use conditional breakpoints for specific conditions\n")
    (princ "4. Transform: Step through code to see state transitions\n")
    (princ "5. Correlate: Compare expected vs actual values\n")
    (princ "6. Identify: Find noise sources (bugs) in the signal\n\n")))

(defun gdb-tutorial-show-errors ()
  "Display error log for troubleshooting."
  (interactive)
  (with-output-to-temp-buffer "*GDB Tutorial Errors*"
    (princ "GDB Tutorial Error Log\n")
    (princ "====================\n\n")
    
    (if gdb-tutorial-error-log
        (dolist (error (reverse gdb-tutorial-error-log))
          (princ (format "[%s] %s: %s\n"
                        (format-time-string "%H:%M:%S" (nth 1 error))
                        (nth 0 error)
                        (nth 2 error))))
      (princ "No errors recorded in this session.\n"))))

;;; Advanced Features and Integrations

(defun gdb-tutorial-export-session-report ()
  "Export comprehensive session report with performance data."
  (interactive)
  (let* ((timestamp (format-time-string "%Y%m%d-%H%M%S"))
         (report-file (expand-file-name 
                      (format "session-report-%s.org" timestamp)
                      gdb-tutorial-demo-dir)))
    (with-temp-file report-file
      (insert "#+TITLE: GDB Tutorial Session Report\n")
      (insert (format "#+DATE: %s\n" (format-time-string "%Y-%m-%d %H:%M")))  
      (insert "#+OPTIONS: toc:t\n\n")
      
      (insert "* Session Overview\n\n")
      (when gdb-tutorial-session-state
        (insert (format "- Session Name: %s\n" 
                       (plist-get gdb-tutorial-session-state :name)))
        (insert (format "- Commands Executed: %d\n"
                       (plist-get gdb-tutorial-session-state :commands-count)))
        (insert (format "- Start Time: %s\n"
                       (format-time-string "%H:%M:%S" 
                        (plist-get gdb-tutorial-session-state :start-time)))))
      
      (insert "\n* Performance Analysis\n\n")
      (if gdb-tutorial-performance-markers
          (dolist (marker gdb-tutorial-performance-markers)
            (insert (format "- %s: %.3f seconds\n" (car marker) (cdr marker))))
        (insert "No performance data recorded.\n"))
      
      (insert "\n* Error Log\n\n")
      (if gdb-tutorial-error-log
          (dolist (error gdb-tutorial-error-log)
            (insert (format "- [%s] %s: %s\n"
                           (format-time-string "%H:%M:%S" (nth 1 error))
                           (nth 0 error) (nth 2 error))))
        (insert "No errors recorded.\n")))
    
    (message "Session report exported to %s" report-file)
    (find-file report-file)))

;; Auto-setup hook
(defun gdb-tutorial-auto-setup ()
  "Automatically set up tutorial environment when mode is enabled."
  (when (and gdb-tutorial-mode
             (y-or-n-p "Set up GDB tutorial environment?"))
    (gdb-tutorial-setup-workshop)))

(add-hook 'gdb-tutorial-mode-hook 'gdb-tutorial-auto-setup)

(provide 'gdb-tutorial-artifacts)
;;; gdb-tutorial-artifacts.el ends here