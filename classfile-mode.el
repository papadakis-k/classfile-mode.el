;;; classfile-mode.el --- Class file viewer  -*- lexical-binding: t; -*-

;; Copyright (C) 2025  Kostas Papadakis

;; Author: Kostas Papadakis
;; Maintainer: Kostas Papadakis
;; Version: 1.0
;; Homepage: https://github.com/papadakis-k/classfile-mode.el
;; Keywords: java decompiler

;; This file is NOT part of GNU Emacs

;; This program is free software: you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.
;;
;; This program is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;; GNU General Public License for more details.
;;
;; You should have received a copy of the GNU General Public License
;; along with this program.  If not, see <http://www.gnu.org/licenses/>.

;;; Commentary:

;; This is a major Emacs mode for opening JVM .class files. It is
;; using the standard javap program to extract information regarding a
;; class file, including its bytecode and other sections of the file.
;; On the output it adds some basic font-lock(-ing) and imenu
;; functionality.

;;; Code:

(defcustom classfile-mode-hook nil
  "Hook that is executed when entering classfile mode."
  :group 'classfile-mode
  :type 'hook)

(defconst classfile-mode-keywords
  '(("// .*\\|/\\*.*\\*/" . font-lock-comment-face)
    ("^[A-Z][[:word:]].*" . font-lock-doc-face)
    ("^\\s-+#[0-9]+\\s-=\\s-\\([[:word:]]+\\)" 1 font-lock-type-face)
    ("[0-9]+: \\([a-z][a-z0-9_]+\\)" 1 font-lock-builtin-face)
    ("^.*?\\([[:word:]$]+\\)(.*$" 1 font-lock-function-name-face)))

(defconst classfile-mode-imenu-expressions
  '((nil "^\\(Constant pool\\|RuntimeVisibleAnnotations\\|InnerClasses\\):$" 1)
    (nil "[ .]\\([[:word:]]+(.*)\\).*;" 1)))

(defun classfile-mode-decompile-buffer ()
  "Decompile the current buffer."
  (interactive)
  (let* ((inhibit-read-only t)
         (f (buffer-file-name))
         (javap-f
          (string-replace "$" "\\$"
                          (if (string-match "\\(.+?\\.jar\\):\\(.+\\.class\\)$" f)
                              (format "jar:file://%s\\!/%s" (match-string 1 f)
                                      (match-string 2 f))
                            f)))
         (new-name (file-name-nondirectory
                    (replace-regexp-in-string "^\\(.*\\)\\.class$" "\\1.javap" f))))
    (set-visited-file-name new-name t)
    (delete-region (point-min) (point-max))
    (shell-command (format "javap -v -p -c -s -l -constants %s" javap-f) (current-buffer) (messages-buffer))
    (set-buffer-modified-p nil)
    (setq buffer-undo-list nil)))

(defvar-local classfile-mode--original-filename nil)

(defun classfile-mode--restore-buffer ()
  (let ((oldbuffer (file-name-nondirectory (buffer-file-name)))
        (auto-mode-alist nil))
    (find-file classfile-mode--original-filename)
    (kill-buffer oldbuffer)
    (kill-local-variable 'change-major-mode-hook)))
  
(define-derived-mode classfile-mode fundamental-mode "Classfile"
  "Major mode for viewing class files.

This mode will decompile a JVM .class file using javap."
  (setq classfile-mode--original-filename (buffer-file-name))
  (when (string-match-p "\\.class\\'" classfile-mode--original-filename)
    (classfile-mode-decompile-buffer)
    (view-mode))
  (setq-local font-lock-defaults '(classfile-mode-keywords t))
  (setq-local imenu-space-replacement nil)
  (setq-local imenu-max-item-length nil)
  (setq-local imenu-generic-expression classfile-mode-imenu-expressions)
  (add-hook 'change-major-mode-hook 'classfile-mode--restore-buffer nil t)
  (run-mode-hooks 'classfile-mode-hook))

(provide 'classfile-mode)

;;; classfile-mode.el ends here
