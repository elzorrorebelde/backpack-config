;;; ui.el --- Ajustes visuales personales -*- lexical-binding: t; no-byte-compile: t; -*-

;; La mode-line comparte el fondo del buffer (sin "costura" visible) y lleva
;; una línea de acento de 1px en el borde superior, como en la captura.

(defun zorro/--theme-attr (face attr)
  "Color ATTR de FACE tomado del tema activo, o nil.
`face-attribute' devuelve `unspecified' en sesiones sin frame gráfico (p. ej.
el daemon), así que en ese caso se mira la especificación del tema."
  (let ((value (face-attribute face attr nil t)))
    (if (and (stringp value)
             (not (string-prefix-p "unspecified" value)))
        value
      (cl-labels ((walk (node)
                    (cond
                     ((null node) nil)
                     ((and (consp node) (stringp (plist-get node attr)))
                      (plist-get node attr))
                     ((consp node)
                      (or (walk (car node)) (walk (cdr node)))))))
        (walk (get face 'theme-face))))))

(defun zorro/mode-line-seamless (&rest _)
  "Igualar el fondo de la mode-line al del buffer y poner una línea de acento.
El acento sale del tema activo para que siga funcionando al cambiar de tema."
  (let* ((bg (zorro/--theme-attr 'default :background))
         (fg (zorro/--theme-attr 'mode-line :foreground))
         (accent (or (zorro/--theme-attr 'mode-line-emphasis :foreground)
                     (zorro/--theme-attr 'mode-line-buffer-id :foreground)))
         (dim (zorro/--theme-attr 'mode-line-inactive :foreground)))
    (when (and (stringp bg) (not (string-prefix-p "unspecified" bg)))
      (set-face-attribute 'mode-line nil
                          :background bg
                          :foreground fg
                          :overline accent
                          :box nil)
      (set-face-attribute 'mode-line-inactive nil
                          :background bg
                          :overline dim
                          :box nil))))

;; Reaplicar cada vez que se (re)carga un tema.
(add-hook 'after-enable-theme-hook #'zorro/mode-line-seamless)
;; Y una vez al arrancar, por si el tema ya estaba activo.
(add-hook 'window-setup-hook #'zorro/mode-line-seamless)
(add-hook 'after-init-hook #'zorro/mode-line-seamless)

;;; ui.el ends here
