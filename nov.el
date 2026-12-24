;;; nov.el --- Lectura de EPUB con nov.el -*- lexical-binding: t; no-byte-compile: t; -*-

;; Paquete y modo configurados en packages.el (`leaf nov'): asocia los
;; .epub con `nov-mode', desactiva el relleno fijo (`nov-text-width' = t)
;; y activa `visual-line-mode' en `nov-mode-hook'.
;;
;; Los enlaces `nov:' de Org, imenu (tabla de contenidos), marcadores y
;; `recentf'/`save-place' los registra nov.el por sí mismo al cargarse.
;; calibredb abre los EPUB con `find-file', que ya despacha a `nov-mode'.

;; Lectura centrada: mismos márgenes que Org (olivetti-body-width global
;; configurado en org.el).  olivetti-mode enciende además visual-line-mode.
(add-hook 'nov-mode-hook #'olivetti-mode)

;; Resaltados con org-remark (integración org-remark-nov): los activa la
;; banderilla `nov' del gear `:tools org-remark' en init.el.

;; org-noter: reconocer EPUB abiertos con nov y cargar sus métodos.
;; Se hace al cargar org-noter para no depender del orden en que el gear
;; de Org de Backpack fija `org-noter-supported-modes'.
(with-eval-after-load 'org-noter
  (add-to-list 'org-noter-supported-modes 'nov-mode)
  (require 'org-noter-nov))
