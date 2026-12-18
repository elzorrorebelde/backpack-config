;;; org.el --- configuración personal de Org-mode -*- lexical-binding: t; -*-
;;
;; Cargado desde init.el con `load-file'.  Como Org todavía no está cargado
;; cuando corre este archivo, todos los `setq' de abajo fijan la config antes
;; de que Org (y org-roam) se carguen por primera vez.

;; ─── Rutas ────────────────────────────────────────────────────────────────
(setq org-directory (expand-file-name "~/Documentos/org"))
(setq org-default-notes-file (expand-file-name "inbox.org" org-directory))
(setq org-archive-location "%s_archive::") ; archivo hermano <archivo>_archive.org
(setq org-roam-directory (expand-file-name "~/Documentos/roam"))
(setq org-roam-dailies-directory "daily")
(setq org-noter-notes-search-path (list (expand-file-name "~/Documentos/org/notes/")))

;; ─── Tareas: estados TODO en español ──────────────────────────────────────
;;
;; Recuperados de la config vieja de Doom.  Se agregan letras de selección
;; rápida (p, x) a los dos estados que no las tenían; el significado de cada
;; estado no cambia.
(setq org-todo-keywords
      ;; Flujo de tareas
      '((sequence "PENDIENTE(p)" "VERIFICAR(v/!)" "ESPERAR(e)" "DETENIDO(x)"
                  "|"
                  "FINALIZADO(f/!)" "DELEGADO(d@/!)")
        ;; Decisión (solo estados finales)
        (sequence "|" "OKAY(o)" "SÍ(y)" "NO(n)")
        ;; Notas (solo estado final)
        (sequence "|" "NOTE")))

;; Paleta para fondo oscuro (doom-one): un tono por estado, con estilo
;; (peso/cursiva) para los que comparten familia de color.
(setq org-todo-keyword-faces
      '(;; Flujo de tareas
        ("PENDIENTE"  . (:foreground "#ff9e64" :weight bold))                 ; naranja
        ("VERIFICAR"  . (:foreground "#e0af68" :weight bold :slant italic))   ; ámbar
        ("ESPERAR"    . (:foreground "#7dcfff" :weight bold))                 ; cielo
        ("DETENIDO"   . (:foreground "#565f89" :slant italic))               ; gris azulado
        ("FINALIZADO" . (:foreground "#9ece6a" :weight bold))                 ; verde
        ("DELEGADO"   . (:foreground "#bb9af7" :weight bold))                 ; violeta
        ;; Decisión
        ("OKAY" . (:foreground "#c678dd" :weight bold))                       ; magenta
        ("SÍ"   . (:foreground "#73daca" :weight bold))                       ; turquesa
        ("NO"   . (:foreground "#f7768e" :weight bold))                       ; rojo
        ;; Notas
        ("NOTE" . (:foreground "#8087a0" :slant italic))))

;; El gear `org' activa `global-org-modern-mode', que embellece los TODO como
;; etiquetas y pisa la cara del keyword con `org-modern-todo' (heredada de
;; `org-todo', un solo color para todo lo no-finalizado).  Para que cada estado
;; conserve su color, la misma paleta se declara aquí; `org-modern--todo'
;; consulta `org-modern-todo-faces' antes de caer en `org-modern-todo'.
;;
;; Las etiquetas usan fondo oscuro (tinte del tono) y letra clara del tono, no
;; al revés: la cara `hl-line' / `region' va en un overlay y su :background
;; pisa el fondo de la cara del texto, así que con fondo claro + letra oscura
;; las letras quedaban negras sobre el fondo oscuro de la línea actual.
(setq org-modern-todo-faces
      '(;; Flujo de tareas
        ("PENDIENTE"  :background "#4a2f20" :foreground "#ff9e64")
        ("VERIFICAR"  :background "#463a20" :foreground "#e0af68" :slant italic)
        ("ESPERAR"    :background "#1f3d4a" :foreground "#7dcfff")
        ("DETENIDO"   :background "#2e3345" :foreground "#9aa5ce" :slant italic)
        ("FINALIZADO" :background "#2e4023" :foreground "#9ece6a")
        ("DELEGADO"   :background "#3a2f4d" :foreground "#bb9af7")
        ;; Decisión
        ("OKAY" :background "#3f2a44" :foreground "#c678dd")
        ("SÍ"   :background "#1f403d" :foreground "#73daca")
        ("NO"   :background "#4a2a33" :foreground "#f7768e")
        ;; Notas
        ("NOTE" :background "#2f3340" :foreground "#8087a0" :slant italic)
        ;; cualquier otro estado
        (t :background "#2f3340" :foreground "#8087a0")))

(setq org-modern-fold-stars
      '(("󰅂" . "󰅀")   ; nivel 1: plegado / abierto
        ("›" . "⌄")     ; nivel 2
        ("›" . "⌄")))    ; nivel 3+

;; Casillas de verificación: ☑ / ⊘ / ☐
(setq org-modern-checkbox
      '((?X . "☑")
        (?- . "⊘")
        (?\s . "☐")))

;; Prioridades [#A] => ◆  [#B] => ◇  [#C] => ·
(setq org-modern-priority
      '((?A . "◆")
        (?B . "◇")
        (?C . "·")))

;; Los símbolos de org-modern (estrellas de encabezado, casillas, prioridades)
;; se dibujan con la cara `org-modern-symbol', que no fija familia.  En buffers
;; Org con `mixed-pitch-mode' (activo en el gear `org') el default es
;; variable-pitch ("Iosevka Comfy"), que no trae los iconos Nerd Font, y Emacs
;; los pinta como cajas con el código hex ("0F0 140").  Fijarle la familia
;; monoespaciada con los iconos lo resuelve.
(with-eval-after-load 'org-modern
  (set-face-attribute 'org-modern-symbol nil
                      :family "Iosevka Nerd Font Mono"))

(setq org-log-done 'time)
(setq org-log-into-drawer t)

;; ─── Agenda ───────────────────────────────────────────────────────────────
(setq org-agenda-files (list (expand-file-name "todo.org" org-directory)
                             (expand-file-name "inbox.org" org-directory)))
(setq org-agenda-span 'week)
(setq org-agenda-start-on-weekday 0) ; la semana empieza el domingo
(setq org-agenda-window-setup 'current-window)
(setq org-agenda-follow-indirect t)
(setq org-clock-mode-line-total 'today)

(setq org-refile-targets '((org-agenda-files :maxlevel . 3)))
(setq org-refile-use-outline-path 'file)
(setq org-outline-path-complete-in-steps nil)
(setq org-refile-allow-creating-parent-nodes 'confirm)

(global-set-key (kbd "C-c a") #'org-agenda)
(global-set-key (kbd "C-c c") #'org-capture)
(global-set-key (kbd "C-c l") #'org-store-link)

;; ─── Captura ──────────────────────────────────────────────────────────────
(setq org-capture-templates
      `(("t" "Tarea" entry
         (file+headline ,(expand-file-name "inbox.org" org-directory) "Tareas")
         "* PENDIENTE %?\n"
         :empty-lines 1)
        ("n" "Nota" entry
         (file+headline ,(expand-file-name "inbox.org" org-directory) "Notas")
         "* %?\n"
         :empty-lines 1)
        ("e" "Evento/cita" entry
         (file+headline ,(expand-file-name "inbox.org" org-directory) "Agenda")
         "* PENDIENTE %?\n%^T\n"
         :empty-lines 1)))

;; ─── Babel / literate programming ─────────────────────────────────────────
;; El gear `ob-org' agrega `(org . t)' con `append' cuando Org carga, así que
;; esta lista inicial se conserva.
;; Nota: `ob-C' cubre C y C++ (`C++' no tiene archivo ob-cpp propio).
(setq org-babel-load-languages '((emacs-lisp . t)
                                 (shell      . t)
                                 (python     . t)
                                 (C          . t)
                                 (js         . t)
                                 (latex      . t)
                                 (sql        . t)))
(setq org-confirm-babel-evaluate nil)
(setq org-src-preserve-indentation t)

;; ─── org-roam ─────────────────────────────────────────────────────────────
;; Los bindings (C-c n ...), el autosync, `org-roam-node-display-template' y
;; `consult-org-roam' ya vienen de los gears de Backpack.
(setq org-roam-capture-templates
      `(("d" "Nota" plain
         (file+head "%<%Y%m%d%H%M%S>-${slug}.org"
                    "#+title: ${title}\n")
         :unnarrowed t)
        ("c" "Concepto/área" plain
         (file+head "%<%Y%m%d%H%M%S>-${slug}.org"
                    "#+title: ${title}\n#+filetags: :concepto:\n")
         :unnarrowed t)))

(setq org-roam-dailies-capture-templates
      '(("d" "Diario" entry
         (file+head "%<%Y-%m-%d>.org" "#+title: %<%Y-%m-%d>\n"))))
