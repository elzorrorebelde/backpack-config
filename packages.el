(leaf calibredb
  :doc "Cliente de Calibre (calibredb) para Emacs"
  :url "https://github.com/chenyanming/calibredb.el"
  :ensure t
  :setq
  (calibredb-root-dir . "~/Documentos/Biblioteca de calibre")
  (calibredb-library-alist
   . '(("~/Documentos/Biblioteca de calibre" (name . "Calibre"))))
  (calibredb-format-nerd-icons . t)
  (calibredb-size-show . t)
  :config
  ;; el archivo de la base de datos vive dentro de la biblioteca
  (setq calibredb-db-dir
        (expand-file-name "metadata.db" calibredb-root-dir))
  :bind
  (("C-c b b" . calibredb)
   ("C-c b B" . calibredb-switch-library)))

(leaf nov
  :doc "Lector de EPUB con tabla de contenidos, enlaces Org, marcadores y anotaciones"
  :url "https://depp.brause.cc/nov.el/"
  :ensure (nov :host github :repo "wasamasa/nov.el"
               :ref "fa3887970ebde430aaf8a39dbf801566238c0973")
  :mode ("\\.epub\\'" . nov-mode)
  :doctor ("unzip" . ("extrae los archivos EPUB" 'required))
  ;; Sin relleno fijo al renderizar: `visual-line-mode' (y los márgenes de
  ;; olivetti) ajustan el texto al ancho de la ventana.
  :setq
  (nov-text-width . t)
  :hook
  (nov-mode-hook . visual-line-mode))

(leaf kremvax
  :doc "Cliente de Usenet/Nostr (Kremvax), front end del CLI `kremvax'"
  :url "https://github.com/dharmatech/kremvax.el"
  ;; Sin :ref: elpaca toma el HEAD de main en cada instalación/actualización.
  ;; `:after' difiere el `:setq' a que kremvax.el esté cargado; sin él el
  ;; cuerpo se evalúa antes del `defcustom' y los valores se pierden.
  :after kremvax
  :ensure (kremvax :host github :repo "dharmatech/kremvax.el")
  :doctor ("kremvax" . ("CLI de Kremvax (>= 0.1.0-alpha.21)" 'required))
  :setq
  (kremvax-thread-view . 'tree)
  (kremvax-sync-interval . 2))

(leaf gnus
  :doc "Lector de correo y noticias de GNU Emacs (Usenet vía NNTP)"
  :url "https://www.gnus.org/"
  :config
  (global-set-key (kbd "C-c N") #'gnus)
  (defun zorro/gnus-toggle-thread ()
    "Muestra u oculta el subárbol del hilo en la línea actual."
    (interactive)
    (unless (gnus-summary-show-thread)
      (gnus-summary-hide-thread)))
  ;; `TAB' en el resumen de Gnus (por defecto es `gnus-summary-button-forward').
  ;; `gnus-sum' se carga al entrar en el resumen, no al cargar `gnus'.
  (with-eval-after-load 'gnus-sum
    (define-key gnus-summary-mode-map (kbd "<tab>") #'zorro/gnus-toggle-thread))
  (defun gnus-user-format-function-age (header)
    "Edad compacta del artículo, o su fecha si tiene más de 4 semanas.
Reciente: 47m, 5h, 7d, 3w. Antiguo: AAAA-MM-DD.
Se usa como `%u&age;' en `gnus-summary-line-format'."
    (let ((date (gnus-date-get-time (or (mail-header-date header) ""))))
      (if (or (not (consp date))
              (< (string-to-number (format-time-string "%Y" date)) 1990))
          "????-??-??"
        (let ((secs (float-time (time-subtract (current-time) date))))
          (cond
           ;; Fecha futura (reloj torcido) o más de 4 semanas: fecha entera.
           ((or (< secs 60) (> secs (* 28 86400)))
            (format-time-string "%Y-%m-%d" date))
           ((< secs 3600)  (format "%dm" (floor (/ secs 60))))
           ((< secs 86400) (format "%dh" (floor (/ secs 3600))))
           ((< secs (* 7 86400)) (format "%dd" (floor (/ secs 86400))))
           (t (format "%dw" (floor (/ secs (* 7 86400))))))))))
  ;; Si la fuente no puede dibujar los glifos del árbol (terminal cutre),
  ;; vuelve al árbol ASCII de Gnus. Va en `:config' porque el `:setq' de
  ;; la hoja se evalúa antes.
  (unless (and (char-displayable-p ?├) (char-displayable-p ?▸))
    (setq gnus-sum-thread-tree-root "> "
          gnus-sum-thread-tree-false-root "> "
          gnus-sum-thread-tree-single-indent ""
          gnus-sum-thread-tree-vertical "| "
          gnus-sum-thread-tree-indent "  "
          gnus-sum-thread-tree-leaf-with-other "+-> "
          gnus-sum-thread-tree-single-leaf "\\-> "))
  ;; Gnus viene incluido en Emacs: no lleva `:ensure'.
  :setq
  ;; Servidor Usenet principal (Eweka): NNTP sobre TLS en el puerto 563.
  ;; Las credenciales se leen de ~/.authinfo  ->  machine news.eweka.nl
  (gnus-select-method . '(nntp "news.eweka.nl"
                               (nntp-port-number 563)
                               (nntp-open-connection-function
                                nntp-open-tls-stream)))
  ;; Almacén local (nnml) para archivar/guardar artículos y borradores.
  (gnus-secondary-select-methods . '((nnml "")))
  ;; El fichero `active' de un proveedor completo trae decenas de miles de
  ;; grupos: con `some' sólo se consultan los grupos suscritos y el arranque
  ;; es rápido. Para explorar el catálogo completo una vez, pon `all' y usa
  ;; `U' (gnus-browse-unsubscribed-groups) o `A A' (listar todos los grupos).
  (gnus-read-active-file . 'some)
  ;; Con `some' no hay lista de la que deducir grupos nuevos; evita que Gnus
  ;; pregunte en cada arranque.
  (gnus-check-new-newsgroups . nil)
  ;; Oculta (expulsa del resumen) los artículos con puntuación < -999, es decir,
  ;; los que casan con las reglas de spam de ~/News/all.SCORE. Sin esto, Gnus
  ;; sólo los marcaría como leídos.
  (gnus-summary-expunge-below . -999)
  ;; Árbol de hilos con glifos de dibujo de líneas (estilo kremvax). Todos
  ;; miden 2 columnas para que las guías de los distintos niveles cuadren.
  ;; La raíz lleva `▸ '; `""' (cadena vacía, no nil) quita el glifo en los
  ;; hilos de un solo artículo.
  (gnus-sum-thread-tree-root . "▸ ")
  (gnus-sum-thread-tree-false-root . "")
  (gnus-sum-thread-tree-single-indent . "")
  (gnus-sum-thread-tree-vertical . "│ ")
  (gnus-sum-thread-tree-indent . "  ")
  (gnus-sum-thread-tree-leaf-with-other . "├─")
  (gnus-sum-thread-tree-single-leaf . "└─")
  ;; Entrar en un grupo con todos los hilos plegados: sólo se ven las raíces
  ;; (con asunto y `▸ '); `TAB' abre/cierra el subárbol de la raíz actual.
  (gnus-thread-hide-subtree . t)
  ;; Línea del resumen: marcas (siempre lo primero, Gnus fija ahí sus
  ;; columnas), edad o fecha del artículo, árbol de hilos, autor y asunto
  ;; (éste sólo se ve en la raíz del hilo; los hijos van con `%s' vacío).
  ;; Columnas: %U%R%z marcas | %-10,10u&age; edad o fecha | %B árbol |
  ;; %-18,18n autor | %s asunto (vacío en los hijos: `%s' lo pone Gnus).
  ;; Va como cadena literal: `(var . (concat ...))' no es un par con punto
  ;; para el lector de Lisp y leaf lo interpretaría mal.
  (gnus-summary-line-format . "%U%R%z%-10,10u&age; %B %-18,18n %s\n")
  ;; Eweka sólo acepta artículos nuevos por su servidor de posteo aparte
  ;; (`post.eweka.nl'; la ayuda dice puerto 119, pero 563/443 también sirven).
  ;; Se usa TLS en el 563 igual que para la lectura. La entrada de
  ;; ~/.authinfo  ->  machine post.eweka.nl  da las credenciales.
  (gnus-post-method . '(nntp "post.eweka.nl"
                             (nntp-port-number 563)
                             (nntp-open-connection-function
                              nntp-open-tls-stream))))

(leaf rustel-mode
  :load-path backpack-user-dir
  :mode ("\\.\\(?:strudel\\|rustel\\)\\'" . rustel-mode)
  :config
  (with-eval-after-load 'eglot
    (add-to-list 'eglot-server-programs
                 '((rustel-mode :language-id "strudel") .
                   ("rustel" "lsp" "--stdio")))
    (add-hook 'rustel-mode-hook #'eglot-ensure)))

(leaf playerctl
  :ensure t
  :doctor ("playerctl" . ("Command-line utility and library for controlling media players that implement MPRIS" 'required))
  :bind
  (("C-c C-SPC" .	playerctl-play-pause-song)
   ("C-c C-n"	.	playerctl-next-song)
   ("C-c C-p"	.	playerctl-previous-song)
   ("C-c C-f"	.	playerctl-seek-foward)
   ("C-c C-b"	.	playerctl-seek-backward)))

(leaf doom-modeline
  :ensure t
  :global-minor-mode doom-modeline-mode
  :custom-face
  (doom-modeline-bar . '((t (:background "black" :inherit mode-line))))
  :custom
  (doom-modeline-height			.	45)
  (doom-modeline-bar-width		.	0)
  (doom-modeline-enable-word-count	.	t)
  (doom-modeline-env-version		.	t))

(leaf activity-watch-mode
  :ensure (activity-watch-mode :host github :repo "pauldub/activity-watch-mode")
  :global-minor-mode global-activity-watch-mode)

(leaf hl-todo
  :ensure (hl-todo :host github :repo "tarsius/hl-todo")
  :setq
  (hl-todo-keyword-faces . '(("TODO"  . "#FF0000")
			     ("FIXME" . "#ff0080")
			     ("NOTE"  . "#00FF00")
			     ("HACK"  . "#ffff00")))
  :global-minor-mode global-hl-todo-mode)

(leaf org-super-agenda
  :doc "Agrupa los ítems de la agenda de Org en secciones"
  :url "https://github.com/alphapapa/org-super-agenda"
  :when (gearp! :editing org)
  ;; Carga Org al requerirse, así que se difiere a que exista `org-agenda'
  ;; (la primera vez que se invoca la agenda). `:ensure' se expande antes de
  ;; `:after': el paquete se encola igual y sólo se difiere la configuración.
  :after org-agenda
  :ensure (org-super-agenda :host github :repo "alphapapa/org-super-agenda"
                            :ref "fb20ad9c8a9705aa05d40751682beae2d094e0fe")
  :require org-super-agenda
  :setq
  (org-super-agenda-groups
   . '((:discard (:todo ("FINALIZADO" "DELEGADO" "DETENIDO"
                        "OKAY" "SÍ" "NO" "NOTE")))
       (:name "Citas"           :time-grid t)
       (:name "Vencido"         :deadline past)
       (:name "Para hoy"        :scheduled today :deadline today)
       (:name "Prioridad A"     :priority "A")
       (:name "Próximos 7 días" :scheduled future :deadline future)
       (:name "En verificación" :todo "VERIFICAR")
       (:name "Esperando"       :todo "ESPERAR")
       (:name "Pendiente"       :todo "PENDIENTE")))
  :config
  (org-super-agenda-mode 1))

(leaf multiple-cursors
  :doc "Varios cursores: editar a la vez todas las coincidencias"
  :url "https://github.com/magnars/multiple-cursors.el"
  :ensure t
  :setq
  (mc/list-file . `,(expand-file-name "mc-lists.el" backpack-state-dir))
  ;; Todo bajo C-c v: en `emacsclient -nw' no llegan C->, C-<, C-S-c ni C-'.
  ;; Se sale con C-g o <return>; para un salto de línea dentro del modo: C-j.
  ;; Para martillar: C-c v n repetido, o C-c v m y luego las flechas.
  :bind
  (("C-c v n" . mc/mark-next-like-this)
   ("C-c v p" . mc/mark-previous-like-this)
   ("C-c v w" . mc/mark-next-like-this-word)
   ("C-c v a" . mc/mark-all-like-this)
   ("C-c v d" . mc/mark-all-dwim)
   ("C-c v m" . mc/mark-more-like-this-extended)
   ("C-c v s" . mc/skip-to-next-like-this)
   ("C-c v u" . mc/unmark-next-like-this)
   ("C-c v e" . mc/edit-lines)
   ("C-c v b" . mc/edit-beginnings-of-lines)
   ("C-c v f" . mc/edit-ends-of-lines)
   ("C-c v i" . mc/insert-numbers)
   ("C-c v v" . mc/vertical-align-with-space)
   ("C-c v h" . mc-hide-unmatched-lines-mode)
   ("C-c v r" . set-rectangular-region-anchor)
   ("C-c v o" . mc/sort-regions)
   ("C-c v R" . mc/reverse-regions)
   ("C-S-<mouse-1>" . mc/add-cursor-on-click)))
