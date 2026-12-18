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
