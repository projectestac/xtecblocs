# Migració d'XTECBlocs a WordPress 7.x

Resum de la feina feta a la branca `xtecblocs-7.x` (d'octubre a desembre de 2026): extensions reescrites, decisions preses,
entorns de prova i tasques pendents.

## 1. Entorns

| Entorn | WordPress | PHP | Branca | Notes |
|---|---|---|---|---|
| MV de desenvolupament (`blocs-aws.xtec.cat`) | 7.1 | 8.5 | `xtecblocs-7.x` | Multisite en subdirectoris, LudicrousDB |
| Producció | — | — | `master` | Balancejador que fa l'HTTPS; l'aplicació rep HTTP amb capçaleres `X-Forwarded-*` |

### MV
- Vagrant. WP-CLI dins la MV: `cd /dades/blocs/html && wp --allow-root …`.
- LudicrousDB reparteix les taules dels blocs en diverses bases de dades: **no es poden fer consultes `UNION` entre
  blocs**. Cal una consulta per bloc.
- La MV és estrictament de desenvolupament: els problemes de seguretat exclusius del servidor no s'hi tenen en compte.
- **Xarxa i VPN**: la VPN del Departament (Cisco AnyConnect) envia pel túnel tots els rangs privats (10/8, 172.16/12,
  192.168/16), també 192.168.56.0/24. Per això la MV s'ha mogut a **100.64.56.23**:
  - `vms/Vagrantfile`: `ip: "100.64.56.23"` (sense commit, a prova).
  - `/etc/vbox/networks.conf`: `* 192.168.56.0/21 100.64.56.0/24`.
  - `/etc/hosts`: `100.64.56.23 blocs-aws.xtec.cat`.
  - Per tornar enrere: `git -C vms checkout Vagrantfile README.md`, restaurar `/etc/hosts` i `vagrant reload`.
- El `php-fpm` de la MV té `PrivateTmp=true` i desa a la memòria cau els WSDL durant un dia. Si es canvia un WSDL per
  fer proves, les peticions web continuen fent servir la versió en memòria cau.

### Normes de codi
- PSR-12, arrays amb `[]`, comparacions estrictes (`===`), paràmetres tipats i tipus de retorn, sense codi mort.
- El SonarQube rejecta els comentaris `@todo`, `TODO` i `FIXME`.
- Capçalera estàndard de les extensions i bloc de copyright «Departament d'Educació i Formació Professional».
- Traduccions a `languages/` (`.pot`, `-ca.po`, `-ca.mo`), generades amb `wp i18n make-pot` i `msgfmt`.
- Missatges de commit en anglès.

### Elements antics que no es porten
`testapp.php`, `$isAgora`/`$isBlocs`, la constant `ENVIRONMENT` i les extensions de memòria cau.

### Actualitzacions del WordPress
- El paquet del WordPress porta l'extensió **Akismet**, que no es fa servir: caldria una clau de pagament i els
  comentaris els protegeix CAPTCHA 4WP. Després de cada actualització del nucli cal esborrar
  `html/wp-content/plugins/akismet` abans del commit.
- Després d'actualitzar el nucli, les extensions o els temes, cal actualitzar els paquets d'idioma (vegeu
  «Traduccions»).

### Traduccions
- Paquets d'idioma oficials de wordpress.org del nucli, les extensions i els temes, a `wp-content/languages`, en
  català (`ca`), castellà (`es_ES`), francès (`fr_FR`), gallec (`gl_ES`), basc (`eu`) i occità (`oci`). L'anglès no
  cal: és la llengua original.
- S'instal·len a la MV amb `wp language core|plugin|theme install --all <llengua>` i s'actualitzen amb
  `wp language core update` i `wp language plugin|theme update --all`.
- Si wordpress.org no té el paquet d'una llengua, no s'hi posa cap traducció. L'única excepció és la traducció
  catalana de simple-local-avatars, feta a XTECBlocs.
- CAPTCHA 4WP no té paquet en català. El missatge d'error que veuen els usuaris és l'opció de xarxa `error_message`
  (vegeu les tasques pendents).
- Les extensions pròpies (`xtec-*`) porten les traduccions a la seva carpeta `languages/`.

## 2. Estat de les extensions de master

| Extensió de master | Decisió a la 7.x |
|---|---|
| xtec-descriptors, xtec-lastest-posts, xtec-favorites, xtec-api | Incorporades a **xtec-portal** (xtec-favorites no es porta com a extensió) |
| xtec-signup, xtec-settings | Incorporades a **xtec-users** (part de xtec-settings descartada) |
| xtec-users | Reescrita |
| xtec-ldap-login | Submòdul, branca `master` (versió 4.0) |
| xtec-maintenance | Reescrita |
| xtec-mail | Reescrita |
| multisite-plugin-manager | Substituïda per **xtec-plugin-manager** |
| xtec-widget-data-users | Reescrita |
| xtec-weekblog2 | Revisada |
| xtec-link-player | Descartada |
| disable-gutenberg (ginys) | Substituïda per la mu-plugin **xtecblocs-custom** |
| Tema fukasawa (personalitzacions) | Extensió **xtec-fukasawa** |
| xtec-ms-manager | Revisada. A master és un submòdul; a la 7.x és dins el repositori |
| xtec-eduhack, eduhack (EduHack) | Reescrites sense la creació de blogs, amb les mateixes rutes, perquè els 64 blogs EduHack no canviïn. Vegeu `MIGRACIO-EDUHACK.md` |
| multisite-clone-duplicator (MUCD) | Substituïda per **xtec-site-cloner** |
| wp-recaptcha (fork amb canvis XTEC) | Substituïda per **CAPTCHA 4WP** (`advanced-nocaptcha-recaptcha`), la que fa servir Àgora. Submòdul, branca `xtecblocs` (versió 7.6.2, sense canvis XTEC) |
| anti-spam (submòdul, versió 5.5) | No es porta: els comentaris els protegeix **CAPTCHA 4WP**. L'extensió ara és *Titan Anti-spam & Security*, de Themeisle: un paquet de seguretat amb versió de pagament que comprova els comentaris contra una base de dades externa, sense dir quines dades s'hi envien |
| wordpress-importer (fork 0.6.3) | Submòdul, branca `upstream` (versió 0.9.7, sense canvis XTEC). No es porta el canvi de la branca `master` (Àgora) que desactiva la verificació SSL de les baixades. Tampoc es porta el canvi XTEC que treia `force_filtered_html_on_import` (permetia importar HTML sense filtrar) |
| blogger-importer (submòdul) | Submòdul, branca `master` (versió 0.9.3). Es mantenen els canvis XTEC que comproven els fitxers sense autors i que avisen quan l'usuari ja existeix. S'ha tret de `master` l'arranjament de la importació d'imatges, que ja no cal a la 0.9.3 |
| tinymce-advanced (submòdul, versió 5.9.2) | Submòdul, branca `master` (versió 5.10.1, sense canvis XTEC). S'ha actualitzat de la 5.9.2 a la 5.10.1, provada amb el WordPress 7.1 |
| polylang (versió 2.3.9) | Submòdul, branca `xtecblocs` (versió 3.9.2). Dels canvis XTEC, es porta només el que amaga la publicitat de Polylang Pro i Polylang for WooCommerce a tothom menys als superadministradors: els avisos de valoració i de WooCommerce, la caixa *About Polylang*, els mòduls de Pro i les llicències, i els passos següents de l'assistent. La 3.9.2 actualitza les dades de qualsevol versió a partir de la 1.8 |
| google-calendar-events (Simple Calendar, submòdul) | Submòdul, branca `xtecblocs` (versió 4.3.4). Es porten els canvis XTEC de la branca `master` (Àgora, 3.5.0), adaptats a la 4.x: publicitat, clau d'API de Google de la xarxa, compatibilitat i administració simplificada per als administradors de blog |
| simple-local-avatars (versió 2.0) | Versió oficial 2.8.6, dins el repositori, amb un canvi XTEC per a `blogs.dir`. No es porten els canvis XTEC que amagaven la classificació dels avatars. A producció, 1.699 usuaris tenen avatar propi |
| add-to-any (submòdul, versió 1.7.9) | Submòdul, branca `xtecblocs` (versió 1.8.18). Només es porta l'Open Graph dels canvis XTEC, i s'hi treu la publicitat |
| wordpress-social-login (submòdul) | Descartada |
| widget-options (submòdul) | No es porta: els blogs EduHack només la fan servir per a unes classes CSS, que farà xtec-eduhack |
| google-analyticator, link-manager, scribd-doc-embedder, simpler-ipaper, slideshare, slideshow-jquery-image-gallery, table-of-contents-plus, vipers-video-quicktags, wordpress-php-info | Descartades |
| Temes classic-chalkboard, delicacy, freshy2, mystique, xtec-v1.1, xtec898encurs, xtecblocsdefault-formacio | Descartats |

## 3. Extensions i temes de la branca 7.x

### xtecblocsdefault (tema del portal)
- Escapament de la sortida, correccions XSS, compatibilitat amb PHP 8, pràctiques del WordPress, HTML5, textos en català.
- Dades del bloc de la setmana i accions de preferits mogudes a les extensions.
- La portada té la mateixa amplada que a producció: la de la finestra, entre 990 i 1280 px, centrada.

### xtec-portal
Descriptors, blocs preferits, darreres entrades i darrers blocs per al tema del portal.
- Els darrers blocs són la funció de l'antiga xtec-api, amb el nom corregit: `xtec_api_latest_blogs()` (abans
  `xtec_api_lastest_blogs()`).
- Consultes preparades, nonce a les accions de preferits, `wp_delete_site` en lloc de `delete_blog`.
- Els blocs arxivats, marcats com a brossa o esborrats no es mostren al portal.
- Taula `wp_user_blogs` (preferits), amb la mateixa estructura que a master.

### xtec-weekblog2
Bloc de la setmana: bones pràctiques, PSR-12, descripció amb diverses línies.

### xtec-users
Usuaris XTEC i usuaris locals, i límits de creació de blocs.
- **Usuaris XTEC**: nom d'usuari curt (menys de 9 caràcters) i creador `LDAP_XTEC`/`OAUTH_XTEC` o adreça `@xtec.cat`.
  La contrasenya no es pot gestionar des d'XTECBlocs; es remet a https://xtec.gencat.cat/ca/at_usuari/.
- **Usuaris locals**: nom d'usuari de 9 caràcters o més. Si no s'indica cap adreça, es posa `<usuari>@xtec.invalid`.
- **Pàgina per afegir usuaris** (`users.php?page=xtec-add-users`), que substitueix la del WordPress:
  - comprova el nom d'usuari per AJAX mentre s'escriu;
  - els usuaris XTEC es conviden per correu (s'afegeixen en acceptar la invitació);
  - els usuaris locals existents s'afegeixen directament, i els nous es creen.
  - Si el correu de la invitació no s'envia, s'esborra la invitació i es mostra un error.
- **Gestió d'usuaris** per als superadministradors: tots els usuaris locals i qui els ha creat, paginat.
- Regles de contrasenya de xtec-settings, tancament de sessions en canviar la contrasenya i noms prohibits.
- **Límit de blocs per dia** (opció de xarxa `xtec_signup_maxblogsday`; amb 0, només els superadministradors en creen).

### xtec-ldap-login (submòdul)
Repositori `projectestac/wordpress-xtec-ldap-login`.

| Branca del submòdul | Versió | Ús | Commits rellevants |
|---|---|---|---|
| `master` | 4.0 | Branca 7.x del repositori principal (PHP 8). És l'antiga `WIP-WordPress-7.1` | `d49e2dc` Hidden the CAPTCHA of CAPTCHA 4WP until the login with password is chosen, `40d6c33` Local users can always log in, `31029d3` Detected the OAuth callback by its path, `8dd8ea1` Hardened the OAuth login |
| `RB-version-3.1` | 3.1 | Branca `master` del repositori principal (PHP 7.1). És l'antic `master` | `b5ac873` Fixed the OAuth callback and hardened the OAuth login |

`.gitmodules` segueix la branca `master` del submòdul.

- Els usuaris locals sempre poden entrar, també amb els tipus de validació LDAP i OAuth.
- **OAuth**:
  - `/oauth-callback` es detecta pel camí (hook `parse_request`), sense regles de reescriptura. Abans donava 404
    als servidors on mai s'havien regenerat les regles.
  - La mateixa adreça de retorn (`network_home_url('/oauth-callback')`) en enviar l'usuari i en canviar el codi.
  - Paràmetre `state` a la galeta `xtec_oauth_state` (HttpOnly, Secure, SameSite=Lax, d'un sol ús) contra la CSRF
    a l'inici de sessió.
  - L'adreça ha d'acabar en `@xtec.cat`, estar verificada i, si Google dona `hd`, ser del domini `xtec.cat`.
    Abans, `strpos()` acceptava adreces com `nom@xtec.catalunya.com`.
  - Errors de testimoni o de dades d'usuari comunicats com a tals.
- La versió 3.x (`RB-version-3.1`) depèn de `is_xtecblocs()`, que no existeix a la 7.x. **No es pot fer servir a la
  MV.**

### xtec-maintenance
Blocs inactius i historial de blocs eliminats (xarxa → Manteniment).
- Detecció de blocs inactius per dies, nombre d'entrades i fitxers pujats (adjunts), amb una consulta per bloc
  (LudicrousDB). No compta esborranys automàtics ni paperera.
- Historial de blocs eliminats (taules `delblocs`, `delblocs_users`) i dates localitzades amb `wp_date()`.

### xtec-mail
Envia els correus del WordPress pel servei SOAP **EnviaCorreu** del Departament.
- **Configuració a `wp-config.php`**: `XTEC_MAIL_IDAPP` (`XTECBLOCS`) i `XTEC_MAIL_ENVIRONMENT` (`INT`, `PRE` o
  `PRO`). Sense l'entorn, o sense l'extensió SOAP del PHP, el WordPress envia els correus ell mateix.
- **Servei**: només accessible des de la xarxa del Departament (VPN). Els WSDL locals (`wsdl/int|pre|pro.wsdl`)
  apunten a `*.bus.ensenyament.intranet.gencat.cat`. El bus funciona per HTTP sense xifrar i no té autenticació a
  part de l'`idApp`.
- **Remitents**: `gencat` (`correus_aplicacions.educacio@gencat.cat`, el de producció i per defecte), `xtec` i
  `educacio`.
- **Funcionament**: subclasse de `WP_PHPMailer` (mailer `xtec`); les errades disparen `wp_mail_failed`. Temps
  d'espera de 20 s (`default_socket_timeout`). L'assumpte es neteja de salts de línia.
- **Configuració de xarxa**: Paràmetres de xarxa → Correu. Remitent, adreça de resposta, registre activable amb
  fitxer i formulari «Comprovació de l'enviament de correu» (l'adreça es desa).
- **Registre**: si s'activa, ho desa tot, inclosos els enllaços de restabliment de contrasenyes. Fitxer `.log` o
  `.txt` fora del WordPress, creat amb permisos 640, i hora local del servidor. Si està desactivat, només els errors
  van al registre del PHP.
- **Sense cua de reintents** (decisió presa): si el bus no respon, el correu es perd.
- **Proves fetes**: enviaments reals a INT, PRE i PRO, que van arribar.
- **A tenir en compte a producció**: l'opció antiga `xtec_mail_log` val `1`. Amb aquesta versió, el registre complet
  quedaria activat si la ruta és vàlida.

### xtec-plugin-manager
Substitueix Multisite Plugin Manager i en manté les opcions (`pm_user_control_list`, `pm_auto_activate_list`).
- **Pàgina**: Xarxa → Extensions → Gestió d'extensions.
- **Opcions per a cada extensió no activada a la xarxa**: Ningú, Administradors dels blocs o Activació automàtica
  (en els blocs nous).
- **La restricció és real**: es fa amb els permisos `activate_plugin` i `deactivate_plugin`, de manera que una
  petició feta a mà no la salta. A l'antiga, sí.
- L'API REST no mostra les extensions ocultes als administradors de bloc. WP-CLI sense usuari les veu totes.
- Activació i desactivació massives per lots de 50 blocs (AJAX).
- Amaga la versió, l'autor i els detalls de les extensions als administradors de bloc.
- **Configuració actual de producció**: AddToAny = Activació automàtica, WordPress Social Login = Administradors dels
  blocs, la resta = Ningú.

### xtec-widget-data-users
Giny «Dades d'usuari» per presentar l'autor del bloc. Es fa servir molt, sobretot amb fukasawa.
- Mateixa carpeta, mateix fitxer principal (`xtec-class-data-user.php`), mateix identificador de giny
  (`users_data_widget`) i mateixa imatge per defecte: la migració no canvia res per als blocs.
- Sortida escapada (master tenia XSS emmagatzemat), correu com a enllaç codificat, X en lloc de Twitter, icones SVG
  sense jQuery ni Genericons.
- Si només té la imatge per defecte i cap dada, el giny no es mostra (com a master).

### xtec-ms-manager
Execució d'SQL a tots els blocs i sol·licituds dels blocs als administradors (xarxa → Gestor Multisite; blocs →
Eines → Peticions).
- **Compatibilitat**: es mantenen les taules (`wp_requests`, `wp_request_types`), les opcions de xarxa
  (`xmm_quota_percentage`, `xmm_send_email`, `xmm_email_addresses`) i els identificadors de les pàgines (`xmm-*`).
  El domini de traducció passa de `xmm` a `xtec-ms-manager`.
- **Seguretat**:
  - Consultes preparades: abans, un administrador de bloc podia llegir qualsevol taula amb l'identificador d'una
    sol·licitud.
  - Sortida escapada, també als resultats de l'SQL i als correus, que ara s'envien en HTML.
  - Nonces a totes les accions. L'execució d'SQL té un nonce per a cada pas i només s'executa per POST.
  - Comprovació de permisos a cada pàgina. Els fitxers de les pàgines només es carreguen en obrir-les.
  - Els administradors de bloc només poden demanar tipus de sol·licitud actius.
  - Les adreces de correu de la configuració es validen.
- **Execució d'SQL**:
  - Les dades entre passos es desen en un transient de xarxa per usuari, en lloc de la sessió del PHP, que enviava
    la galeta `PHPSESSID` a tots els visitants.
  - Es mostren els errors de cada bloc i de la consulta de condició, que abans es tractaven com a consultes sense
    resultats.
  - El resum es fa quan tots els resultats tenen una sola columna.
  - S'han tret `WP_SETUP_CONFIG`, que deixava `get_option()` sense funcionar, i el paràmetre `extramem`.
  - **Rendiment**: en cada bloc es canvia només el bloc de `$wpdb` (`set_blog_id()`), sense `switch_to_blog()`.
    Es manté el `blogid` perquè LudicrousDB triï la mateixa base de dades. La llista de blocs s'obté amb una sola
    consulta. Amb 9 blocs, es passa de 19 a 10 consultes.
- **Sol·licituds**:
  - Si un bloc no té quota, la llista mostra «—» en lloc de fallar per divisió per zero.
  - No s'envia el correu si no s'ha pogut actualitzar la sol·licitud.

### xtec-site-cloner
Crea blogs a partir d'un blog plantilla. Substitueix el MUCD; l'NS Cloner es va provar i es va descartar.
- **Còpia a la mateixa petició**, mentre el WordPress inicialitza el blog nou (`wp_initialize_site`, prioritat 50: després
  de les taules del nucli i abans de les extensions d'activació automàtica de xtec-plugin-manager). Cada consulta
  porta el nom d'una sola taula i les files es copien per PHP, perquè funcioni amb LudicrousDB.
- **Substitucions**, també en dades serialitzades i en JSON: adreça del blog, adreça i carpeta dels fitxers
  (`blogs.dir` o `uploads/sites`) i prefix de les taules. Es conserven l'adreça, el títol, el correu, la carpeta dels
  fitxers i la llengua del blog nou; la visibilitat es copia de la plantilla.
- **API**: `xtec_site_cloner_create_site()` (substitueix `MUCD_Duplicate::duplicate_site()`),
  `xtec_site_cloner_copy()` i el filtre `xtec_site_cloner_template`, perquè l'alta del DOSSIER copiï la plantilla sense
  tocar `wp-signup.php`.
- **Errors**: el blog nou s'esborra amb totes les taules. La carpeta de fitxers només s'esborra si és la del blog.
- **Pàgina de xarxa**: Llocs → Clona un blog, i enllaç «Clona» a la llista de llocs, amb la visibilitat del blog nou.
- **Correcció a `db-config.php`**: les consultes amb el prefix d'un blog escapat per `esc_like()` (i `prepare()`)
  anaven a la base de dades global. Afectava l'NS Cloner i `maybe_create_table()` del nucli.

### Submòduls de tercers amb branca `xtecblocs`
Els forks de `projectestac` d'extensions de tercers tenen tres branques: `upstream` (versions oficials, sense canvis),
`master` (Àgora) i `xtecblocs` (XTECBlocs, creada a partir d'`upstream`). Les branques `master` i `xtecblocs` no es
barregen, perquè les dues aplicacions tenen dinàmiques diferents. `.gitmodules` segueix la branca `xtecblocs`, o
`upstream` quan XTECBlocs no hi necessita cap canvi (wordpress-importer). Les extensions que no tenen
branca `xtecblocs` segueixen `master` (blogger-importer, tinymce-advanced).

Per actualitzar una extensió: afegir la versió oficial a `upstream`, portar-la a `xtecblocs` i, en acabat, fer el
commit de la referència del submòdul. El push del submòdul s'ha de fer abans que el del repositori principal.

### add-to-any (submòdul)
Repositori `projectestac/wordpress-add-to-any`, branca `xtecblocs`: versió 1.8.18 amb aquests canvis XTEC:
- **Sense publicitat**: desactivada la finestra «Thanks for sharing!» que surt després de compartir i que pot portar
  un anunci (`a2a_config.thanks={postShare:false}`, després del JavaScript addicional perquè no es pugui tornar a
  activar). Amagada la promoció de l'extensió («Like this plugin?», «Need support?») a la pàgina de configuració.
- **Open Graph**: metadades perquè Facebook mostri la imatge destacada de l'entrada, amb els valors escapats.
- No es porten la resta de canvis de master (opcions amagades als administradors de blog, valors per defecte i
  traduccions). El JavaScript addicional, el CSS addicional i la capçalera ja requereixen `unfiltered_html`, que en
  una xarxa només tenen els administradors de la xarxa.
- S'activa a cada blog. Els blogs nous l'activen automàticament, perquè és a `pm_auto_activate_list`
  (xtec-plugin-manager).

### CAPTCHA 4WP (`advanced-nocaptcha-recaptcha`, submòdul)
Repositori `projectestac/wordpress-advanced-nocaptcha-recaptcha`, branca `xtecblocs`: versió 7.6.2 de WordPress.org,
sense canvis. Substitueix wp-recaptcha. La branca `master` és la d'Àgora (accés només per a `xtecadmin` i claus de
`$agora`), que no serveix a XTECBlocs.
- **Multisite**: s'activa a la xarxa. La configuració (claus i formularis) és l'opció de xarxa `c4wp_admin_options`,
  compartida per tots els blogs, i es fa a Xarxa → CAPTCHA 4WP. No cal cap canvi XTEC.
- **Formularis**: comentaris, inici de sessió, registre, recuperació i restabliment de contrasenya, i alta de
  `wp-signup.php`. L'inici de sessió OAuth de xtec-ldap-login no hi passa. Al formulari d'inici de sessió,
  xtec-ldap-login mostra el CAPTCHA amb els camps d'usuari i contrasenya, en fer clic a «Entra amb usuari i
  contrasenya».
- **Proveïdor**: la versió gratuïta només admet reCAPTCHA de Google. Configurada amb v2 («No soc un robot») i en català.
- **Important**: l'opció «How to handle failed submissions» (`pass_on_no_captcha_found`) ha de ser «Fail submission».
  Amb el valor per defecte, o si l'opció no s'ha desat mai, les peticions sense el camp del CAPTCHA s'accepten i el
  CAPTCHA es pot saltar. Àgora fa servir la mateixa extensió i convé revisar-ho també.
- Els usuaris que han iniciat sessió també han de resoldre el CAPTCHA per comentar: amagar-lo és de la versió de
  pagament.

### polylang (submòdul)
Repositori `projectestac/wordpress-polylang`, branca `xtecblocs`: versió 3.9.2 de WordPress.org amb canvis XTEC que
amaguen la publicitat a tothom menys als superadministradors (`is_super_admin()`):
- **Avisos**: el que demana una valoració i el que anuncia Polylang for WooCommerce. La resta d'avisos (per exemple,
  el de les traduccions buides) es mantenen.
- **Configuració**: la caixa *About Polylang* i els mòduls que només són de Polylang Pro (`share-slugs`,
  `translate-slugs`, `machine_translation`) i el de les llicències.
- **Assistent**: els passos següents que anuncien Polylang Pro i Polylang for WooCommerce.
- La branca `master` (Àgora, versió 3.7) fa servir `is_xtec_super_admin()`, que no existeix a XTECBlocs: activar-la
  provoca un error crític. El canvi del menú de Lingotek no es porta perquè la 3.9.2 ja no té Lingotek.

### google-calendar-events (Simple Calendar, submòdul)
Repositori `projectestac/wordpress-gce`, branca `xtecblocs`: versió 4.3.4 de WordPress.org amb els canvis XTEC de la
branca `master` (Àgora, versió 3.5.0) reescrits per a la 4.x, amb `is_super_admin()` en lloc d'`is_xtec_super_admin()`.
Tots els canvis afecten tothom menys els superadministradors.
- **Publicitat**: s'amaguen els menús Add-ons i Connect (la pàgina Connect continua disponible, perquè altres pàgines hi
  enllacen), l'enllaç als complements de la llista d'extensions, la caixa «Upgrade to Premium», les targetes de
  valoració i de Pro de la barra lateral i l'enllaç a Pro del formulari de la clau d'API. Després d'activar
  l'extensió no es redirigeix a la pàgina Connect. El text «Powered by Simple Calendar» s'amaga amb CSS als ginys: a
  la 4.x és obligatori als calendaris nous sense llicència Pro.
- **Clau d'API de Google**: els blogs sense clau pròpia fan servir `WP_GOOGLE_API_KEY` (`wp-config.php`). Es considera
  verificada, i no es mostra mai als formularis ni es desa al blog. Una clau pròpia del blog té prioritat.
- **Compatibilitat**: el shortcode antic `[google-calendar-events]`; el formulari de contrasenya dels calendaris
  protegits, a la pàgina del calendari i al giny; el giny no mostra els calendaris privats, i, si no té calendari
  (el Personalitzador desa el giny buit si no es canvia el formulari), mostra el primer de la llista; i els dies de
  la setmana abreujats a les pantalles petites (amb la primera lletra, en català tots eren «d»).
- **Administració simplificada**: s'amaguen els menús Settings i Tools, la pestanya Advanced, la capçalera
  Miscellaneous, els camps a partir de «Static Calendar», el retall de títols, els estils del calendari i la cerca i
  el màxim d'esdeveniments de Google. Els camps amagats continuen al formulari, perquè no es perdin els valors. La
  memòria cau és de 5 minuts per defecte, i els esdeveniments d'un dia s'obren en passar-hi el ratolí.
- **No es porten**: els colors d'Àgora-Nodes, els calendaris agrupats, la dependència de jQuery i el domini de
  traducció (ja els fa la 4.3.4), i el títol dels ginys en l'actualització a la 3.0.
- **Events** (`sc-event`, nou a la 4.x): esdeveniments creats al WordPress com a font d'un calendari. Es mantenen.
  L'opció «Hide Events» (Settings → General) o el filtre `simcal_sc_event_post_type_enabled` els poden amagar.

### simple-local-avatars
Versió 2.8.6 de WordPress.org, dins el repositori. Permet que cada usuari pugi el seu avatar des del perfil.
- **Compatibilitat**: els avatars de la versió 2.0 (metadada global `simple_local_avatar`, amb els URL de la imatge i
  de les mides generades) es continuen mostrant. Una mida nova d'un avatar antic només es pot generar al blog on es
  va pujar; als altres es mostra la imatge original.
- **Multisite**: s'activa a la xarxa, amb la configuració de xarxa «Enforce» i «Shared» (opcions de xarxa
  `simple_local_avatars_mode` = `enforce` i `simple_local_avatars` = `{"caps":0,"only":0,"shared":1}`). Sense
  «Shared», l'extensió fa servir una metadada per blog (`simple_local_avatar_<id>`) i els avatars existents deixen de
  veure's. Sense «Enforce», quan un administrador desa Configuració → Comentaris, o quan es crea un blog, l'opció
  queda desactivada en aquell blog.
- **Canvi XTEC** (`includes/class-simple-local-avatars.php`): les mides noves es generen dins el blog de l'avatar.
  L'extensió només converteix el camí d'un fitxer en URL per a la carpeta del blog actual o per a `uploads/sites`;
  amb `blogs.dir`, una mida demanada des d'un altre blog es desava buida i l'avatar quedava trencat a tots els blogs.

### works.php
Fitxer de monitorització (`https://<servidor>/works.php`), basat en el de master (`src/works.php`) i adaptat a PHP 8.
Respon `OK` si pot consultar la base de dades i escriure a `blogs.dir`. Si no, respon `ERROR`, i la sortida de
`ls -la` i `df -h` va al registre de PHP, perquè la pàgina és pública.

### Mu-plugins
- **xtecblocs-custom**: menú d'administració sempre desplegat (també surt del mode de pantalla completa de l'editor
  d'entrades) i gestor clàssic de ginys a tota la xarxa (`use_widgets_block_editor` = `false`).

## 4. Tema fukasawa
A master, fukasawa és la versió 1.10 (submòdul `projectestac/wordpress-theme-fukasawa`, `bbe0712`) amb
personalitzacions XTEC. A la 7.x hi ha la **2.1.3 original**, sense modificar, i les personalitzacions són a
l'extensió **xtec-fukasawa** (activada a la xarxa, només actua als blocs amb aquest tema):

| Personalització de master | A la 7.x |
|---|---|
| Ginys «Entrades recents» i «Comentaris recents» del WordPress, sense els ginys propis del tema | xtec-fukasawa defineix abans que el tema les funcions `fukasawa_widget_registration()` i `fukasawa_unregister_default_widgets()` |
| Sense menú principal a la barra lateral; el giny de menú té el mateix estil | CSS (el menú del mòbil es manté) |
| Fons personalitzable | `add_theme_support('custom-background')` |
| Categories i etiquetes a la graella d'entrades | Filtre `the_excerpt`, amb el color d'accent del tema |
| Retocs de CSS del projecte DOSSIER | CSS: icona de l'element actual del menú, color dels enllaços del menú, sense imatge destacada a les entrades, sense entrades «Pendents» a la portada |
| Traduccions | Paquet d'idioma català de wordpress.org a `wp-content/languages/themes` |
| Descripció de categories i etiquetes | Ja ho fa la 2.1.3 |
| Blocs del projecte DOSSIER (`xtec_blogtype = epa`): enllaç «Sobre aquest espai» i element de menú «Pendents» com a «…» | Enllaç al final de la zona de ginys (el tema no permet afegir res als crèdits) i filtre `wp_nav_menu_objects` |

No s'han portat els estils de master que la 2.1.3 ja no necessita: el títol `h4` de la pàgina d'arxiu, les
descripcions de categories i etiquetes, i el separador abans del giny «Dades d'usuari» (ara el giny té el
contenidor del tema i ja en té).

L'opció `xtec_blogtype = epa` es va posar a mà en un bloc que fa de plantilla, i els blocs del projecte DOSSIER se'n
fan còpia amb l'extensió Multisite Clone Duplicator (MUCD). No la defineix cap codi del repositori.

Les categories i etiquetes s'afegeixen darrere l'extracte, i no surten a les entrades que no en mostren (imatge amb
imatge destacada, vídeo amb «Llegeix més»).

## 5. Tasques pendents
1. **xtec-mail a producció**: revisar `xtec_mail_log` i la ruta del registre després del desplegament.
2. **CAPTCHA 4WP a producció**: a Xarxa → CAPTCHA 4WP, posar les claus reals de reCAPTCHA v2 (poden ser les de
   wp-recaptcha), la llengua catalana, l'alta de `wp-signup.php` i «How to handle failed submissions» = «Fail
   submission». Comprovar-ho amb `select meta_value from wp_sitemeta where meta_key = 'c4wp_admin_options'`, que ha
   de contenir `s:24:"pass_on_no_captcha_found";s:4:"fail"`. Posar també en català el missatge d'error
   (`error_message`), perquè l'extensió no té traducció catalana.
3. **simple-local-avatars a producció**: abans que cap administrador de blog desi la configuració de comentaris,
   activar-la a la xarxa i, a Xarxa → Configuració → Avatars, triar «Enforce» i «Shared». Revisar també els blogs
   amb `avatar_default` = `wp_user_avatar` (a la MV, «Els dofins»), un valor que no és de cap extensió activa i fa que
   els usuaris sense avatar rebin la imatge per defecte de Gravatar.
4. **Clau d'API de Google**: `WP_GOOGLE_API_KEY` és buida a `wp-config-dist.php` (a master tenia valor). Sense
   clau, cada blog que faci servir Simple Calendar n'ha de crear una.
