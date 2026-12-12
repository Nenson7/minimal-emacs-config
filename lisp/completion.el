;;; completion.el --- Minibuffer and in-buffer completion -*- lexical-binding: t; -*-

;; Preserve identifier casing like clayMemorySize
(setq dabbrev-case-fold-search nil)
(setq dabbrev-case-replace nil)
(setq completion-ignore-case t)
(setq read-buffer-completion-ignore-case t)
(setq read-file-name-completion-ignore-case t)

(use-package vertico
  :ensure t
  :init
  (vertico-mode 1))

(use-package corfu
  :ensure t
  :custom
  (corfu-auto t)
  (corfu-auto-delay 0.05)
  (corfu-auto-prefix 2)
  (corfu-cycle t)
  :config
  ;; Avoid automatic popup inside strings and comments
  (add-hook 'corfu-mode-hook
            (lambda ()
              (setq-local corfu-auto-predicate
                          (lambda ()
                            (not (nth 8 (syntax-ppss)))))))
  :init
  (global-corfu-mode 1))

(use-package cape
  :ensure t
  :init
  (add-to-list 'completion-at-point-functions #'cape-file)
  (add-to-list 'completion-at-point-functions #'cape-dabbrev))

(provide 'completion)
;;; completion.el ends here
