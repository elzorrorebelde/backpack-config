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
 (org-remark info eww nov)
 pdf
 treemacs

 :checkers
 spellchecking

 :editing
 ;; shell - no hay soporte LSP?
 shell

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
 (org roam noter -centered)

 :config
 (default no-splash hide-tool-bar hide-menu-bar))
;; fin de macro gear!

;; mis plantillas de tempel estan en un solo archivo
(setq tempel-path (expand-file-name "templates" backpack-user-dir))

;; Sin barras de desplazamiento (verticales ni horizontales) en ningun frame.
;; Los gears de Backpack solo quitan menu y tool bar; la barra vertical viene
;; activa por defecto en frames graficos (`scroll-bar-mode' vale `right').
(scroll-bar-mode -1)
(horizontal-scroll-bar-mode -1)

(set-face-attribute 'default nil :family "Iosevka Nerd Font Mono" :height 160)

;; Fuente variable (para textos con variable-pitch)
(set-face-attribute 'variable-pitch nil :family "Iosevka Comfy")

(set-face-attribute 'fixed-pitch nil :family "Iosevka Nerd Font Mono")

;; Fuente de símbolos
(set-fontset-font t 'symbol (font-spec :family "JuliaMono"))

;; Ajustes visuales (mode-line sin costuras + línea de acento)
(load-file (expand-file-name "ui.el" backpack-user-dir))

;; Ajustes para anvil.el
(setq anvil-mu4e-from "jorge@esavara.cr")
(setq anvil-mu4e-allow-send t)
(setq anvil-mu4e-send-allowlist '(".*"))

(add-to-list 'trusted-content "~/code/rad/goimapnotify/")
(add-to-list 'trusted-content "~/code/rad/rust/too-many-linked-lists/")
(add-to-list 'trusted-content "~/code/rad/inconcluso/")
(add-to-list 'trusted-content "~/code/rad/indomito/")
(add-to-list 'trusted-content "~/code/rad/super-fuerte/")
(add-to-list 'trusted-content "~/code/rad/calabozo/")
(add-to-list 'trusted-content "~/code/github.com/elzorrorebelde/remedy/")
(add-to-list 'trusted-content "~/Documentos/U/UNED/tareas/")

;; email — extensions for mu4e
(load-file (expand-file-name "email.el" backpack-user-dir))
;; ERC — connect to ZNC bouncer
(load-file (expand-file-name "irc.el" backpack-user-dir))

;; Instapaper — guardar URLs
(load-file (expand-file-name "instapaper.el" backpack-user-dir))

;; Org-mode — agenda, captura, babel y roam
(load-file (expand-file-name "org.el" backpack-user-dir))

;; EPUB — lectura con nov.el
(load-file (expand-file-name "nov.el" backpack-user-dir))

(with-eval-after-load 'org-remark
  (defun zorro/org-remark-notes-file ()
    (let* ((current-project-dir (caddr (project-current))))
      (if current-project-dir
	  (expand-file-name "marginalia.org" current-project-dir)
	"marginalia.org")))

  (setq org-remark-notes-file-name #'zorro/org-remark-notes-file))

(with-eval-after-load "consult"
  (global-set-key (kbd "C-c s") #'consult-line))

;; ─── pgtk: que el daemon nunca abra X11 ──────────────────────────────────
;;
;; El daemon es `emacs-pgtk' (Wayland nativo), pero el backend GDK se elige
;; UNA sola vez: al crear el primer frame.  Quien decide es el `-display'
;; que envia el `emacsclient', y emacsclient lo saca de su propio entorno:
;; si no ve `WAYLAND_DISPLAY' usa `DISPLAY' (`:0'), el daemon abre la
;; conexion X11 (Xwayland) y se queda asi hasta reiniciarlo.  Esa
;; combinacion (pgtk sobre X11) no esta soportada: Emacs lo avisa con un
;; dialogo ("pure-GTK interface under the X Window System") y de fondo hay
;; crashes al transferir selecciones grandes y problemas de teclado.
;;
;; Ya paso una vez: un `emacsclient' invocado sin `WAYLAND_DISPLAY' (via
;; `$EDITOR', ver modules/home/emacs/default.nix en dotfiles) dejo el
;; daemon anclado a :0.  El arreglo de sistema evita ese camino conocido,
;; pero la unica garantia solida esta aqui: el daemon siempre conoce su
;; propio display y ningun cliente puede cambiarselo.
(with-eval-after-load 'server
  (defun zorro/server-wayland-display (orig display &rest args)
    "Crear frames en el display Wayland del daemon, ignorando el del cliente.
Si el daemon no tiene `WAYLAND_DISPLAY' se respeta lo que pida el cliente."
    (apply orig (or (getenv "WAYLAND_DISPLAY") display) args))

  (advice-add 'server-create-window-system-frame :around
              #'zorro/server-wayland-display))
