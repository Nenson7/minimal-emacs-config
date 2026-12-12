;;; keybinds.el --- Global keybindings -*- lexical-binding: t; -*-

(global-set-key (kbd "M-o") 'other-window)
(global-set-key (kbd "C-c c") 'compile)
(global-set-key (kbd "C-c ;") 'comment-or-uncomment-region)
(global-set-key (kbd "C-c f") #'my/format-buffer)
(global-set-key (kbd "C-c l t") #'my/toggle-clangd)
(global-set-key (kbd "M-p") 'move-text-up)
(global-set-key (kbd "M-n") 'move-text-down)

;; Diagnostic navigation without clashing with move-text-up/down
(global-set-key (kbd "C-c e n") #'flymake-goto-next-error)
(global-set-key (kbd "C-c e p") #'flymake-goto-prev-error)
;; Apply LSP / clangd quickfix or code action at point
(global-set-key (kbd "C-c e a") #'eglot-code-actions)

(provide 'keybinds)
;;; keybinds.el ends here
