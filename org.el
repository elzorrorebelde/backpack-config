;;; org.el --- configuración personal de Org-mode -*- lexical-binding: t; -*-
;;
;; Cargado desde init.el con `load-file'.  Como Org todavía no está cargado
;; cuando corre este archivo, todos los `setq' de abajo fijan la config antes
;; de que Org (y org-roam) se carguen por primera vez.

;; ─── Rutas ────────────────────────────────────────────────────────────────
(setq org-directory (file-truename "~/Documentos/org"))
(setq org-default-notes-file (expand-file-name "inbox.org" org-directory))
(setq org-archive-location "%s_archive::") ; archivo hermano <archivo>_archive.org
(setq org-roam-directory (file-truename "~/Documentos/roam"))
(setq org-roam-dailies-directory "diarias")
(setq org-noter-notes-search-path (list (file-truename "~/Documentos/org/notes/")))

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

;; ─── olivetti: ancho del cuerpo y márgenes ────────────────────────────────
;; El gear `:editing org' activa `olivetti-mode' en Org.  Lo que se ve como
;; márgenes laterales lo decide `olivetti-body-width': entero = columnas,
;; float 0.0-1.0 = fracción del ancho de la ventana.
;;
;; Dos trampas de olivetti hacían que "cambiar el ancho no cambiara nada":
;; 1. Sólo recalcula los márgenes cuando cambia el tamaño de la ventana (o el
;;    text-scale), no cuando tocas las variables.  Los watchers de abajo
;;    reaplican los márgenes en cuanto se tocan.
;; 2. `olivetti-body-width' es buffer-local: `setq' dentro de un buffer (o
;;    `olivetti-set-width', C-c |) deja ese buffer con valor local propio y
;;    ya no sigue el valor global.  `zorro/olivetti-set-width' (sustituye a
;;    C-c |) fija el valor global y limpia los restos locales.
;;
;; `olivetti-margin-width' sólo se usa con `olivetti-style' = fancy, y sólo
;; reparte el hueco entre margen y fringe (con doom-one los dos son del
;; mismo color, así que el ancho visible no cambia).
(setq olivetti-style 'fancy
      olivetti-margin-width 10)
(setq-default olivetti-body-width 0.618033988749)

(defvar zorro/olivetti--rebalancing nil
  "Guarda contra recursión: `olivetti-set-window' puede hacer setq del ancho.")
(defvar zorro/olivetti--timer nil
  "Timer pendiente de reajuste (los watchers corren antes del setq).")

(defun zorro/olivetti-rebalance ()
  "Reaplicar los márgenes de olivetti en las ventanas que lo tengan activo."
  (setq zorro/olivetti--timer nil)
  (unless zorro/olivetti--rebalancing
    (let ((zorro/olivetti--rebalancing t))
      (dolist (win (window-list nil 'no-minibuf))
        (with-current-buffer (window-buffer win)
          (when (bound-and-true-p olivetti-mode)
            (olivetti-set-window win)))))))

(defun zorro/olivetti--rebalance-soon ()
  "Programar `zorro/olivetti-rebalance' para el próximo ciclo de timers.
Los watchers de variables se llaman antes de que el valor cambie, así que
reajustar ahí mismo usaría el valor viejo; de paso agrupa varios cambios."
  (unless (timerp zorro/olivetti--timer)
    (setq zorro/olivetti--timer
          (run-with-timer 0 nil #'zorro/olivetti-rebalance))))

(defun zorro/olivetti--on-var-change (&rest _)
  "Watcher/advice: reajustar los márgenes de olivetti en cuanto se pueda."
  (zorro/olivetti--rebalance-soon))

(defun zorro/olivetti-set-width (width)
  "Fijar `olivetti-body-width' en todas partes y reajustar los márgenes.
WIDTH entero (columnas) o float entre 0.0 y 1.0 (fracción del ancho)."
  (interactive (list (read-number "Ancho del cuerpo de olivetti: "
                                  (default-value 'olivetti-body-width))))
  (setq-default olivetti-body-width width)
  (dolist (buf (buffer-list))
    (when (local-variable-p 'olivetti-body-width buf)
      (with-current-buffer buf (kill-local-variable 'olivetti-body-width))))
  (zorro/olivetti-rebalance)
  (message "Ancho del cuerpo de olivetti: %s" width))

(with-eval-after-load 'olivetti
  ;; C-c | de olivetti es buffer-local; el nuestro manda en todos lados.
  (define-key olivetti-mode-map (kbd "C-c |") #'zorro/olivetti-set-width)
  ;; Tocar las variables (setq, setq-default, customize) no reajusta nada;
  ;; estos watchers lo hacen.  Además los `:set' de `olivetti-style' y
  ;; `olivetti-margin-width' limpian las ventanas con
  ;; `olivetti-reset-all-windows', así que se reajusta también ahí.
  (dolist (var '(olivetti-body-width olivetti-margin-width olivetti-style))
    (add-variable-watcher var #'zorro/olivetti--on-var-change))
  (advice-add 'olivetti-reset-all-windows :after
              #'zorro/olivetti--on-var-change))

(setq org-log-done 'time)
(setq org-log-into-drawer t)

;; ─── Visibilidad inicial: todo replegado (menos cajones ocultos) ──────────
;; Org 9.8 arranca con `org-startup-folded' = `showeverything', que ignora
;; `org-cycle-hide-drawer-startup' (t por defecto) y deja los cajones
;; :PROPERTIES: a la vista.  Con t (= `overview') se abre con solo las
;; cabeceras de nivel 1 visibles y los cajones plegados.
(setq org-startup-folded t)

;; ─── Agenda ───────────────────────────────────────────────────────────────
(setq org-agenda-files (list (expand-file-name "todo.org" org-directory)
                             (expand-file-name "inbox.org" org-directory)))
(setq org-agenda-span 'week)
(setq org-agenda-start-on-weekday 0) ; la semana empieza el domingo
(setq org-agenda-window-setup 'current-window)
(setq org-agenda-follow-indirect t)
(setq org-clock-mode-line-total 'today)

;; `org-refile-targets': el car de cada entrada debe ser una lista de
;; archivos, o un símbolo cuyo valor/función lo sea.  `org-roam-directory'
;; es una cadena con un DIRECTORIO: Org la envuelve en una lista de un
;; elemento, abre ese "archivo" (termina en Dired) y falla con "Major mode
;; in refile target buffer ... must be `org-mode'".  `org-roam-list-files'
;; devuelve la lista real de notas .org bajo `org-roam-directory'.
(setq org-refile-targets '((org-agenda-files :maxlevel . 3)
			   (org-roam-list-files :maxlevel . 5)))
;; `org-refile-use-outline-path' sólo admite un criterio de nombre (file,
;; full-file-path, buffer-name o title), no una combinación.  Con 'title el
;; candidato es el título de la nota y no se ve de dónde sale; para no
;; perderlo, se anota cada candidato en el minibuffer con la carpeta padre
;; del archivo (atenuada, detrás del nombre).
(setq org-refile-use-outline-path 'title)
(setq org-outline-path-complete-in-steps nil)
(setq org-refile-allow-creating-parent-nodes 'confirm)

(defun zorro/org-refile-annotation (candidate)
  "Carpeta padre del archivo al que pertenece el candidato CANDIDATE."
  (let* ((key (replace-regexp-in-string "/\\'" "" candidate))
         (file (nth 1 (assoc key org-refile-target-table))))
    (when (stringp file)
      (let* ((dir (file-name-as-directory (file-name-directory (expand-file-name file))))
             (root (and (bound-and-true-p org-roam-directory)
                        (file-name-as-directory
                         (expand-file-name org-roam-directory))))
             (parent (file-name-nondirectory (directory-file-name dir))))
        (unless (equal dir root)
          (concat "  " (propertize parent 'face 'shadow)))))))

(defun zorro/org-refile--annotate-location (orig &rest args)
  "Añade `zorro/org-refile-annotation' a la selección de destino de refile."
  (let ((completion-extra-properties
         (append completion-extra-properties
                 (list :annotation-function #'zorro/org-refile-annotation))))
    (apply orig args)))
(advice-add 'org-refile-get-location :around
            #'zorro/org-refile--annotate-location)

;; ─── Vista de agenda agrupada (C-c a a) ───────────────────────────────────
;; La agenda semanal de Org (`org-agenda-list') sólo muestra entradas con
;; fecha (citas, SCHEDULED, DEADLINE); las tareas sin fecha no salen y, si no
;; hay nada con fecha, el buffer sale vacío y no hay nada que agrupar.  Este
;; comando propio en la tecla "a" (la de `C-c a a') junta las dos cosas y las
;; pasa por `org-super-agenda-groups':
;;   - bloque `agenda': la semana con lo que tenga fecha (citas, plazos)
;;   - bloque `alltodo': todas las tareas abiertas, que es donde se lucen los
;;     grupos "En verificación", "Esperando", "Pendiente", "Prioridad A"…
;; El resto del despachador (`C-c a t', `C-c a L', etc.) sigue igual.
(setq org-agenda-custom-commands
      '(("a" "Agenda semanal + tareas (agrupada)"
         ((agenda "" ((org-agenda-overriding-header "Semana")))
          (alltodo "" ((org-agenda-overriding-header "Tareas")))))))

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

(setq org-confirm-babel-evaluate nil)
(setq org-src-preserve-indentation t)

;; ─── org-roam ─────────────────────────────────────────────────────────────
;; Los bindings (C-c n ...), el autosync, `org-roam-node-display-template' y
;; `consult-org-roam' ya vienen de los gears de Backpack.
(setq org-roam-capture-templates
      `(("d" "Nota" plain "%?"
         :target (file+head "%<%Y%m%d%H%M%S>-${slug}.org"
                            "#+title: ${title}\n")
         :unnarrowed t)
        ("c" "Concepto/área" plain "%?"
         :target (file+head "%<%Y%m%d%H%M%S>-${slug}.org"
                            "#+title: ${title}\n#+filetags: :concepto:\n")
         :unnarrowed t)))

(setq org-roam-dailies-capture-templates
      '(("d" "Diario" entry
         "* %?\n"
         :target (file+head "%<%Y-%m-%d>.org" "#+title: %<%Y-%m-%d>\n"))))

;; ─── org-noter × org-roam: empate de notas por sha256 ─────────────────────
;; La integración de fábrica empata las notas con el documento por la ruta
;; absoluta guardada en :NOTER_DOCUMENT:, así que mover o renombrar el PDF
;; rompe la sesión.  Aquí fijamos además el sha256 del documento en la nota
;; (:NOTER_HASH:) y empatamos por hash primero; la ruta queda como fallback
;; para notas anteriores.

(defun backpack-org-noter--doc-sha256 (doc-path)
  "Hash sha256 (hex) del documento DOC-PATH.
Se lee en bruto (`insert-file-contents-literally') para que el hash sea
byte-exacto y no dependa de codificación ni de detección de modo."
  (with-temp-buffer
    (insert-file-contents-literally doc-path)
    (secure-hash 'sha256 (current-buffer))))

(defun backpack-org-noter--find-notes-file-by-hash (hash)
  "Archivo .org del primer nodo org-roam con :NOTER_HASH: = HASH."
  (caar (org-roam-db-query
         [:select [file] :from nodes
          :where (like properties $r1) :limit 1]
         (format "%%NOTER_HASH%%%s%%" hash))))

(defun backpack-org-noter--find-heading-by-hash (hash)
  "Posición en el buffer actual del encabezado con :NOTER_HASH: = HASH."
  (let ((pos nil))
    (org-with-point-at (point-min)
      (while (and (not pos)
                  (re-search-forward (org-re-property "NOTER_HASH") nil t))
        (when (string= (match-string 3) hash)
          (setq pos (point)))))
    pos))

(defun backpack-org-noter-create-session-from-document (&optional _arg doc-path)
  "Hook para `org-noter-create-session-from-document-hook'.
Variante de `org-noter--create-session-from-document-file-supporting-org-roam'
que empata las notas por el sha256 del documento (:NOTER_HASH:) y usa
:NOTER_DOCUMENT: solo como fallback para notas sin hash."
  (require 'org-noter-org-roam)
  (let* ((hash (backpack-org-noter--doc-sha256 doc-path))
         (notes-file (or (backpack-org-noter--find-notes-file-by-hash hash)
                         (car (org-noter--find-existing-node-for-document doc-path))
                         (org-noter--get-filename-interactively))))
    (with-current-buffer (find-file-noselect notes-file)
      (let ((pos (or (backpack-org-noter--find-heading-by-hash hash)
                     (org-noter--find-top-level-heading-for-document-path doc-path))))
        (unless pos
          (setq pos (org-noter--create-notes-heading
                     (file-name-base doc-path) doc-path))
          (org-entry-put nil "NOTER_HASH" hash)
          (save-buffer))
        (goto-char pos)
        (org-noter)))
    t))

(defun backpack-org-noter-migrate-hash-property ()
  "Añade :NOTER_HASH: a todo encabezado con :NOTER_DOCUMENT: que carezca de él.
Para migrar notas creadas antes del empate por hash; idempotente."
  (interactive)
  (require 'org-noter-org-roam)
  (let ((missing 0))
    (dolist (file (mapcar #'caar (org-roam-db-query
                                  [:select :distinct [file] :from nodes
                                   :where (like properties $r1)]
                                  "%NOTER_DOCUMENT%")))
      (with-current-buffer (find-file-noselect file)
        (org-with-point-at (point-min)
          (while (re-search-forward (org-re-property "NOTER_DOCUMENT") nil t)
            (let ((doc (org-entry-get nil "NOTER_DOCUMENT")))
              (when (and doc (not (org-entry-get nil "NOTER_HASH")))
                (if (file-exists-p (expand-file-name doc))
                    (org-entry-put nil "NOTER_HASH"
                                   (backpack-org-noter--doc-sha256
                                    (expand-file-name doc)))
                  (setq missing (1+ missing))
                  (message "PDF no encontrado para %s: %s"
                           (org-entry-get nil "ITEM") doc))))))
        (save-buffer)))
    (message "backpack-org-noter: %d encabezados sin PDF accesible" missing)))

;; Se registra cuando org-noter ya está cargado (el leaf de Backpack carga la
;; integración de fábrica de org-roam en su :defer-config).
(with-eval-after-load 'org-noter
  (add-hook 'org-noter-create-session-from-document-hook
            #'backpack-org-noter-create-session-from-document)
  (load-file (expand-file-name "org-noter-inline.el"
                               (or (bound-and-true-p backpack-user-dir)
                                   "~/.backpack.d"))))
