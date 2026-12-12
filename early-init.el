;;; early-init.el --- Fast startup optimizations -*- lexical-binding: t; -*-

;; Raise GC threshold during startup so Emacs doesn't pause to collect garbage
(setq gc-cons-threshold (* 64 1024 1024))
(setq gc-cons-percentage 0.6)

;; Disable UI chrome before the frame even draws (avoids visual flicker)
(push '(menu-bar-lines . 0) default-frame-alist)
(push '(tool-bar-lines . 0) default-frame-alist)
(push '(vertical-scroll-bars) default-frame-alist)

;; Prevent premature package initialization
(setq package-enable-at-startup nil)

;; Restore normal GC threshold after startup finishes
(add-hook 'emacs-startup-hook
          (lambda ()
            (setq gc-cons-threshold (* 16 1024 1024))
            (setq gc-cons-percentage 0.1)))

(provide 'early-init)
;;; early-init.el ends here
