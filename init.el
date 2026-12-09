;; -*- no-byte-compile: t; -*-

;; "make something people want"
(gear!
 :ui
 (theme doom-one)
 diff-hl

 :completion
 corfu
 (vertico quick repeat suspend)
 (consult eglot dir project-extra todo)
 orderless
 marginalia
 embark
 cape
 templates

 :email
 mu4e

 :ai
 (anvil shell-filter context defs mu4e elisp cron http worklog memory)
 eca

 :term
 (eshell eat)

 :tools
 (magit difftastic)
 direnv
 devenv
 (eldoc box)
 (dired icons)
 dape
 (org-remark info eww)
 pdf
 treemacs

 :checkers
 spellchecking

 :editing
 ;; C
 (c lsp)
 make

 ;; C++
 (cpp lsp)
 (cmake lsp)

 ;; modos mayores para trabajo `backend`
 (go lsp)
 (rust lsp)
 (python lsp)
 (haskell lsp)

 ;; modos mayores para trabajo `frontend`
 (javascript lsp)
 (typescript lsp)
 (html lsp web)
 (svelte lsp)
 (css lsp)

 ;; lenguajes de programación para configurar cosas
 (nix lsp)
 (terraform lsp doc)
 (emacs-lisp tree-guide)

 ;; modos mayores para archivos de datos
 (json lsp)
 (yaml lsp)
 (toml lsp)
 kdl

 ;; modos mayores para cosas muy "niche"
 mermaid
 (qml lsp)

 ;; modos mayores para escribir prosa
 (latex lsp refs)
 (typst lsp)
 markdown

 ;; org-mode y amigos
 (org roam)

 :config
 (default no-splash hide-tool-bar hide-menu-bar))
;; fin de macro gear!

;; mis plantillas de tempel estan en un solo archivo
(setq tempel-path (expand-file-name "templates" backpack-user-dir))

(set-face-attribute 'default nil :family "Iosevka Nerd Font Mono" :height 160)

;; Fuente variable (para textos con variable-pitch)
(set-face-attribute 'variable-pitch nil :family "Iosevka Comfy")

(set-face-attribute 'fixed-pitch nil :family "Iosevka Nerd Font Mono")

;; Fuente de símbolos
(set-fontset-font t 'symbol (font-spec :family "JuliaMono"))

;;(setq org-roam-directory (file-truename "~/Documentos/org"))

;; Ajustes para anvil.el
(setq anvil-mu4e-from "jorge@esavara.cr")
(setq anvil-mu4e-allow-send t)
(setq anvil-mu4e-send-allowlist '(".*"))

(add-to-list 'trusted-content "~/code/rad/goimapnotify/")
(add-to-list 'trusted-content "~/code/rad/rust/too-many-linked-lists/")
(add-to-list 'trusted-content "~/code/rad/inconcluso/")
(add-to-list 'trusted-content "~/code/rad/indomito/")
(add-to-list 'trusted-content "~/code/rad/super-fuerte/")
(add-to-list 'trusted-content "~/code/github.com/elzorrorebelde/remedy/")
(add-to-list 'trusted-content "~/Documentos/U/UNED/tareas/")

;; email — extensions for mu4e
(load-file (expand-file-name "email.el" backpack-user-dir))
;; ERC — connect to ZNC bouncer
(load-file (expand-file-name "irc.el" backpack-user-dir))

;; Instapaper — guardar URLs
(load-file (expand-file-name "instapaper.el" backpack-user-dir))

(with-eval-after-load 'org-remark
  (defun zorro/org-remark-notes-file ()
    (let* ((current-project-dir (caddr (project-current))))
      (if current-project-dir
	  (expand-file-name "marginalia.org" current-project-dir)
	"marginalia.org")))

  (setq org-remark-notes-file-name #'zorro/org-remark-notes-file))

(with-eval-after-load "consult"
  (global-set-key (kbd "C-c s") #'consult-line))
