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
(setq org-modern-todo-faces
      '(;; Flujo de tareas
        ("PENDIENTE"  :background "#ff9e64" :foreground "#282c34")
        ("VERIFICAR"  :background "#e0af68" :foreground "#282c34" :slant italic)
        ("ESPERAR"    :background "#7dcfff" :foreground "#282c34")
        ("DETENIDO"   :background "#565f89" :foreground "#c0caf5" :slant italic)
        ("FINALIZADO" :background "#9ece6a" :foreground "#282c34")
        ("DELEGADO"   :background "#bb9af7" :foreground "#282c34")
        ;; Decisión
        ("OKAY" :background "#c678dd" :foreground "#282c34")
        ("SÍ"   :background "#73daca" :foreground "#282c34")
        ("NO"   :background "#f7768e" :foreground "#282c34")
        ;; Notas
        ("NOTE" :background "#8087a0" :foreground "#282c34" :slant italic)
        ;; cualquier otro estado
        (t :background "#8087a0" :foreground "#282c34")))

;; ─── org-modern: símbolos ──────────────────────────────────────────────────
;; Encabezados: chevrones finos de Nerd Fonts en el nivel 1 (Iosevka Nerd Font
;; Mono tiene los glifos) y ángulos pequeños para niveles más hondos.  La lista
;; por defecto trae "⯈" (U+2BD8), que no existe en Iosevka, así que se
;; reemplaza completa.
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
(setq org-agenda-start-on-weekday 1) ; la semana empieza el lunes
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
