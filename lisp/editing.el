;;; editing.el --- Editing behavior and buffer formatting -*- lexical-binding: t; -*-

(electric-pair-mode 1)
(show-paren-mode 1)
(delete-selection-mode 1)

;; 4-space indentation everywhere
(setq-default indent-tabs-mode nil)
(setq-default tab-width 4)
(setq-default standard-indent 4)

;; Move current line up/down without external packages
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

;; Format current buffer (clang-format, zig fmt, eglot, or indent fallback)
(defun my/format-buffer ()
  "Format current buffer using clang-format, zig fmt, eglot, or indentation."
  (interactive)
  (let ((line (line-number-at-pos))
        (col (current-column)))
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

(provide 'editing)
;;; editing.el ends here
