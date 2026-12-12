;;; languages.el --- Language modes, highlighting, and LSP -*- lexical-binding: t; -*-

;; Push syntax highlighting to maximum
(customize-set-variable 'treesit-font-lock-level 4)
(setq font-lock-maximum-decoration t)

;; Tree-sitter grammar sources (run M-x my/install-treesit-grammars once)
(setq treesit-language-source-alist
      '((c "https://github.com/tree-sitter/tree-sitter-c")
        (go "https://github.com/tree-sitter/tree-sitter-go")
        (gomod "https://github.com/camdencheek/tree-sitter-go-mod")
        (html "https://github.com/tree-sitter/tree-sitter-html")))

(defun my/install-treesit-grammars ()
  "Install any missing tree-sitter grammars from `treesit-language-source-alist'."
  (interactive)
  (dolist (grammar treesit-language-source-alist)
    (let ((lang (car grammar)))
      (unless (treesit-language-available-p lang)
        (treesit-install-language-grammar lang)))))

;; Zig
(use-package zig-mode
  :ensure t
  :mode ("\\.zig\\'" "\\.zon\\'"))

;; C (Tree-sitter + extra literal/operator highlighting)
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

;; Go (built-in go-ts-mode & go-mod-ts-mode; uses standard Go tabs)
(add-to-list 'auto-mode-alist '("\\.go\\'" . go-ts-mode))
(add-to-list 'auto-mode-alist '("/go\\.mod\\'" . go-mod-ts-mode))

(add-hook 'go-ts-mode-hook
          (lambda ()
            (setq-local treesit-font-lock-level 4)
            (setq-local go-ts-mode-indent-offset 4)
            (setq-local tab-width 4)
            (setq-local indent-tabs-mode t)))

;; HTML / HTMX templates (built-in html-ts-mode when grammar is installed)
(when (and (treesit-available-p)
           (treesit-language-available-p 'html))
  (add-to-list 'major-mode-remap-alist '(html-mode . html-ts-mode))
  (add-to-list 'major-mode-remap-alist '(mhtml-mode . html-ts-mode)))

(add-hook 'html-ts-mode-hook
          (lambda ()
            (setq-local treesit-font-lock-level 4)
            (setq-local html-ts-mode-indent-offset 4)
            (setq-local indent-tabs-mode nil)))

;; Built-in eglot (clangd for C/C++, gopls for Go)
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

(add-hook 'c-ts-mode-hook #'my/maybe-start-eglot)
(add-hook 'c-mode-hook #'my/maybe-start-eglot)
(add-hook 'go-ts-mode-hook #'my/maybe-start-eglot)

(provide 'languages)
;;; languages.el ends here
