;;; init.el --- Emacs configuration entrypoint -*- lexical-binding: t; -*-

;; Startup directory & scratch cleanup
(setq inhibit-startup-screen t)
(setq initial-scratch-message nil)
(setq default-directory "~/probe/")
(setq initial-buffer-choice "~/probe/")

;; Load custom.el FIRST so explicit config below always wins
(setq custom-file (expand-file-name "custom.el" user-emacs-directory))
(when (file-exists-p custom-file)
  (load custom-file))

;; Disable backup~ files and quiet noisy warnings
(setq make-backup-files nil)
(setq warning-minimum-level :error)
(setq byte-compile-warnings '(not lexical))
(setq native-comp-async-report-warnings-errors 'silent)

;; Package setup
(require 'package)
(add-to-list 'package-archives '("melpa" . "https://melpa.org/packages/") t)
(package-initialize)

;; Add lisp/ directory to load-path and load modules
(add-to-list 'load-path (expand-file-name "lisp" user-emacs-directory))

(require 'ui)
(require 'editing)
(require 'completion)
(require 'languages)
(require 'keybinds)

(provide 'init)
;;; init.el ends here
