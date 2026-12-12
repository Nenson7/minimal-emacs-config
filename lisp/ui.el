;;; ui.el --- UI, theme, line wrapping, and compilation buffer -*- lexical-binding: t; -*-

;; Strip UI chrome
(menu-bar-mode -1)
(tool-bar-mode -1)
(scroll-bar-mode -1)

;; Font
(set-face-attribute 'default nil
                    :font "JetBrainsMono Nerd Font"
                    :height 240)

;; Theme
(use-package gruber-darker-theme
  :ensure t
  :config
  (load-theme 'gruber-darker t))

;; Core display & no line wrapping
(setq ring-bell-function 'ignore)
(setq scroll-margin 4)
(global-display-line-numbers-mode 1)
(setq display-line-numbers-type 'relative)
(setq-default truncate-lines t)

;; Keep *compilation* buffer using Gruber Darker colors & no line wrap
(require 'ansi-color)
(add-hook 'compilation-filter-hook 'ansi-color-compilation-filter)
(add-hook 'compilation-mode-hook
          (lambda ()
            (setq-local truncate-lines t)
            (face-remap-add-relative 'default
                                     :background (face-background 'default nil t)
                                     :foreground (face-foreground 'default nil t))))

;; Treat warnings as low priority so next-error focuses on real errors first (set to 2 to include warnings)
(setq compilation-scroll-output 'first-error)
(setq compilation-skip-threshold 2)

(provide 'ui)
;;; ui.el ends here
