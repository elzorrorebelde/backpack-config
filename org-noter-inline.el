;;; org-noter-inline.el --- Anclas `noter:' inline para org-noter -*- lexical-binding: t; -*-

;;; Commentary:
;; Extiende `org-noter' para permitir anotaciones inline sin encabezados.
;;
;; Cada anotación es un link Org de tipo `noter' cuya descripción visible es
;; `⚓'.  El path del link guarda la página y (si se subrayó texto) la
;; coordenada vertical del primer rectángulo del resaltado:
;;
;;   [[noter:2++0.4681][⚓]] texto redactado por el usuario
;;
;; Al presionar `I' en el buffer del PDF se inserta solo el ancla en el punto
;; actual del buffer de notas, sin preguntar título ni insertar cita.  El
;; resaltado visual del PDF sigue viviendo como anotación del PDF.
;;
;; La navegación de org-noter (`C-M-.', `C-M-n', `C-M-p', `M-.', `M-n',
;; `M-p') se extiende con un iterador unificado que mezcla encabezados con
;; localización y anclas `noter:'.

;;; Code:

(require 'cl-lib)
(require 'subr-x)

(declare-function pdf-highlight-p "org-noter-pdf")
(declare-function pdf-highlight-page "org-noter-pdf")
(declare-function pdf-highlight-coords "org-noter-pdf")
(declare-function org-noter--get-highlight-location "org-noter-core")
(declare-function org-noter--add-highlight-hook "org-noter-core")
(declare-function org-noter--doc-approx-location "org-noter-core")
(declare-function org-noter--doc-goto-location "org-noter-core")
(declare-function org-noter--get-doc-window "org-noter-core")
(declare-function org-noter--get-notes-window "org-noter-core")
(declare-function org-noter--parse-root "org-noter-core")
(declare-function org-noter--parse-location-property "org-noter-core")
(declare-function org-noter--session-notes-buffer "org-noter-core")
(declare-function org-noter--session-property-text "org-noter-core")
(declare-function org-noter--session-level "org-noter-core")
(declare-function org-noter--session-num-notes-in-view "org-noter-core")
(declare-function org-noter--session-p "org-noter-core")
(declare-function org-noter--note-search-no-recurse "org-noter-core")
(declare-function org-noter--relative-position-to-view "org-noter-core")
(declare-function org-noter--compare-locations "org-noter-core")
(declare-function org-noter--focus-notes-region "org-noter-core")
(declare-function org-noter--valid-session "org-noter-core")
(declare-function org-noter--get-containing-element "org-noter-core")
(declare-function org-noter--view-info-notes "org-noter-core")
(declare-function org-noter--view-info-regions "org-noter-core")
(declare-function org-noter--doc-file-property "org-noter-core")
(declare-function org-noter--get-location-page "org-noter-core")
(declare-function org-noter--get-location-top "org-noter-core")
(declare-function make-org-noter--view-info "org-noter-core")
(defvar org-noter-highlight-selected-text)
(defvar org-noter-doc-mode)
(defvar org-noter-doc-mode-map)
(defvar org-noter--session)
(defvar org-noter--inhibit-location-change-handler)

(defgroup backpack-org-noter-inline nil
  "Anclas inline para `org-noter'."
  :group 'org-noter)

(defcustom backpack-org-noter-inline-anchor "⚓"
  "Descripción visible de las anclas inline de `org-noter'."
  :group 'backpack-org-noter-inline
  :type 'string)

(defface backpack-org-noter-inline-anchor-face
  '((t :inherit org-link))
  "Cara de las anclas inline de `org-noter'."
  :group 'backpack-org-noter-inline)

(defvar backpack-org-noter-inline--inhibit nil
  "Si es no-nil, ignorar las anclas inline.
Se usa mientras `org-noter-insert-note' busca referencias para insertar
un encabezado, para que las anclas no interfieran con ese flujo.")

;;; Utilidades de path/localización

(defun backpack-org-noter-inline--parse-location (value)
  "Interpretar VALUE como path `noter:' o propiedad de localización.
Devuelve un cons (PAGE . TOP) o nil si no es una localización válida."
  (when (stringp value)
    (let ((s (string-trim value)))
      (cond
       ((string-match "\\`\\([0-9]+\\)\\+\\+\\([0-9]*\\.?[0-9]+\\)\\'" s)
        (cons (string-to-number (match-string 1 s))
              (string-to-number (match-string 2 s))))
       ((string-match "\\`\\([0-9]+\\)\\'" s)
        (cons (string-to-number (match-string 1 s)) 0.0))
       (t
        (let ((v (ignore-errors (car (read-from-string s)))))
           (cond
           ((and (consp v) (integerp (car v)))
            (cond
             ((numberp (cdr v)) (cons (car v) (float (cdr v))))
             ((and (consp (cdr v))
                   (numberp (cadr v))
                   (numberp (cddr v)))
              (cons (car v) (float (cadr v))))
             ((and (consp (cdr v))
                   (numberp (cadr v))
                   (consp (cddr v))
                   (numberp (caddr v)))
              (cons (car v) (float (cadr v))))))
           ((integerp v) (cons v 0.0)))))))))

(defun backpack-org-noter-inline--format-path (page top)
  "Formatear PAGE y TOP como path de link `noter:'."
  (if (and (numberp top) (> top 0))
      (format "%d++%.4f" page top)
    (format "%d" page)))

(defun backpack-org-noter-inline--noter-link-p (element)
  "Devolver no-nil si ELEMENT es un link Org de tipo `noter'."
  (and element
       (eq (org-element-type element) 'link)
       (equal (org-element-property :type element) "noter")))

(defun backpack-org-noter-inline--link-path (element)
  "Path del link `noter:' ELEMENT."
  (when (backpack-org-noter-inline--noter-link-p element)
    (org-element-property :path element)))

(defun backpack-org-noter-inline--link-location (element)
  "Localización (PAGE . TOP) del link `noter:' ELEMENT."
  (when-let* ((path (backpack-org-noter-inline--link-path element)))
    (backpack-org-noter-inline--parse-location path)))

(defun backpack-org-noter-inline--highlight-top (highlight)
  "Extraer la coordenada vertical (top) del resaltado HL."
  (when (and highlight
             (fboundp 'pdf-highlight-p)
             (pdf-highlight-p highlight))
    (let* ((coords (pdf-highlight-coords highlight))
           (edges (cond
                   ((and (consp coords) (integerp (car coords))) (cdr coords))
                   ((listp coords) coords)
                   (t nil)))
           (first (car-safe edges)))
      (cond
       ((and (listp first) (numberp (nth 1 first))) (nth 1 first))
       ((numberp first) first)
       (t nil)))))

(defun backpack-org-noter-inline--current-location ()
  "Devolver la localización actual del PDF como plist.
Incluye :page, :top y :highlight (estructura `pdf-highlight' o nil)."
  (let* ((highlight (ignore-errors (org-noter--get-highlight-location)))
         (page nil)
         (top nil))
    (if (and highlight
             (fboundp 'pdf-highlight-p)
             (pdf-highlight-p highlight))
        (setq page (pdf-highlight-page highlight)
              top (backpack-org-noter-inline--highlight-top highlight))
      (let ((loc (org-noter--doc-approx-location)))
        (setq page (org-noter--get-location-page loc)
              top (org-noter--get-location-top loc))))
    (list :page page :top top :highlight highlight)))

;;; Link `noter:'

(defun backpack-org-noter-inline--help-echo (help)
  "Texto de ayuda para un link `noter:' (recibe HELP por defecto)."
  (let* ((element (ignore-errors (org-element-context)))
         (loc (and (backpack-org-noter-inline--noter-link-p element)
                   (backpack-org-noter-inline--link-location element))))
    (if loc
        (format "Ancla org-noter: página %d" (car loc))
      help)))

(defun backpack-org-noter-inline--follow (path _arg)
  "Abrir el PDF en la localización indicada por PATH (link `noter:')."
  (let ((location (backpack-org-noter-inline--parse-location path)))
    (unless location
      (user-error "Ancla noter inválida: %s" path))
    (if (org-noter--valid-session org-noter--session)
        (let ((window (org-noter--get-doc-window)))
          (org-noter--doc-goto-location location)
          (when (window-live-p window)
            (select-window window)))
      (user-error "No hay una sesión de org-noter activa"))))

;;; Inserción inline (`I' en el buffer del PDF)

;;;###autoload
(defun backpack-org-noter-inline-insert ()
  "Insertar solo un ancla `⚓' para la selección actual del PDF.
No pregunta título, no inserta encabezado ni cita y no abre el minibuffer.
El cursor queda justo después del ancla en la ventana de notas para que el
usuario redacte el párrafo."
  (interactive)
  (org-noter--with-valid-session
   (let* ((session org-noter--session)
          (notes-window (org-noter--get-notes-window 'force))
          (doc-window (org-noter--get-doc-window))
          (notes-buffer (org-noter--session-notes-buffer session))
          (loc-info (backpack-org-noter-inline--current-location))
          (page (plist-get loc-info :page))
          (top (plist-get loc-info :top))
          (highlight (plist-get loc-info :highlight)))
     (unless (integerp page)
       (user-error "No se pudo determinar la página actual del PDF"))
     (unless (window-live-p notes-window)
       (user-error "No hay ventana de notas para insertar el ancla"))
     (let* ((path (backpack-org-noter-inline--format-path page top))
            (anchor (format "[[noter:%s][%s]] "
                            path backpack-org-noter-inline-anchor)))
       (select-frame-set-input-focus (window-frame notes-window))
       (select-window notes-window)
       (with-current-buffer notes-buffer
         (insert anchor)
         (when (fboundp 'org-noter--session-num-notes-in-view)
           (setf (org-noter--session-num-notes-in-view session)
                 (1+ (or (org-noter--session-num-notes-in-view session) 0)))))
       ;; Resaltar el texto seleccionado en el PDF (si corresponde).
       (when (and highlight
                  org-noter-highlight-selected-text
                  (window-live-p doc-window))
         (with-selected-window doc-window
           (run-hook-with-args-until-success
            'org-noter--add-highlight-hook major-mode highlight)))
       ;; Dejar el foco y el punto en las notas, listo para redactar.
       (select-frame-set-input-focus (window-frame notes-window))
       (select-window notes-window)))))

;;; Iterador unificado de notas (encabezados + links `noter:')

(cl-defstruct (backpack-org-noter-inline--note
               (:constructor backpack-org-noter-inline--make-note
                (element location kind begin end)))
  element location kind begin end)

(defun backpack-org-noter-inline--collect-notes (contents session)
  "Recolectar notas de CONTENTS en orden del buffer.
Incluye encabezados con propiedad de localización y links `noter:'.
Respeta `ignore-until-level' de encabezados con otro :NOTER_DOCUMENT:.
SESSION se usa para comparar el documento emparentado."
  (let (notes ignore-until-level)
    (org-element-map contents '(headline link)
      (lambda (element)
        (pcase (org-element-type element)
          ('headline
           (let ((level (org-element-property :level element))
                 (doc-file (org-noter--doc-file-property element))
                 (location (org-noter--parse-location-property element)))
             (when (and ignore-until-level
                        (<= level ignore-until-level))
               (setq ignore-until-level nil))
             (unless ignore-until-level
               (if (and doc-file
                        (not (string= doc-file
                                      (org-noter--session-property-text session))))
                   (setq ignore-until-level level)
                 (when location
                   (push (backpack-org-noter-inline--make-note
                          element location 'headline
                          (org-element-property :begin element)
                          (org-element-property :end element))
                         notes))))))
          ('link
           (when (and (not ignore-until-level)
                      (backpack-org-noter-inline--noter-link-p element))
             (let ((location (backpack-org-noter-inline--link-location element)))
               (when location
                 (push (backpack-org-noter-inline--make-note
                        element location 'link
                        (org-element-property :begin element)
                        (org-element-property :end element))
                       notes)))))))
      nil nil nil)
    (nreverse notes)))

(defun backpack-org-noter-inline--session-notes ()
  "Devolver todas las notas del subárbol de la sesión actual."
  (org-noter--with-valid-session
   (let ((session org-noter--session))
     (with-current-buffer (org-noter--session-notes-buffer session)
       (let* ((root (org-noter--parse-root))
              (contents (if (= 0 (org-noter--session-level session))
                            (org-element-contents (org-element-property :parent root))
                          (org-element-contents root))))
         (backpack-org-noter-inline--collect-notes contents session))))))

(defun backpack-org-noter-inline--link-region (link)
  "Región (BEGIN . END) del párrafo que contiene el link LINK."
  (let ((parent (org-element-property :parent link)))
    (cond
     ((and parent (eq (org-element-type parent) 'paragraph))
      (cons (org-element-property :begin parent)
            (org-element-property :end parent)))
     ((and (org-noter--valid-session org-noter--session)
           (org-noter--session-notes-buffer org-noter--session))
      (with-current-buffer (org-noter--session-notes-buffer org-noter--session)
        (save-excursion
          (goto-char (org-element-property :begin link))
          (let ((element (org-element-at-point)))
            (if (and element (eq (org-element-type element) 'paragraph))
                (cons (org-element-property :begin element)
                      (org-element-property :end element))
              (cons (org-element-property :begin link)
                    (org-element-property :end link)))))))
     (t (cons (org-element-property :begin link)
              (org-element-property :end link))))))

;;; Hooks de localización / containing element

(defun backpack-org-noter-inline--get-location-property (element)
  "Propiedad de localización para el link `noter:' ELEMENT."
  (when (backpack-org-noter-inline--noter-link-p element)
    (let* ((location (backpack-org-noter-inline--link-location element))
           (page (car-safe location))
           (top (cdr-safe location)))
      (when page
        (if (and (numberp top) (> top 0))
            (format "(%d . %s)" page (number-to-string top))
          (format "%d" page))))))

(defun backpack-org-noter-inline--parse-location-property (property)
  "Parsear una propiedad de localización o path `noter:' PROPERTY."
  (when (stringp property)
    (backpack-org-noter-inline--parse-location property)))

(defun backpack-org-noter-inline--check-location-property (property)
  "Validar una propiedad de localización o path `noter:' PROPERTY."
  (when (stringp property)
    (and (backpack-org-noter-inline--parse-location property) t)))

(defun backpack-org-noter-inline--get-containing-link (&optional _include-root)
  "Devolver el link `noter:' bajo el punto o en su párrafo contenedor."
  (when (derived-mode-p 'org-mode)
    (org-with-wide-buffer
     (let* ((point (point))
            (ctx (ignore-errors (org-element-context))))
       (cond
        ((backpack-org-noter-inline--noter-link-p ctx) ctx)
        (t
         (let ((paragraph
                (cond
                 ((and ctx (eq (org-element-type ctx) 'paragraph)) ctx)
                 ((and ctx (eq (org-element-type ctx) 'link))
                  (let ((parent (org-element-property :parent ctx)))
                    (and parent
                         (eq (org-element-type parent) 'paragraph)
                         parent)))
                 (t nil))))
           (when paragraph
             (let ((begin (org-element-property :begin paragraph))
                   (end (org-element-property :end paragraph))
                   (best nil))
               (when (and begin end)
                 (let ((tree (save-restriction
                               (narrow-to-region begin end)
                               (org-element-parse-buffer 'object))))
                   (org-element-map tree 'link
                     (lambda (link)
                       (when (and (backpack-org-noter-inline--noter-link-p link)
                                  (<= (org-element-property :begin link) point)
                                  (or (not best)
                                      (> (org-element-property :begin link)
                                         (org-element-property :begin best))))
                         (setq best link)))
                     nil nil nil)
                   (unless best
                     (org-element-map tree 'link
                       (lambda (link)
                         (when (and (not best)
                                    (backpack-org-noter-inline--noter-link-p link))
                           (setq best link)))
                       nil nil nil))))
               best)))))))))

;;; Advices de integración con org-noter

(defun backpack-org-noter-inline--get-view-info-advice (orig view &optional new-location)
  "Añadir anclas `noter:' al resultado de `org-noter--get-view-info'."
  (let ((info (funcall orig view new-location)))
    (if (or (null info)
            backpack-org-noter-inline--inhibit)
        info
      (let* ((session org-noter--session)
             (records (backpack-org-noter-inline--session-notes))
             (inside
              (cl-loop for record in records
                       when (and (eq (backpack-org-noter-inline--note-kind record) 'link)
                                 (eq (org-noter--relative-position-to-view
                                      (backpack-org-noter-inline--note-location record)
                                      view)
                                     'inside))
                       collect record)))
        (if (null inside)
            info
          (let ((anchor-notes
                 (mapcar (lambda (record)
                           (cons (backpack-org-noter-inline--note-element record)
                                 nil))
                         inside))
                (anchor-regions
                 (mapcar (lambda (record)
                           (backpack-org-noter-inline--link-region
                            (backpack-org-noter-inline--note-element record)))
                         inside)))
            (setf (org-noter--view-info-notes info)
                  (sort (append (org-noter--view-info-notes info) anchor-notes)
                        (lambda (a b)
                          (< (org-element-property :begin (car a))
                             (org-element-property :begin (car b))))))
            (setf (org-noter--view-info-regions info)
                  (sort (append (org-noter--view-info-regions info) anchor-regions)
                        (lambda (a b) (< (car a) (car b)))))
            (when (fboundp 'org-noter--session-num-notes-in-view)
              (setf (org-noter--session-num-notes-in-view session)
                    (length (org-noter--view-info-notes info))))
            info))))))

(defun backpack-org-noter-inline--inhibit-advice (orig &rest args)
  "Ejecutar ORIG ignorando anclas inline mientras se crea un encabezado."
  (let ((backpack-org-noter-inline--inhibit t))
    (apply orig args)))

(defun backpack-org-noter-inline--get-properties-end-advice (orig ast &optional force-trim)
  "Para un link `noter:' devolver su inicio como fin de propiedades."
  (if (backpack-org-noter-inline--noter-link-p ast)
      (org-element-property :begin ast)
    (funcall orig ast force-trim)))

(defun backpack-org-noter-inline--show-note-entry-advice (orig session note)
  "Mostrar un link `noter:' como entrada de nota; delegar para encabezados."
  (if (backpack-org-noter-inline--noter-link-p note)
      (let ((buffer (and (org-noter--session-p session)
                         (org-noter--valid-session session)
                         (org-noter--session-notes-buffer session))))
        (if buffer
            (with-current-buffer buffer
              (save-excursion
                (goto-char (org-element-property :begin note))
                (org-fold-show-set-visibility t)))
          (save-excursion
            (goto-char (org-element-property :begin note))
            (org-fold-show-set-visibility t))))
    (funcall orig session note)))

(defun backpack-org-noter-inline--make-view-info-advice (orig session element)
  "Crear view-info de una sola nota para links `noter:'."
  (if (backpack-org-noter-inline--noter-link-p element)
      (make-org-noter--view-info
       :notes (list (cons element nil))
       :regions (list (backpack-org-noter-inline--link-region element)))
    (funcall orig session element)))

;;; Navegación unificada

(defun backpack-org-noter-inline-sync-prev-note ()
  "Ir a la nota anterior (encabezado o ancla `noter:')."
  (interactive)
  (org-noter--with-selected-notes-window
   "No notes window exists"
   (let ((org-noter--inhibit-location-change-handler t)
         (current (org-noter--get-containing-element))
         (current-begin nil)
         previous)
     (when current
       (setq current-begin (org-element-property :begin current)))
     (when current-begin
       (dolist (note (backpack-org-noter-inline--session-notes))
         (when (< (backpack-org-noter-inline--note-begin note) current-begin)
           (setq previous note))))
     (if previous
         (progn
           (org-noter--doc-goto-location
            (backpack-org-noter-inline--note-location previous))
           (org-noter--focus-notes-region
            (org-noter--make-view-info-for-single-note
             session (backpack-org-noter-inline--note-element previous))))
       (user-error "There is no previous note"))))
  (select-window (org-noter--get-doc-window)))

(defun backpack-org-noter-inline-sync-next-note ()
  "Ir a la siguiente nota (encabezado o ancla `noter:')."
  (interactive)
  (org-noter--with-selected-notes-window
   "No notes window exists"
   (let ((org-noter--inhibit-location-change-handler t)
         (point (point))
         next)
     (dolist (note (backpack-org-noter-inline--session-notes))
       (when (and (not next)
                  (> (backpack-org-noter-inline--note-begin note) point))
         (setq next note)))
     (if next
         (progn
           (org-noter--doc-goto-location
            (backpack-org-noter-inline--note-location next))
           (org-noter--focus-notes-region
            (org-noter--make-view-info-for-single-note
             session (backpack-org-noter-inline--note-element next))))
       (user-error "There is no next note"))))
  (select-window (org-noter--get-doc-window)))

(defun backpack-org-noter-inline-sync-prev-page-or-chapter ()
  "Mostrar la página o capítulo anterior que tenga notas."
  (interactive)
  (org-noter--with-valid-session
   (let ((this-location (org-noter--doc-approx-location 0))
         (notes (backpack-org-noter-inline--session-notes))
         target-location)
     (org-noter--get-notes-window 'force)
     (dolist (note notes)
       (let ((location (backpack-org-noter-inline--note-location note)))
         (when (and (org-noter--compare-locations '< location this-location)
                    (org-noter--compare-locations '>f location target-location))
           (setq target-location location))))
     (org-noter--get-notes-window 'force)
     (select-window (org-noter--get-doc-window))
     (if target-location
         (org-noter--doc-goto-location target-location)
       (user-error "There are no more previous pages or chapters with notes")))))

(defun backpack-org-noter-inline-sync-next-page-or-chapter ()
  "Mostrar la página o capítulo siguiente que tenga notas."
  (interactive)
  (org-noter--with-valid-session
   (let ((this-location (org-noter--doc-approx-location most-positive-fixnum))
         (notes (backpack-org-noter-inline--session-notes))
         target-location)
     (dolist (note notes)
       (let ((location (backpack-org-noter-inline--note-location note)))
         (when (and (org-noter--compare-locations '> location this-location)
                    (org-noter--compare-locations '< location target-location))
           (setq target-location location))))
     (org-noter--get-notes-window 'force)
     (select-window (org-noter--get-doc-window))
     (if target-location
         (org-noter--doc-goto-location target-location)
       (user-error "There are no more following pages or chapters with notes")))))

;;; Integración de atajos y carga

(defun backpack-org-noter-inline--doc-mode-hook ()
  "Dar prioridad a `org-noter-doc-mode-map' mientras el modo esté activo.
Así `I' gana sobre `pdf-misc-display-metadata' de `pdf-misc-minor-mode-map'."
  (setq-local minor-mode-overriding-map-alist
              (assq-delete-all 'org-noter-doc-mode
                               minor-mode-overriding-map-alist))
  (when org-noter-doc-mode
    (push (cons 'org-noter-doc-mode org-noter-doc-mode-map)
          minor-mode-overriding-map-alist)))

(with-eval-after-load 'org-noter
  (org-link-set-parameters "noter"
                           :follow #'backpack-org-noter-inline--follow
                           :face 'backpack-org-noter-inline-anchor-face
                           :help-echo #'backpack-org-noter-inline--help-echo)

  (add-hook 'org-noter--get-containing-element-hook
            #'backpack-org-noter-inline--get-containing-link -90)
  (add-hook 'org-noter--get-location-property-hook
            #'backpack-org-noter-inline--get-location-property 90)
  (add-hook 'org-noter--parse-location-property-hook
            #'backpack-org-noter-inline--parse-location-property 90)
  (add-hook 'org-noter--check-location-property-hook
            #'backpack-org-noter-inline--check-location-property 90)

  (advice-add 'org-noter--get-view-info :around
              #'backpack-org-noter-inline--get-view-info-advice)
  (advice-add 'org-noter-insert-note :around
              #'backpack-org-noter-inline--inhibit-advice)
  (advice-add 'org-noter--get-properties-end :around
              #'backpack-org-noter-inline--get-properties-end-advice)
  (advice-add 'org-noter--show-note-entry :around
              #'backpack-org-noter-inline--show-note-entry-advice)
  (advice-add 'org-noter--make-view-info-for-single-note :around
              #'backpack-org-noter-inline--make-view-info-advice)
  (advice-add 'org-noter-sync-prev-note :override
              #'backpack-org-noter-inline-sync-prev-note)
  (advice-add 'org-noter-sync-next-note :override
              #'backpack-org-noter-inline-sync-next-note)
  (advice-add 'org-noter-sync-prev-page-or-chapter :override
              #'backpack-org-noter-inline-sync-prev-page-or-chapter)
  (advice-add 'org-noter-sync-next-page-or-chapter :override
              #'backpack-org-noter-inline-sync-next-page-or-chapter)

  (define-key org-noter-doc-mode-map (kbd "I")
              #'backpack-org-noter-inline-insert)
  (add-hook 'org-noter-doc-mode-hook
            #'backpack-org-noter-inline--doc-mode-hook))

(provide 'org-noter-inline)
;;; org-noter-inline.el ends here
