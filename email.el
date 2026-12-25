(with-eval-after-load "mu4e-query"
  (setq email-query-one-of '(one-of "emacs-devel@gnu.org"
				    "help-gnu-emacs@gnu.org"
				    "mu-discuss@googlegroups.com"
				    "golang-nuts@googlegroups.com"
				    "python-list@python.org"))
  (setq email-query-mailing-lists  `(contact ,email-query-one-of))
  (setq email-query-maildir-trash  '(or (flag trashed) (maildir ("/.*\\/Trash/"))))

  ;; (man "mu-query") -- para saber más sobre las consultas con mu
  (setq mu4e-bookmarks
	`(
	  ;; Bridge está en modo "Split addresses": cada dirección de Proton es
	  ;; una cuenta mbsync aparte. Este marcador une todas las bandejas.
	  (:name "bandeja de entrada unificado"
		 :key ?i
		 :query ,(mu4e-make-query
			   `(and (maildir (one-of
					   "/principal/Inbox"
					   "/hey/Inbox"
					   "/pmme/Inbox"
					   "/protonmail/Inbox"
					   "/protonme/Inbox"
					   "/deshackra/Inbox"
					   "/gmail/Inbox"
					   "/yahoo/Inbox"))
				 (not ,email-query-mailing-lists))))
	  (:name "Sin leer"
		 :key ?u
		 :query ,(mu4e-make-query `(and (flag unread) (not ,email-query-maildir-trash) (not ,email-query-mailing-lists))))
	  (:name "Listas de correo"
		 :key ?l
		 :query ,(mu4e-make-query `(and (flag unread) (not ,email-query-maildir-trash) ,email-query-mailing-lists)))
	  (:name "Marcado"
		 :key ?f
		 :query ,(mu4e-make-query '(flag flagged)))
	  (:name "Correos de hoy"
		 :key ?t
		 :query ,(mu4e-make-query `(and (date (today .. now)) (not ,email-query-mailing-lists)))))))

(with-eval-after-load "mu4e"
  (setq mu4e-get-mail-command "mbsync-safe --all") ;; descarga y sube correos con flock
  (setq mu4e-update-interval nil) ;; quiero manejar el correo de manera manual

  (setq mu4e-headers-date-format "%b %d, %Y")
  (setq mu4e-headers-time-format "%b %d, %H:%M")

  (setq mu4e-contexts
	`(,(backpack/mu4e-easy-context
	    :c-name "principal"
	    :maildir "principal"
	    :mail "jorge@esavara.cr"
	    :sig "Jorge Araya\n\nContacto:\n Telegram: t.me/shackra · Signal: Shackra.28")
	  ,(backpack/mu4e-easy-context
	    :c-name  "gmail"
	    :maildir "gmail"
	    :mail    "shackrasislock0@gmail.com"
	    :sent-action delete)
	  ,(backpack/mu4e-easy-context
	    :c-name "yahoo"
	    :maildir "yahoo"
	    :mail "jorgejavieran@yahoo.com.mx")
	  ,(backpack/mu4e-easy-context
	    :c-name "hey"
	    :maildir "hey"
	    :mail "hey@jorgearaya.dev"
	    :sig "Jorge Araya\nFreelance Software Engineer — https://jorgearaya.dev")
	  ,(backpack/mu4e-easy-context
	    :c-name "largo (principal)"
	    :maildir "pmme"
	    :mail "jorgearaya@pm.me")
	  ,(backpack/mu4e-easy-context
	    :c-name "completo (principal)"
	    :maildir "protonmail"
	    :mail "jorgearaya@protonmail.com")
	  ,(backpack/mu4e-easy-context
	    :c-name "me (proton.me, principal)"
	    :maildir "protonme"
	    :mail "jorgearaya@proton.me")
	  ,(backpack/mu4e-easy-context
	    :c-name "deshackra"
	    :maildir "deshackra"
	    :mail "elcorreo@deshackra.com")))

  (defun my/mu4e--html-to-text (html)
    "Convert the HTML string HTML to plain text."
    (with-temp-buffer
      (insert html)
      (goto-char (point-min))
      (while (re-search-forward "<style[^<]*\\(<[^/][^<]*\\)*</style>" nil t)
        (replace-match ""))
      (goto-char (point-min))
      (while (re-search-forward "<[^>]+>" nil t)
        (replace-match " "))
      (goto-char (point-min))
      (while (re-search-forward "&nbsp;\\|&#x200[Aa];\\|&#8202;" nil t)
        (replace-match " "))
      (goto-char (point-min))
      (while (re-search-forward "[ \t\n\r]+" nil t)
        (replace-match " "))
      (buffer-string)))

  (defun my/mu4e--mail-to-text (path)
    "Read email at PATH and return its HTML body as plain text."
    (with-temp-buffer
      (insert-file-contents-literally path)
      (goto-char (point-min))
      (when (re-search-forward "<html" nil t)
        (let ((html-start (match-beginning 0)))
          (quoted-printable-decode-region html-start (point-max))
          (decode-coding-region html-start (point-max) 'utf-8)
          (my/mu4e--html-to-text
           (buffer-substring-no-properties html-start (point-max)))))))

  (defun my/mu4e--parse-wink-amount (raw)
    "Parse a WINK amount string RAW like \"5,446.37\" into a number."
    (string-to-number (replace-regexp-in-string "," "" raw)))

  (defun my/mu4e--extract-bncr (text)
    "Extract voucher data from Banco Nacional email TEXT."
    (let (place when-str amount)
      (when (string-match "realizada en \\(.+?\\) el \\(.+? [ap]\\.m\\.\\)" text)
	(setq place (match-string 1 text)
              when-str (match-string 2 text)))
      (when (string-match "CRC \\([0-9]+\\),\\([0-9]\\{2\\}\\)" text)
	(setq amount (+ (string-to-number (match-string 1 text))
			(/ (string-to-number (match-string 2 text)) 100.0))))
      (when (and place when-str amount)
	(list :type "Compra" :place place :when when-str :amount amount))))

  (defun my/mu4e--extract-wink (text)
    "Extract voucher data from WINK email TEXT."
    (cond
     ;; Purchase
     ((string-match "Monto de la compra: \\([0-9,]+\\.[0-9]\\{2\\}\\)" text)
      (let ((amount (my/mu4e--parse-wink-amount (match-string 1 text)))
            place when-str)
	(when (string-match "Comercio: \\(.+?\\) Fecha" text)
          (setq place (match-string 1 text)))
	(when (string-match "Fecha y hora: \\(.+?\\) (hora" text)
          (setq when-str (match-string 1 text)))
	(when (and place when-str)
          (list :type "Compra" :place place :when when-str :amount amount))))
     ;; Transfer sent
     ((string-match "Monto transferido: \\([0-9,]+\\.[0-9]\\{2\\}\\)" text)
      (let ((amount (my/mu4e--parse-wink-amount (match-string 1 text)))
            place when-str)
	(when (string-match "Nombre del destinatario: \\(.+?\\) Monto" text)
          (setq place (match-string 1 text)))
	(when (string-match "Fecha de la transferencia: \\([0-9/]+\\)" text)
          (setq when-str (match-string 1 text)))
	(when (and place when-str)
          (list :type "Envío" :place place :when when-str :amount amount))))
     ;; Transfer received
     ((string-match "Monto recibido: \\([0-9,]+\\.[0-9]\\{2\\}\\)" text)
      (let ((amount (my/mu4e--parse-wink-amount (match-string 1 text)))
            when-str)
	(when (string-match "Fecha y hora de la transferencia: \\(.+?\\) (hora" text)
          (setq when-str (match-string 1 text)))
	(when when-str
          (list :type "Recibida" :place "SINPE Móvil" :when when-str :amount amount))))))

  (defun my/mu4e--extract-voucher-data (path from)
    "Extract place, date and amount from a bank voucher email at PATH.
FROM is the sender email address, used to select the right parser."
    (when-let* ((text (my/mu4e--mail-to-text path)))
      (cond
       ((string-match "bncr\\.fi\\.cr" from) (my/mu4e--extract-bncr text))
       ((string-match "holawink\\.com" from) (my/mu4e--extract-wink text)))))

  (defun my/mu4e--signed-amount (data)
    "Return amount from DATA, negative for received transfers."
    (let ((amount (plist-get data :amount))
          (type (plist-get data :type)))
      (if (string= type "Recibida") (- amount) amount)))

  (defun my/mu4e-sum-marked-totals ()
    "Sum amounts from marked transaction emails in mu4e-headers.
Purchases and sent transfers add, received transfers subtract."
    (interactive)
    (let ((sum 0)
          (count 0))
      (with-current-buffer (mu4e-get-headers-buffer)
	(mu4e-headers-for-each
	 (lambda (msg)
           (when (mu4e-mark-docid-marked-p (mu4e-message-field msg :docid))
             (when-let* ((path (mu4e-message-field msg :path))
			 (from (plist-get (car (mu4e-message-field msg :from)) :email))
			 (data (my/mu4e--extract-voucher-data path from)))
               (setq sum (+ sum (my/mu4e--signed-amount data))
                     count (1+ count)))))))
      (message "Sum of %d transactions: CRC %.2f" count sum)))

  (defun my/mu4e-voucher-table ()
    "Show org-table with type, place, date, amount from marked transaction emails."
    (interactive)
    (let (rows (total 0))
      (with-current-buffer (mu4e-get-headers-buffer)
	(mu4e-headers-for-each
	 (lambda (msg)
           (when (mu4e-mark-docid-marked-p (mu4e-message-field msg :docid))
             (when-let* ((path (mu4e-message-field msg :path))
			 (from (plist-get (car (mu4e-message-field msg :from)) :email))
			 (data (my/mu4e--extract-voucher-data path from)))
               (let ((signed (my/mu4e--signed-amount data)))
		 (setq total (+ total signed))
		 (push (list (plist-get data :type)
                             (plist-get data :place)
                             (plist-get data :when)
                             (format "%.2f" signed))
                       rows)))))))
      (if (null rows)
          (message "No marked transaction emails found")
	(setq rows (nreverse rows))
	(let ((buf (get-buffer-create "*Voucher Summary*")))
          (with-current-buffer buf
            (erase-buffer)
            (org-mode)
	    (when (and (fboundp 'olivetti-mode) olivetti-mode)
	      (olivetti-mode -1))
            (insert "| Tipo | Lugar | Fecha | Monto (CRC) |\n")
            (insert "|---+---+---+---|\n")
            (dolist (row rows)
              (insert (format "| %s | %s | %s | %s |\n"
                              (nth 0 row) (nth 1 row) (nth 2 row) (nth 3 row))))
            (insert "|---+---+---+---|\n")
            (insert (format "| | | TOTAL | %.2f |\n" total))
            (goto-char (point-min))
            (org-table-align))
          (pop-to-buffer buf))))))

  ;; Resumen de correos marcados con el CLI `pi' ────────────────────────────

  (defgroup my/mu4e-summary nil
    "Resumen de correos marcados en mu4e usando el CLI `pi'."
    :group 'mu4e)

  (defcustom my/mu4e-summary-pi-program (or (executable-find "pi") "pi")
    "Ejecutable de `pi' que redacta el resumen."
    :type 'string
    :group 'my/mu4e-summary)

  (defcustom my/mu4e-summary-pi-args
    '("-p" "-nt" "-nc" "-ne" "--no-session" "--no-mcp")
    "Argumentos con los que se invoca `pi'.
El prompt completo se manda por stdin, así que `pi' no lleva mensaje en
la línea de órdenes.  Por defecto se desactivan herramientas,
extensiones, archivos de contexto (AGENTS.md), sesiones y MCP: sólo
queremos que redacte el resumen."
    :type '(repeat string)
    :group 'my/mu4e-summary)

  (defcustom my/mu4e-summary-model nil
    "Modelo de `pi' a usar, o nil para el modelo por defecto de `pi'."
    :type '(choice (const :tag "Modelo por defecto de pi" nil) string)
    :group 'my/mu4e-summary)

  (defcustom my/mu4e-summary-max-messages 30
    "Número máximo de correos marcados que se resumen.
Si hay más marcados, se usan los más recientes."
    :type 'natnum
    :group 'my/mu4e-summary)

  (defcustom my/mu4e-summary-max-chars 4000
    "Máximo de caracteres del cuerpo de cada correo que se envía a `pi'."
    :type 'natnum
    :group 'my/mu4e-summary)

  (defcustom my/mu4e-summary-side-width 0.45
    "Ancho de la ventana lateral del resumen, como fracción del marco."
    :type 'number
    :group 'my/mu4e-summary)

  (defcustom my/mu4e-summary-mark-read t
    "Si es no-nil, marcar como leídos los correos que se resumen."
    :type 'boolean
    :group 'my/mu4e-summary)

  (defun my/mu4e--run-view (path &optional html)
    "Run `mu view' on the message at PATH.
With HTML non-nil, ask mu for the HTML rendering.  Return a cons cell
\(EXIT-CODE . OUTPUT)."
    (let ((stderr (make-temp-file "my-mu4e-view-err-")))
      (unwind-protect
          (with-temp-buffer
            (let ((exit (apply #'call-process (or mu4e-mu-binary "mu") nil
                               (list (current-buffer) stderr) nil
                               (append (list "view")
                                       (when html (list "--format=html"))
                                       (list path)))))
              (cons exit (buffer-string))))
        (ignore-errors (delete-file stderr)))))

  (defun my/mu4e--strip-view-headers (text)
    "Drop the header block `mu view' prints before the body of TEXT."
    (if (string-match "\n[ \t]*\n" text)
        (substring text (match-end 0))
      text))

  (defun my/mu4e--summary-trim-body (text)
    "Prepare the body TEXT for the summary prompt.
Drop quoted lines and the signature, then truncate it to
`my/mu4e-summary-max-chars' characters."
    (let* ((raw (or text ""))
           ;; la firma marca el final del cuerpo
           (raw (if (string-match "\\(?:\\`\\|\n\\)--[ \t]*\\(\n\\|\\'\\)" raw)
                    (substring raw 0 (match-beginning 0))
                  raw))
           (kept (seq-remove (lambda (line)
                               (string-match-p "\\`[ \t]*>" line))
                             (split-string raw "\n")))
           (body (string-trim (mapconcat #'identity kept "\n"))))
      (if (> (length body) my/mu4e-summary-max-chars)
          (concat (substring body 0 my/mu4e-summary-max-chars) "… [truncado]")
        body)))

  (defun my/mu4e--summary-body (path)
    "Return the plain-text body of the message at PATH, ready for a summary."
    (let ((text (my/mu4e--strip-view-headers (cdr (my/mu4e--run-view path)))))
      (when (or (null text)
                (string-empty-p (string-trim text))
                (string-match-p "\\[No plain text body found\\]" text))
        (setq text (my/mu4e--html-to-text
                    (my/mu4e--strip-view-headers
                     (cdr (my/mu4e--run-view path t))))))
      (let ((body (my/mu4e--summary-trim-body text)))
        (if (string-match-p "\\`\\[No [^]]*body found\\]" body) "" body))))

  (defun my/mu4e--summary-collect ()
    "Collect the marked messages of the mu4e headers buffer.
Return a plist (:mails MAILS :total TOTAL :truncated BOOL).  Each mail is a
plist with :docid, :path, :from, :email, :subject, :date and :body, ordered
from oldest to newest."
    (let (mails)
      (with-current-buffer (mu4e-get-headers-buffer)
        (mu4e-headers-for-each
         (lambda (msg)
           (when (mu4e-mark-docid-marked-p (mu4e-message-field msg :docid))
             (let* ((from (car (mu4e-message-field msg :from)))
                    (path (mu4e-message-field msg :path)))
               (push (list :docid (mu4e-message-field msg :docid)
                           :path path
                           :from (or (plist-get from :name)
                                     (plist-get from :email))
                           :email (plist-get from :email)
                           :subject (mu4e-message-field msg :subject)
                           :date (mu4e-message-field msg :date)
                           :body (my/mu4e--summary-body path))
                     mails))))))
      (setq mails (sort (nreverse mails)
                        (lambda (a b)
                          (time-less-p (or (plist-get a :date) '(0 0 0))
                                       (or (plist-get b :date) '(0 0 0))))))
      (let ((total (length mails))
            (truncated (> (length mails) my/mu4e-summary-max-messages)))
        (when truncated
          (message "Hay %d correos marcados; se resumen los %d más recientes"
                   total my/mu4e-summary-max-messages))
        (list :mails (if truncated
                         (last mails my/mu4e-summary-max-messages)
                       mails)
              :total total
              :truncated truncated))))

  (defun my/mu4e--summary-mark-read (docids)
    "Mark the messages DOCIDS as read.
It uses the same flag delta as mu4e's `read' mark.  The pending marks are
not executed on purpose: that would also apply trash/move/refile marks the
user has set.  The bodies must be extracted *before* calling this, since
changing the flags renames the message file."
    (when my/mu4e-summary-mark-read
      (dolist (docid docids)
        ;; `mu4e--server-move' es API interna de mu4e (version pinneada en
        ;; elpaca); si desaparece, se ignora y el resumen sigue su curso.
        (ignore-errors (mu4e--server-move docid nil "+S-u-N")))))

  (defun my/mu4e--summary-prompt (mails)
    "Build the Spanish prompt for `pi' from MAILS."
    (let ((total (length mails))
          (index 0))
      (concat
       "Eres un asistente que resume correo para su dueño.\n\n"
       "Tareas:\n"
       "1. Escribe UN SOLO resumen global, en español, en prosa y en texto plano.\n"
       "2. Organízalo en dos secciones: «De qué se habla» y «Acuerdos y decisiones» (lo que\n"
       "   se acordó o decidió explícitamente).\n"
       "3. Si no hay acuerdos ni decisiones, dilo en esa sección; no los inventes.\n"
       "4. Usa sólo la información de los correos.  Puedes ignorar firmas, avisos\n"
       "   legales y el texto citado.\n"
       "5. Devuelve sólo el resumen, sin preámbulos ni comentarios sobre la tarea.\n\n"
       (format "A continuación, %d correo(s) en orden cronológico:\n\n" total)
       (mapconcat
        (lambda (mail)
          (setq index (1+ index))
          (format "----- CORREO %d/%d -----\nDe: %s\nFecha: %s\nAsunto: %s\n\n%s\n"
                  index total
                  (or (plist-get mail :from) "desconocido")
                  (if (plist-get mail :date)
                      (format-time-string "%Y-%m-%d %H:%M" (plist-get mail :date))
                    "sin fecha")
                  (or (plist-get mail :subject) "(sin asunto)")
                  (let ((body (plist-get mail :body)))
                    (if (string-empty-p (or body ""))
                        "(sin cuerpo de texto)"
                      body))))
        mails
        "\n"))))

  (defvar-local my/mu4e-summary--status-start nil
    "Marca del inicio de la línea de estado del resumen, o nil.")

  (defvar-local my/mu4e-summary--got-output nil
    "No-nil cuando `pi' ya escribió algo en el buffer del resumen.")

  (defvar-local my/mu4e-summary--process nil
    "Proceso de `pi' que está llenando el buffer del resumen, o nil.")

  (defun my/mu4e-summary-kill-buffer-h ()
    "Matar el proceso de `pi' si sigue vivo al cerrar el buffer del resumen."
    (when (process-live-p my/mu4e-summary--process)
      (delete-process my/mu4e-summary--process)))

  (define-derived-mode my/mu4e-summary-mode special-mode "mu4e-resumen"
    "Modo del buffer `*mu4e-resumen*'.
Muestra en una ventana lateral el resumen de los correos marcados; `q'
\(`quit-window') cierra la ventana."
    (setq-local truncate-lines nil)
    (add-hook 'kill-buffer-hook #'my/mu4e-summary-kill-buffer-h nil t))

  (defun my/mu4e-summarize-marked ()
    "Resumir en español los correos marcados del buffer de mu4e.
El resumen lo redacta el CLI `pi' y aparece en una ventana lateral que se
cierra con `q'.  Los correos resumidos quedan marcados como leídos."
    (interactive)
    (unless (derived-mode-p 'mu4e-headers-mode)
      (user-error "Este comando funciona en el buffer de cabeceras de mu4e"))
    (let* ((data (my/mu4e--summary-collect))
           (mails (plist-get data :mails)))
      (unless mails
        (user-error "No hay correos marcados para resumir"))
      (let ((buf (get-buffer-create "*mu4e-resumen*"))
            (prompt (my/mu4e--summary-prompt mails)))
        ;; los cuerpos ya están extraídos: ahora sí se puede renombrar
        (my/mu4e--summary-mark-read
         (mapcar (lambda (mail) (plist-get mail :docid)) mails))
        (with-current-buffer buf
          (when (process-live-p my/mu4e-summary--process)
            (delete-process my/mu4e-summary--process))
          (setq my/mu4e-summary--process nil)
          (let ((inhibit-read-only t))
            (erase-buffer)
            (my/mu4e-summary-mode)
            (insert (propertize (format "%d correo(s) resumido(s)\n"
                                        (length mails))
                                'face 'bold))
            (when (plist-get data :truncated)
              (insert (format "Se resumieron los %d más recientes de %d marcados\n"
                              (length mails) (plist-get data :total))))
            (insert (format "Modelo: %s\n"
                            (or my/mu4e-summary-model
                                "el de pi por defecto")))
            (when my/mu4e-summary-mark-read
              (insert "Marcados como leídos\n"))
            (insert (make-string 60 ?\-) "\n")
            (setq my/mu4e-summary--status-start (point-marker))
            (setq my/mu4e-summary--got-output nil)
            (insert "⏳ consultando a pi…\n")))
        (pop-to-buffer buf (my/mu4e--summary-display-action))
        (my/mu4e--summary-launch buf prompt)
        (message "Resumiendo %d correo(s) con pi…" (length mails)))))

  (defun my/mu4e--summary-command ()
    "Return the command list that runs `pi' for the summary."
    (append (list my/mu4e-summary-pi-program)
            my/mu4e-summary-pi-args
            (when my/mu4e-summary-model
              (list "--model" my/mu4e-summary-model))))

  (defun my/mu4e--summary-filter (proc chunk)
    "Append CHUNK (output of `pi') to the summary buffer of PROC."
    (with-current-buffer (process-buffer proc)
      (let ((inhibit-read-only t))
        (when my/mu4e-summary--status-start
          (delete-region my/mu4e-summary--status-start (point-max))
          (setq my/mu4e-summary--status-start nil))
        (setq my/mu4e-summary--got-output t)
        (goto-char (point-max))
        (insert chunk))
      (dolist (win (get-buffer-window-list (current-buffer) nil t))
        (with-selected-window win
          (goto-char (point-max))))))

  (defun my/mu4e--summary-sentinel (proc _event)
    "Finish the summary buffer of PROC when `pi' exits."
    (when (memq (process-status proc) '(exit signal))
      (let* ((buffer (process-buffer proc))
             (stderr (process-get proc 'my/mu4e-summary-stderr))
             ;; si el buffer ya lanzó otro proceso, este resultado sobra
             (current (and (buffer-live-p buffer)
                           (eq proc (buffer-local-value 'my/mu4e-summary--process
                                                        buffer)))))
        (when current
          (with-current-buffer buffer
            (let ((code (process-exit-status proc))
                  (inhibit-read-only t))
              (when my/mu4e-summary--status-start
                (delete-region my/mu4e-summary--status-start (point-max))
                (setq my/mu4e-summary--status-start nil))
              (goto-char (point-max))
              (unless (= code 0)
                (insert (format "\n[pi terminó con código %d]\n" code))
                (when (and (buffer-live-p stderr) (> (buffer-size stderr) 0))
                  (insert (with-current-buffer stderr (buffer-string)))))
              (unless my/mu4e-summary--got-output
                (insert "\n[pi no devolvió ningún texto]\n"))
              (setq my/mu4e-summary--process nil)
              (goto-char (point-min)))))
        (when (buffer-live-p stderr)
          (kill-buffer stderr)))))

  (defun my/mu4e--summary-launch (buffer prompt)
    "Run `pi' with PROMPT and write its answer into BUFFER.
Return the process.  It is asynchronous: the output arrives through
`my/mu4e--summary-filter'."
    (let ((stderr (generate-new-buffer " *mu4e-resumen stderr*"))
          ;; un directorio temporal evita que `pi' cargue contexto del
          ;; proyecto donde se lanzó Emacs
          (default-directory temporary-file-directory))
      (let ((proc (make-process
                   :name "mu4e-resumen"
                   :buffer buffer
                   :command (my/mu4e--summary-command)
                   :connection-type 'pipe
                   :coding 'utf-8-unix
                   :noquery t
                   :stderr stderr
                   :filter #'my/mu4e--summary-filter
                   :sentinel #'my/mu4e--summary-sentinel)))
        (process-put proc 'my/mu4e-summary-stderr stderr)
        (with-current-buffer buffer
          (setq my/mu4e-summary--process proc)
          (setq my/mu4e-summary--got-output nil))
        (process-send-string proc prompt)
        (process-send-eof proc)
        proc)))

  (defun my/mu4e--summary-display-action ()
    "Return the `display-buffer' action for the summary side window."
    `((display-buffer-in-side-window)
      (side . right)
      (window-width . ,my/mu4e-summary-side-width)
      (window-parameters . ((no-other-window . t)))))

;; Ocultar el «banner» que Richard Stallman agrega a todos sus correos:
;;
;;   [[[ To any NSA and FBI agents reading my email: please consider    ]]]
;;   [[[ whether defending the US Constitution against all enemies,     ]]]
;;   [[[ foreign or domestic, requires you to follow Snowden's example. ]]]
;;
;; También se esconden cuando vienen citados en una respuesta ("[[[ fro …"
;; con el prefijo "> "), y las líneas en blanco del bloque (que en una cita
;; pueden ser un ">" solitario).
;;
;; Como `mu4e-view-mode' se activa antes de que el cuerpo del mensaje
;; esté en el búfer, el efecto se aplica desde `mu4e-view-rendered-hook'.
(with-eval-after-load "mu4e-view"
  (defcustom my/mu4e-hidden-banner-regexp
    "^[ \t]*\\(?:>[ \t]*\\)*\\[\\[\\[.*\\]\\]\\][ \t]*$"
    "Regexp de las líneas de «banner» que esconde `my/mu4e-hide-banners'.
El prefijo de cita `> ' es opcional, así que el banner también se esconde
cuando aparece citado en una respuesta."
    :type 'regexp
    :group 'mu4e-view)

  (defun my/mu4e-hide-banners (&rest _)
    "Esconder los banners «[[[ ... ]]]» del mensaje que se está viendo."
    (when (derived-mode-p 'mu4e-view-mode)
      (remove-overlays (point-min) (point-max) 'my/mu4e-banner t)
      (save-excursion
        (goto-char (point-min))
        (while (re-search-forward my/mu4e-hidden-banner-regexp nil t)
          (let ((beg (match-beginning 0))
                (end (min (point-max) (1+ (line-end-position)))))
            ;; el banner son varias líneas seguidas: se esconden todas con un
            ;; solo overlay, junto con las líneas en blanco que le siguen,
            ;; para no dejar un hueco en el medio
            (goto-char end)
            (while (and (not (eobp))
                        (or (looking-at-p my/mu4e-hidden-banner-regexp)
                            (looking-at-p "[ \t]*\\(?:>[ \t]*\\)*$")))
              (forward-line 1)
              (setq end (point)))
            (let ((ov (make-overlay beg end)))
              (overlay-put ov 'my/mu4e-banner t)
              ;; `mu4e-overlay' es la propiedad que mu4e limpia al re-renderizar
              (overlay-put ov 'mu4e-overlay t)
              (overlay-put ov 'invisible t))
            (goto-char end))))))

  (defun my/mu4e-toggle-banners ()
    "Mostrar u ocultar los banners «[[[ ... ]]]» del mensaje actual."
    (interactive)
    (if (seq-some (lambda (ov) (overlay-get ov 'my/mu4e-banner))
                  (overlays-in (point-min) (point-max)))
        (progn (remove-overlays (point-min) (point-max) 'my/mu4e-banner t)
               (message "Banners visibles"))
      (my/mu4e-hide-banners)
      (message "Banners ocultos")))

  (add-hook 'mu4e-view-rendered-hook #'my/mu4e-hide-banners))
