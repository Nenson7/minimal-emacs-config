;;; init.el --- Emacs configuration entrypoint -*- lexical-binding: t; -*-
;;
;; Single-file config. Sections are marked with ── headers.
;; Order matters: custom.el → packages → modules (all inlined below) → keys.

;; ─────────────────────────────────────────────────────────────────────────────
;;; SECTION 0 — Startup / environment
;; ─────────────────────────────────────────────────────────────────────────────
(setq inhibit-startup-screen t)
(setq initial-scratch-message nil)
(setq default-directory "~/probe/")
(setq initial-buffer-choice "~/probe/")

;; Load custom.el FIRST so explicit config below always wins
(setq custom-file (expand-file-name "custom.el" user-emacs-directory))
(when (file-exists-p custom-file)
  (load custom-file))

;; Quiet noise
(setq make-backup-files nil)
(setq warning-minimum-level :error)
(setq byte-compile-warnings '(not lexical))
(setq native-comp-async-report-warnings-errors 'silent)
(setq ring-bell-function 'ignore)
(setq scroll-margin 4)
(setq-default truncate-lines t)
(setq-default indent-tabs-mode nil)
(setq-default tab-width 4)
(setq-default standard-indent 4)

;; ─────────────────────────────────────────────────────────────────────────────
;;; SECTION 1 — Package manager + use-package bootstrap
;; ─────────────────────────────────────────────────────────────────────────────
(require 'package)
(add-to-list 'package-archives '("melpa" . "https://melpa.org/packages/") t)
;; Also pull from GNU ELPA / NonGNU in case
(add-to-list 'package-archives '("gnu" . "https://elpa.gnu.org/packages/") t)
(add-to-list 'package-archives '("nongnu" . "https://elpa.nongnu.org/nongnu/") t)
(package-initialize)

;; Auto-install use-package if missing (works on a fresh machine)
(unless (package-installed-p 'use-package)
  (package-refresh-contents)
  (package-install 'use-package))
(require 'use-package)
(setq use-package-always-ensure t)   ; default :ensure t for all blocks
(setq use-package-expand-minimally t)
(setq use-package-compute-statistics t)

;; ─────────────────────────────────────────────────────────────────────────────
;;; SECTION 2 — UI / theme / chrome
;; ─────────────────────────────────────────────────────────────────────────────
(menu-bar-mode -1)
(tool-bar-mode -1)
(scroll-bar-mode -1)
(global-display-line-numbers-mode 1)
(setq display-line-numbers-type 'relative)

;; Font — change :height to taste (200 ≈ 20pt on JetBrains Mono)
(set-face-attribute 'default nil
                    :font "JetBrains Mono"
                    :height 200)

(use-package gruber-darker-theme
  :config (load-theme 'gruber-darker t))

;; Indent guides
(use-package indent-bars
  :hook (prog-mode . indent-bars-mode)
  :custom
  (indent-bars-prefer-character t)
  (indent-bars-starting-column 0)
  (indent-bars-no-stipple-char ?│))

;; Compilation buffer: bottom split, reuse window
;; FIX: removed `(dedicated . t)` — it causes "window is dedicated" errors
;;      when you try to switch away. Use no-delete-other-windows instead.
(add-to-list 'display-buffer-alist
             '("\\*compilation\\*"
               (display-buffer-reuse-window display-buffer-at-bottom)
               (window-height . 0.25)
               (no-delete-other-windows . t)))

(require 'ansi-color)
(add-hook 'compilation-filter-hook 'ansi-color-compilation-filter)
(add-hook 'compilation-mode-hook
          (lambda ()
            (setq-local truncate-lines t)
            (face-remap-add-relative 'default
                                     :background (face-background 'default nil t)
                                     :foreground (face-foreground 'default nil t))))
(setq compilation-scroll-output 'first-error)
(setq compilation-skip-threshold 2)   ; 2 = skip warnings, jump to real errors

;; ─────────────────────────────────────────────────────────────────────────────
;;; SECTION 3 — Editing behavior
;; ─────────────────────────────────────────────────────────────────────────────
(electric-pair-mode 1)
(show-paren-mode 1)
(delete-selection-mode 1)
(recentf-mode 1)
(setq recentf-max-saved-items 100)
(global-set-key (kbd "C-c r") 'recentf-open-files)

;; Move line up/down (no external deps)
(defun move-text-up ()
  "Move current line up one line."
  (interactive)
  (transpose-lines 1)
  (forward-line -2))

(defun move-text-down ()
  "Move current line down one line."
  (interactive)
  (forward-line 1)
  (transpose-lines 1)
  (forward-line -1))

;; Format current buffer: clang-format / zig fmt / gofmt / eglot / indent fallback
(defun my/format-buffer ()
  "Format current buffer using clang-format, zig fmt, gofmt, eglot, or indentation."
  (interactive)
  (let ((line (line-number-at-pos))
        (col  (current-column)))
    (cond
     ((and (derived-mode-p 'c-mode 'c-ts-mode 'c++-mode 'c++-ts-mode)
           (executable-find "clang-format"))
      (call-process-region (point-min) (point-max) "clang-format" t t nil))
     ((and (derived-mode-p 'zig-mode 'zig-ts-mode)
           (executable-find "zig"))
      (call-process-region (point-min) (point-max) "zig" t t nil "fmt" "--stdin"))
     ((and (derived-mode-p 'go-mode 'go-ts-mode)
           (executable-find "gofmt"))
      (call-process-region (point-min) (point-max) "gofmt" t t nil))
     ((and (fboundp 'eglot-managed-p) (eglot-managed-p))
      (eglot-format-buffer))
     (t
      (indent-region (point-min) (point-max))))
    (goto-char (point-min))
    (forward-line (1- line))
    (move-to-column col)))

;; ─────────────────────────────────────────────────────────────────────────────
;;; SECTION 4 — Completion: dabbrev, vertico, orderless, corfu, cape, consult
;; ─────────────────────────────────────────────────────────────────────────────
;; Preserve identifier casing like clayMemorySize
(setq dabbrev-case-fold-search nil)
(setq dabbrev-case-replace nil)
(setq completion-ignore-case t)
(setq read-buffer-completion-ignore-case t)
(setq read-file-name-completion-ignore-case t)

;; --- Vertico: vertical minibuffer ---
(use-package vertico
  :init (vertico-mode 1)
  :custom (vertico-cycle t))

;; --- Orderless: fzf-style space-separated matching ---
(use-package orderless
  :custom
  (completion-styles '(orderless basic))
  (completion-category-overrides '((file (styles basic partial-completion)))))

;; --- Consult: buffer/file/grep/line switchers (Telescope equivalents) ---
(use-package consult
  :bind
  (("C-x b"   . consult-buffer)          ; buffers + recent files in one list
   ("C-x p b" . consult-project-buffer)  ; only buffers/files in current project
   ("M-g g"   . consult-goto-line)       ; jump to line w/ live preview
   ("M-s r"   . consult-ripgrep)         ; live grep (needs `rg` on PATH)
   ("M-s f"   . consult-find)            ; find file (needs `find`)
   ("M-s l"   . consult-line)            ; search current buffer (Telescope current_buffer_fuzzy_find)
   ("C-c i"   . consult-imenu)           ; jump to symbol in buffer
   ("C-c o"   . consult-outline)         ; jump to heading
   ("C-c g"   . consult-git-grep))       ; grep in git repo
  :custom
  (consult-narrow-key "<")               ; narrow with <
  (xref-show-xrefs-function #'consult-xref)
  (xref-show-definitions-function #'consult-xref))

;; --- Corfu: in-buffer completion popup ---
(use-package corfu
  :custom
  (corfu-auto t)
  (corfu-auto-delay 0.05)
  (corfu-auto-prefix 2)
  (corfu-cycle t)
  :init (global-corfu-mode 1)
  :config
  ;; Avoid automatic popup inside strings and comments
  (add-hook 'corfu-mode-hook
            (lambda ()
              (setq-local corfu-auto-predicate
                          (lambda ()
                            (not (nth 8 (syntax-ppss))))))))

;; --- Cape: extra CAPF backends (file paths, dabbrev) ---
(use-package cape
  :init
  (add-to-list 'completion-at-point-functions #'cape-file)
  (add-to-list 'completion-at-point-functions #'cape-dabbrev))

;; ─────────────────────────────────────────────────────────────────────────────
;;; SECTION 5 — Languages: tree-sitter, zig, C, Go, HTML, eglot
;; ─────────────────────────────────────────────────────────────────────────────
;; Push syntax highlighting to maximum
(customize-set-variable 'treesit-font-lock-level 4)
(setq font-lock-maximum-decoration t)

;; Tree-sitter grammar sources (run M-x my/install-treesit-grammars once)
(setq treesit-language-source-alist
      '((c    "https://github.com/tree-sitter/tree-sitter-c")
        (go   "https://github.com/tree-sitter/tree-sitter-go")
        (gomod "https://github.com/camdencheek/tree-sitter-go-mod")
        (html "https://github.com/tree-sitter/tree-sitter-html")))

(defun my/install-treesit-grammars ()
  "Install any missing tree-sitter grammars from `treesit-language-source-alist'."
  (interactive)
  (dolist (grammar treesit-language-source-alist)
    (let ((lang (car grammar)))
      (unless (treesit-language-available-p lang)
        (treesit-install-language-grammar lang)))))

;; --- Zig ---
(use-package zig-mode
  :mode ("\\.zig\\'" "\\.zon\\'"))

;; --- C (Tree-sitter + extra literal/operator highlighting) ---
(add-hook 'c-ts-mode-hook
          (lambda ()
            (setq-local treesit-font-lock-level 4)
            (setq-local c-ts-mode-indent-offset 4)
            (setq-local indent-tabs-mode nil)
            (font-lock-add-keywords
             nil
             '(("\\<\\(0[xX][0-9a-fA-F_]+\\|0[bB][01_]+\\|[0-9][0-9_]*\\.?[0-9_]*[fFuUlL]*\\)\\>" . font-lock-number-face)
               ("\\([+\\-*/%=&|<>!^~?:]+\\)" . font-lock-operator-face))
             'append)))

(when (and (treesit-available-p)
           (treesit-language-available-p 'c))
  (add-to-list 'major-mode-remap-alist '(c-mode . c-ts-mode)))

;; --- Go (built-in go-ts-mode & go-mod-ts-mode; Go uses tabs) ---
(add-to-list 'auto-mode-alist '("\\.go\\'" . go-ts-mode))
(add-to-list 'auto-mode-alist '("/go\\.mod\\'" . go-mod-ts-mode))
(add-hook 'go-ts-mode-hook
          (lambda ()
            (setq-local treesit-font-lock-level 4)
            (setq-local go-ts-mode-indent-offset 4)
            (setq-local tab-width 4)
            (setq-local indent-tabs-mode t)))

;; --- HTML / HTMX templates ---
(when (and (treesit-available-p)
           (treesit-language-available-p 'html))
  (add-to-list 'major-mode-remap-alist '(html-mode . html-ts-mode))
  (add-to-list 'major-mode-remap-alist '(mhtml-mode . html-ts-mode)))
(add-hook 'html-ts-mode-hook
          (lambda ()
            (setq-local treesit-font-lock-level 4)
            (setq-local html-ts-mode-indent-offset 4)
            (setq-local indent-tabs-mode nil)))

;; --- Eglot (clangd for C/C++, gopls for Go) ---
(use-package eglot
  :ensure nil
  :commands (eglot eglot-ensure)
  :custom
  (eglot-autoshutdown t)
  (eglot-events-buffer-size 0)
  :config
  (add-to-list 'eglot-server-programs
               '((c-mode c-ts-mode c++-mode c++-ts-mode) . ("clangd" "--background-index")))
  (add-to-list 'eglot-server-programs
               '((go-mode go-ts-mode) . ("gopls"))))

(defvar my/eglot-auto t
  "When non-nil, automatically start LSP (clangd/gopls) in supported buffers.")

(defun my/maybe-start-eglot ()
  "Start eglot automatically if enabled and a language server exists."
  (when my/eglot-auto
    (cond
     ((and (derived-mode-p 'c-mode 'c-ts-mode 'c++-mode 'c++-ts-mode)
           (executable-find "clangd"))
      (eglot-ensure))
     ((and (derived-mode-p 'go-mode 'go-ts-mode)
           (executable-find "gopls"))
      (eglot-ensure)))))

(defun my/toggle-lsp ()
  "Toggle eglot LSP connection (clangd / gopls) in the current buffer."
  (interactive)
  (if (eglot-current-server)
      (progn
        (eglot-shutdown (eglot-current-server))
        (setq my/eglot-auto nil)
        (message "LSP stopped"))
    (setq my/eglot-auto t)
    (eglot-ensure)
    (message "LSP started")))
;; Alias so older `my/toggle-clangd` bindings don't break
(defalias 'my/toggle-clangd #'my/toggle-lsp)

(add-hook 'c-ts-mode-hook #'my/maybe-start-eglot)
(add-hook 'c-mode-hook   #'my/maybe-start-eglot)
(add-hook 'go-ts-mode-hook #'my/maybe-start-eglot)

;; ─────────────────────────────────────────────────────────────────────────────
;;; SECTION 6 — Keybindings
;; ─────────────────────────────────────────────────────────────────────────────
(global-set-key (kbd "M-o")      'other-window)
(global-set-key (kbd "C-c c")    'compile)
(global-set-key (kbd "C-c ;")    'comment-or-uncomment-region)
(global-set-key (kbd "C-c f")    #'my/format-buffer)
(global-set-key (kbd "C-c l t")  #'my/toggle-lsp)     ; FIX: was my/toggle-clangd
(global-set-key (kbd "M-p")      'move-text-up)
(global-set-key (kbd "M-n")      'move-text-down)
(global-set-key (kbd "C-x C-b")  #'ibuffer)

;; Diagnostic navigation (C-c e n/p/a)
(global-set-key (kbd "C-c e n")  #'flymake-goto-next-error)
(global-set-key (kbd "C-c e p")  #'flymake-goto-prev-error)
(global-set-key (kbd "C-c e a")  #'eglot-code-actions)  ; LSP quickfix/code action

;; ─────────────────────────────────────────────────────────────────────────────
;;; SECTION 7 — QOL: which-key, savehist, save-place, repeat, winner, misc
;; ─────────────────────────────────────────────────────────────────────────────
;; which-key: shows key chord hints after partial input (essential for learning)
(use-package which-key
  :ensure nil
  :init (which-key-mode 1)
  :custom (which-key-idle-delay 0.4))

;; Save minibuffer history, search history, etc. across restarts
(use-package savehist
  :ensure nil
  :init (savehist-mode 1)
  :custom (history-length 200))

;; Remember last cursor position per file
(use-package saveplace
  :ensure nil
  :init (saveplace-mode 1))

;; Undo/redo via `C-/` `C-?`; `winner-mode` gives window-layout undo
(winner-mode 1)

;; `repeat-mode`: press `C-x u` repeatedly without re-typing prefix
(repeat-mode 1)

;; Auto-refresh dired + readable file sizes
(setq dired-listing-switches "-alh --group-directories-first")
(put 'dired-find-alternate-file 'disabled nil)

;; Ask y/n instead of yes/no
(fset 'yes-or-no-p 'y-or-n-p)

;; Smooth scrolling (no jump when scrolling by line)
(setq scroll-conservatively 101)
(setq scroll-preserve-screen-position t)

;; Highlight the current line in the active window
(use-package hl-line
  :ensure nil
  :hook (prog-mode . hl-line-mode))

;; Show matching parens more clearly (built into show-paren)
(setq show-paren-style 'parenthesis)
(setq blink-matching-paren t)

;; Treemacs / project.el basics (built-in project.el)
(setq project-vc-extra-root-markers
      '(".projectile" ".project" "go.mod" "CMakeLists.txt"))

;; `C-x p` prefix for project commands (built-in, but bind a couple)
(global-set-key (kbd "C-x p p") #'project-switch-project)
(global-set-key (kbd "C-x p f") #'project-find-file)
(global-set-key (kbd "C-x p d") #'project-dired)
(global-set-key (kbd "C-x p k") #'project-kill-buffers)

;; ─────────────────────────────────────────────────────────────────────────────
;;; SECTION 8 — Optional QOL packages (uncomment to enable)
;; ─────────────────────────────────────────────────────────────────────────────
;; ;; Avy: jump to any visible word with `C-:` / `M-g w`
;; (use-package avy
;;   :bind (("C-:" . avy-goto-char-timer)
;;          ("M-g w" . avy-goto-word-1)))

;; ;; Embark: context menu on anything with `C-.`
;; (use-package embark
;;   :bind (("C-." . embark-act)
;;          ("C-;" . embark-dwim))
;;   :init (setq prefix-help-command #'embark-prefix-help-command))

;; ;; Embark + Consult integration
;; (use-package embark-consult
;;   :after (embark consult)
;;   :hook (embark-collect-mode . consult-preview-at-point-mode))

;; ;; Wgrep: edit grep/consult-ripgrep results in place
;; (use-package wgrep
;;   :after consult)

;; ─────────────────────────────────────────────────────────────────────────────
;;; SECTION 9 — Final: provide feature
;; ─────────────────────────────────────────────────────────────────────────────
(provide 'init)
;;; init.el ends here
