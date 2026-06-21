# Instrucciones Operativas: Guía Paso a Paso para el Estudiante
## Servidor de Correo Privado · reprobados.com

---

> [!IMPORTANT]
> Esta guía asume que tienes Docker Engine y Docker Compose v2 instalados en tu sistema Linux. Ejecuta todos los comandos como usuario con privilegios sudo o como root en el servidor designado.

---

## Checklist de Prerrequisitos

Antes de comenzar, verifica que tienes:

- [ ] Sistema operativo Linux (Ubuntu 22.04 LTS recomendado)
- [ ] Docker Engine versión 24 o superior instalado
- [ ] Docker Compose versión 2 instalado (`docker compose version`)
- [ ] Puertos disponibles en el host: 25, 80, 443, 587, 465, 993, 995
- [ ] IP estática asignada al servidor
- [ ] Acceso al panel de control DNS de tu dominio (o servidor DNS propio en laboratorio)
- [ ] Al menos 4 GB de RAM disponibles en el host
- [ ] Al menos 20 GB de espacio en disco

---

## INSTRUCCIÓN 1: Preparar la Estructura de Carpetas

### 1.1 Crear el directorio raíz del proyecto
Crea la siguiente jerarquía de carpetas en tu servidor. Esta organización mantiene separados los certificados, configuraciones, logs y respaldos.

**Estructura esperada al finalizar:**
```
servidor-correo-privado/
├── docker-compose.yml          ← Orquestación de todos los servicios
├── .env                        ← Variables de entorno (NO subir a Git)
├── config/
│   ├── postfix-accounts.cf     ← Lista de cuentas de correo
│   ├── postfix-virtual.cf      ← Aliases de correo
│   └── dovecot/                ← Configuración adicional de Dovecot
├── certs/
│   ├── cert.pem                ← Certificado TLS público
│   └── key.pem                 ← Clave privada TLS (proteger con permisos 600)
├── logs/                       ← Logs de auditoría montados desde contenedores
└── backups/
    ├── daily/                  ← Respaldos diarios (retención 7 días)
    ├── weekly/                 ← Respaldos semanales (retención 4 semanas)
    └── monthly/                ← Respaldos mensuales (retención 12 meses)
```

### 1.2 Proteger las claves privadas
Una vez generado el archivo key.pem, asegúrate de que solo el usuario root pueda leerlo. Los permisos incorrectos impedirán que Postfix y Dovecot inicien.

---

## INSTRUCCIÓN 2: Configurar las Variables de Entorno (.env)

El archivo `.env` centraliza toda la configuración variable del sistema. Lo leerá Docker Compose al levantar los servicios.

**Variables que debe contener el archivo:**

| Variable | Descripción | Ejemplo |
|----------|-------------|---------|
| DOMAINNAME | Tu dominio principal | reprobados.com |
| HOSTNAME | Nombre completo del servidor de correo | mail.reprobados.com |
| POSTMASTER_ADDRESS | Correo del administrador | admin@reprobados.com |
| SSL_TYPE | Tipo de certificado TLS | letsencrypt o selfsigned |
| ENABLE_RSPAMD | Activar filtro antispam | 1 |
| ENABLE_CLAMAV | Activar antivirus | 1 |
| ENABLE_FAIL2BAN | Activar protección de intrusiones | 1 |
| ENABLE_DKIM | Activar firma digital | 1 |
| MARIADB_ROOT_PASSWORD | Contraseña root de la BD | Una contraseña fuerte |
| MARIADB_DATABASE | Nombre de la base de datos de Roundcube | roundcubemail |
| MARIADB_USER | Usuario de la base de datos | roundcube |
| MARIADB_PASSWORD | Contraseña del usuario de BD | Otra contraseña fuerte |

> [!CAUTION]
> Nunca compartas el archivo .env ni lo incluyas en repositorios públicos. Contiene credenciales de acceso al sistema.

---

## INSTRUCCIÓN 3: Configurar los Registros DNS

Accede al panel de administración DNS de tu proveedor (o a tu servidor DNS en laboratorio) y crea los siguientes registros.

### Orden de creación (importante respetar el orden)

**Paso 3.1:** Crear primero el registro A para que el dominio tenga destino:
- Tipo: A
- Nombre: mail
- Valor: La IP estática de tu servidor

**Paso 3.2:** Crear el registro MX para que el correo se dirija a tu servidor:
- Tipo: MX
- Nombre: @ (o dejar vacío, según el proveedor)
- Prioridad: 10
- Valor: mail.reprobados.com

**Paso 3.3:** Crear el registro SPF para autorizar tu servidor como remitente legítimo:
- Tipo: TXT
- Nombre: @ (o dejar vacío)
- Valor: `v=spf1 ip4:TU_IP_AQUI -all`

**Paso 3.4:** Crear el registro DMARC (hazlo después del SPF):
- Tipo: TXT
- Nombre: _dmarc
- Valor: `v=DMARC1; p=quarantine; rua=mailto:admin@reprobados.com`

**Paso 3.5:** El registro DKIM se crea al final, después de levantar el servidor (ver Instrucción 5).

### Verificación de DNS
Espera entre 5 y 30 minutos para la propagación, luego verifica desde una terminal:
- Usa el comando `dig MX reprobados.com` para verificar el registro MX
- Usa el comando `dig TXT reprobados.com` para verificar el registro SPF
- Si el DNS es local (laboratorio), asegúrate de que los contenedores usen tu servidor DNS

---

## INSTRUCCIÓN 4: Generar los Certificados TLS

Tienes dos opciones según tu entorno:

### Opción A: Certificados Reales con Let's Encrypt (dominio público)
- Usa certbot en el modo standalone antes de levantar los contenedores
- Certbot se comunica con los servidores de Let's Encrypt para verificar que controlas el dominio
- Copia los archivos generados (fullchain.pem y privkey.pem) a la carpeta certs/
- Configura la variable SSL_TYPE=letsencrypt en el archivo .env

### Opción B: Certificados Autofirmados (laboratorio sin dominio público)
- Genera el certificado usando openssl directamente en el servidor
- El certificado es válido técnicamente pero los clientes mostrarán advertencia de "no confiable"
- Para laboratorio es suficiente; para producción real usar siempre Let's Encrypt
- Configura la variable SSL_TYPE=selfsigned en el archivo .env

> [!NOTE]
> Para la práctica de laboratorio, los certificados autofirmados son perfectamente aceptables. Los conceptos de cifrado son idénticos; solo cambia quién certifica la identidad del servidor.

---

## INSTRUCCIÓN 5: Levantar el Stack de Correo

### 5.1 Primer arranque
Una vez que tengas el archivo docker-compose.yml completo y el archivo .env configurado, levanta todos los servicios.

El primer arranque puede tardar entre 3 y 10 minutos porque Docker descarga las imágenes de los contenedores.

### 5.2 Verificar que todos los servicios estén corriendo
Después del arranque, comprueba que todos los contenedores tienen estado "Up" (no "Exited" ni "Restarting"). Si alguno falla, consulta sus logs para identificar el error.

### 5.3 Obtener la clave pública DKIM y publicarla en el DNS
El servidor genera automáticamente las claves DKIM en el primer arranque. Necesitas extraer la clave pública y publicarla en el DNS.

**Cómo extraerla:**
Dentro del contenedor del servidor de correo, navega a la carpeta de claves DKIM. Encontrarás un archivo con extensión `.txt` que contiene el valor exacto que debes copiar al registro DNS.

**Cómo publicarla:**
- Tipo: TXT
- Nombre: mail._domainkey
- Valor: el contenido del archivo .txt (comienza con `v=DKIM1; k=rsa; p=`)

---

## INSTRUCCIÓN 6: Crear las Cuentas de Usuario

El proyecto docker-mailserver incluye un script llamado `setup.sh` para gestionar cuentas.

### 6.1 Crear la cuenta director
Ejecuta el script de configuración para añadir la primera cuenta. Se te pedirá una contraseña. Elige una de al menos 12 caracteres con letras, números y símbolos.

### 6.2 Crear la cuenta admin
Repite el proceso para la segunda cuenta.

### 6.3 Verificar las cuentas creadas
Puedes listar todas las cuentas existentes usando el mismo script con la opción de listar. Las contraseñas se muestran hasheadas (no en texto plano), lo cual es correcto.

---

## INSTRUCCIÓN 7: Levantar el Portal Webmail Roundcube

### 7.1 Verificar la comunicación interna
El contenedor de Roundcube debe poder resolver el nombre `mailserver` (el nombre del servicio en docker-compose). Esto funciona automáticamente cuando ambos servicios están en la misma red Docker.

### 7.2 Acceder al portal desde el navegador
Abre tu navegador y navega a:
- http://localhost (o la IP del servidor) — debe redirigir automáticamente a HTTPS
- https://localhost — deberías ver el portal de login de Roundcube

Si el certificado es autofirmado, el navegador mostrará una advertencia. Para continuar en laboratorio, acepta el riesgo y continúa.

### 7.3 Verificar la personalización institucional
Una vez dentro del portal, confirma que:
- El campo de usuario tiene "reprobados.com" como dominio por defecto (solo necesitas escribir la parte antes del @)
- El nombre de la aplicación dice "Correo Corporativo Reprobados"
- La interfaz está en español

---

## INSTRUCCIÓN 8: Configurar Thunderbird (Cliente de Escritorio)

Para la Prueba 12.1 necesitas configurar Thunderbird como cliente adicional.

### Datos de configuración para la cuenta director

| Campo | Valor |
|-------|-------|
| Servidor de correo entrante | mail.reprobados.com |
| Puerto IMAP | 993 |
| Seguridad IMAP | SSL/TLS |
| Servidor de correo saliente | mail.reprobados.com |
| Puerto SMTP | 587 |
| Seguridad SMTP | STARTTLS |
| Autenticación | Contraseña normal |
| Usuario | director@reprobados.com |

> [!NOTE]
> Si usas certificado autofirmado, Thunderbird mostrará una advertencia de certificado. Acepta la excepción de seguridad para continuar (solo en entorno de laboratorio).

---

## INSTRUCCIÓN 9: Ejecutar las Pruebas de Aceptación

### PRUEBA 12.1 — Envío y Recepción Local

**Objetivo:** Demostrar que dos cuentas en el mismo servidor pueden intercambiar correos.

**Pasos:**
1. Abre Thunderbird con la cuenta director@reprobados.com
2. Redacta un correo nuevo dirigido a admin@reprobados.com
3. Asunto sugerido: "Prueba de funcionamiento 12.1 - [fecha de hoy]"
4. Envía el correo
5. Espera 10-30 segundos
6. Accede a Roundcube con admin@reprobados.com
7. Verifica que el correo aparece en la bandeja de entrada

**Evidencia a capturar:**
- Captura de pantalla del correo enviado en Thunderbird
- Captura de pantalla del correo recibido en Roundcube
- Captura de pantalla de la bandeja sin errores de cifrado

**Criterio de éxito:** El correo llega en menos de 1 minuto y se puede abrir sin advertencias de cifrado.

---

### PRUEBA 12.2 — Auditoría de Registros

**Objetivo:** Verificar que el sistema registra el flujo completo de cada correo.

**Pasos:**
1. Primero realiza el envío de la Prueba 12.1 si no lo hiciste aún
2. Accede al archivo de log del servidor de correo
3. El archivo está en el volumen montado en tu servidor host (carpeta logs/)
4. Busca las líneas correspondientes a la hora del envío
5. Identifica y anota las siguientes líneas del log:
   - Línea de conexión del cliente (aparece la IP de origen)
   - Línea de autenticación exitosa (aparece el usuario que se autenticó)
   - Línea de aceptación del mensaje (aparece el tamaño y el ID del mensaje)
   - Línea de entrega al destinatario (aparece "status=sent" o "delivered")

**Evidencia a capturar:**
- Captura de pantalla o copia del fragmento del log mostrando las 4 líneas clave

**Qué buscar en el log (formato típico de Postfix):**
```
Jun 19 21:30:01 mail postfix/smtpd[1234]: connect from director.reprobados.com[172.20.0.5]
Jun 19 21:30:01 mail postfix/smtpd[1234]: NOQUEUE: client=director.reprobados.com, sasl_method=PLAIN, sasl_username=director@reprobados.com
Jun 19 21:30:01 mail postfix/cleanup[1235]: message-id=<abc123@mail.reprobados.com>
Jun 19 21:30:02 mail postfix/qmgr[1236]: from=<director@reprobados.com>, size=1024, nrcpt=1
Jun 19 21:30:02 mail postfix/lmtp[1237]: to=<admin@reprobados.com>, status=sent (250 2.0.0 OK)
```

**Criterio de éxito:** El log muestra las 4 etapas: conexión, autenticación, recepción del mensaje y entrega exitosa.

---

### PRUEBA 12.3 — Verificación de Seguridad Fail2ban

**Objetivo:** Demostrar que el sistema bloquea automáticamente intentos de acceso no autorizados.

**ADVERTENCIA:** Realiza esta prueba desde una máquina diferente al servidor (otra VM, otro equipo en la red) para que el bloqueo sea efectivo. Si lo haces desde el mismo servidor, podrías bloquearte el acceso.

**Pasos:**
1. Desde una máquina diferente, intenta conectarte por IMAP al servidor
2. Usa un cliente de línea de comandos (telnet o openssl s_client)
3. Intenta autenticarte con usuario existente pero contraseña incorrecta
4. Repite el intento 5 veces o más en menos de 10 minutos
5. En el sexto intento, la conexión debería ser rechazada o ignorada
6. En el servidor, verifica el log de Fail2ban para confirmar el bloqueo
7. Verifica también las reglas del firewall del host para ver la IP bloqueada

**Dónde ver el bloqueo:**
- En el log de fail2ban (carpeta logs/ del proyecto)
- En las reglas de iptables del servidor (requiere acceso al host)

**Cómo desbloquear una IP después de la prueba:**
Usa el comando de fail2ban-client para desbloquear manualmente la IP de prueba, así puedes seguir trabajando normalmente.

**Evidencia a capturar:**
- Captura de los intentos fallidos desde la máquina atacante
- Captura del log de fail2ban mostrando la IP baneada
- Captura de las reglas de firewall mostrando la IP bloqueada

**Criterio de éxito:** La IP queda bloqueada automáticamente sin intervención del administrador, y el log registra la acción.

---

### PRUEBA 13.4 — Integridad de Respaldo

**Objetivo:** Demostrar la capacidad de recuperación ante pérdida de datos.

**Pasos:**

**Fase 1: Crear una referencia**
1. Envía un correo específico para esta prueba, con asunto "CORREO DE PRUEBA 13.4 - NO BORRAR"
2. Verifica que llega al buzón de admin@reprobados.com
3. Toma nota de la hora de llegada y el contenido

**Fase 2: Crear el respaldo**
4. Ejecuta manualmente el script de respaldo (o espera el ciclo automático de 24h)
5. Verifica que se creó el archivo comprimido en la carpeta backups/daily/
6. Anota el nombre del archivo y su tamaño

**Fase 3: Simular pérdida de datos**
7. Borra el correo "CORREO DE PRUEBA 13.4" desde Roundcube (vacía también la papelera)
8. Verifica que ya no aparece en la bandeja de entrada ni en la papelera

**Fase 4: Restaurar**
9. Detén el contenedor del servidor de correo (para evitar escrituras durante la restauración)
10. Elimina el contenido actual del volumen mail_data
11. Extrae el archivo de respaldo comprimido al volumen mail_data
12. Reinicia el contenedor del servidor de correo
13. Abre Roundcube con admin@reprobados.com
14. Verifica que el correo "CORREO DE PRUEBA 13.4" reaparece con la misma fecha y contenido

**Evidencia a capturar:**
- Captura del correo existente antes del borrado
- Captura de la bandeja vacía (después del borrado)
- Captura del proceso de restauración en la terminal
- Captura del correo reaparecido con metadatos intactos

**Criterio de éxito:** El correo reaparece exactamente como estaba, con la misma fecha, remitente, asunto y contenido del mensaje.

---

### PRUEBA 13.5 — Inicio de Sesión Institucional

**Objetivo:** Validar el acceso al portal webmail desde el navegador.

**Pasos:**
1. Abre un navegador web en cualquier equipo de la red
2. Navega a https://mail.reprobados.com (o la IP del servidor si no tienes DNS configurado)
3. Acepta el certificado autofirmado si aparece la advertencia (solo laboratorio)
4. En el campo de usuario, escribe solo "director" (el dominio @reprobados.com debería completarse automáticamente)
5. Escribe la contraseña de director
6. Haz clic en Iniciar Sesión
7. Verifica que la bandeja de entrada carga correctamente

**Evidencia a capturar:**
- Captura de la página de login mostrando el dominio predeterminado
- Captura de la bandeja de entrada cargada correctamente con los correos existentes

**Criterio de éxito:** El portal carga la bandeja de entrada sin errores y muestra los correos enviados y recibidos anteriormente.

---

### PRUEBA 13.6 — Envío de Adjuntos y Seguridad

**Objetivo:** Verificar la integridad de archivos adjuntos transmitidos por el portal web.

**Pasos:**

**Preparación:**
1. Crea un archivo de prueba en tu computadora (por ejemplo, una imagen o un PDF pequeño)
2. Calcula su hash MD5 antes de enviarlo (para verificar integridad después)

**Envío:**
3. Inicia sesión en Roundcube como director@reprobados.com
4. Haz clic en Redactar nuevo mensaje
5. Dirígelo a admin@reprobados.com
6. Adjunta el archivo de prueba
7. Escribe un asunto descriptivo: "Prueba 13.6 - Adjunto con verificación de integridad"
8. Envía el correo

**Verificación:**
9. Abre Roundcube como admin@reprobados.com
10. Abre el correo recibido
11. Descarga el archivo adjunto
12. Calcula el hash MD5 del archivo descargado
13. Compara con el hash del archivo original

**Evidencia a capturar:**
- Captura del correo redactado con el adjunto
- Captura del correo recibido mostrando el adjunto disponible
- Captura de la verificación de hash (ambos valores deben ser idénticos)

**Criterio de éxito:** El archivo descargado tiene el mismo hash MD5 que el original (0 bytes modificados durante el tránsito).

---

### PRUEBA 13.7 — Persistencia de Preferencias

**Objetivo:** Verificar que MariaDB guarda correctamente las preferencias del usuario.

**Pasos:**

**Fase 1: Hacer cambios**
1. Inicia sesión en Roundcube como admin@reprobados.com
2. Ve a Configuración → Preferencias → Interfaz de usuario
3. Cambia el idioma de la interfaz (si está en español, cambia a inglés, o viceversa)
4. Guarda los cambios
5. Ve a Libreta de direcciones → Nueva entrada
6. Agrega un contacto de prueba: Nombre "Contacto Prueba", Email "prueba@test.com"
7. Guarda el contacto

**Fase 2: Reiniciar el contenedor**
8. Ve a la terminal del servidor
9. Detén el contenedor de Roundcube
10. Vuelve a iniciarlo
11. Espera 30 segundos a que esté disponible

**Fase 3: Verificar persistencia**
12. Vuelve al navegador y recarga la página
13. Inicia sesión nuevamente como admin@reprobados.com
14. Verifica que la interfaz está en el idioma que configuraste
15. Ve a Libreta de direcciones y verifica que el contacto de prueba sigue ahí

**Evidencia a capturar:**
- Captura del cambio de idioma guardado
- Captura del contacto agregado
- Captura de la pantalla después del reinicio mostrando que los cambios persisten

**Criterio de éxito:** El idioma y el contacto persisten después del reinicio del contenedor, demostrando que MariaDB almacena correctamente las preferencias.

---

## INSTRUCCIÓN 10: Preparar el Informe de la Práctica

El informe final debe incluir tres secciones principales:

### Sección A: Orquestación (para el informe)

Debes incluir en el informe:
1. El archivo docker-compose.yml completo con todos los servicios (mailserver y webmail)
2. Una explicación de cada servicio definido: qué imagen usa, qué puertos expone, qué volúmenes monta, qué variables de entorno recibe
3. El diagrama de red Docker mostrando cómo se comunican los contenedores internamente
4. Una justificación de por qué cada servicio está en la misma red Docker

### Sección B: Seguridad (para el informe)

Documenta cómo funciona el cifrado de extremo a extremo en el sistema:
1. **Desde el navegador al servidor web:** Explica cómo HTTPS/TLS protege las credenciales del usuario cuando hace login en Roundcube
2. **Desde el webmail al servidor de correo:** Explica cómo TLS protege la comunicación interna entre Roundcube y Dovecot (IMAP) y entre Roundcube y Postfix (SMTP)
3. **Desde el servidor al mundo exterior:** Explica cómo TLS protege los correos en tránsito entre tu servidor Postfix y los servidores externos
4. **DKIM y SPF:** Explica cómo estas tecnologías protegen la identidad del remitente y por qué previenen el spoofing

### Sección C: Matriz de Pruebas Extendida (para el informe)

Crea una tabla con todas las pruebas ejecutadas:

| ID | Descripción | Cliente Usado | Resultado Obtenido | Capturas |
|----|-------------|---------------|-------------------|---------|
| 12.1 | Envío/recepción entre cuentas locales | Thunderbird | [tu resultado] | [adjunta capturas] |
| 12.1b | Envío/recepción entre cuentas locales | Roundcube Web | [tu resultado] | [adjunta capturas] |
| 12.2 | Verificación de logs de auditoría | Terminal/SSH | [tu resultado] | [adjunta capturas] |
| 12.3 | Bloqueo por Fail2ban | Terminal remota | [tu resultado] | [adjunta capturas] |
| 13.4 | Restauración de respaldo | Terminal/SSH | [tu resultado] | [adjunta capturas] |
| 13.5 | Login en Roundcube | Firefox/Chrome | [tu resultado] | [adjunta capturas] |
| 13.6 | Envío de adjunto con verificación MD5 | Roundcube Web | [tu resultado] | [adjunta capturas] |
| 13.7 | Persistencia de preferencias | Roundcube Web | [tu resultado] | [adjunta capturas] |

---

## Checklist Final de Verificación

Antes de entregar la práctica, verifica que cumples con todos los puntos:

### Stack de Correo
- [ ] Todos los contenedores (mailserver, roundcube, mariadb) están corriendo sin errores
- [ ] Puerto 25 acepta conexiones externas (verificable con telnet o nmap desde otra máquina)
- [ ] Puerto 587 acepta conexiones autenticadas (verificable con Thunderbird)
- [ ] Puerto 993 acepta conexiones IMAP cifradas (verificable con Thunderbird)
- [ ] Puerto 443 muestra el portal Roundcube (verificable con navegador)

### Cuentas y Correo
- [ ] director@reprobados.com existe y puede enviar correos
- [ ] admin@reprobados.com existe y puede recibir correos
- [ ] Los correos entre cuentas locales se entregan en menos de 1 minuto

### Seguridad
- [ ] TLS está activo en Postfix (verificable con `openssl s_client -connect mail.reprobados.com:587 -starttls smtp`)
- [ ] TLS está activo en Dovecot (verificable con `openssl s_client -connect mail.reprobados.com:993`)
- [ ] HTTPS está activo en Roundcube (verificable en el navegador)
- [ ] DKIM está configurado y la clave pública está en el DNS
- [ ] SPF está configurado en el DNS
- [ ] Fail2ban está activo y monitoreando los logs

### Logs y Respaldos
- [ ] El archivo mail.log se genera y contiene entradas de los correos enviados
- [ ] El script de respaldo funciona y genera un archivo comprimido en backups/daily/
- [ ] La restauración de respaldo fue probada y funcionó correctamente

### Portal Web
- [ ] Roundcube muestra "reprobados.com" como dominio predeterminado en el login
- [ ] El nombre de la aplicación está personalizado
- [ ] Los adjuntos se envían y reciben con integridad verificable
- [ ] Las preferencias persisten después de reiniciar el contenedor de Roundcube

### Pruebas de Aceptación
- [ ] Prueba 12.1 completada con evidencia fotográfica
- [ ] Prueba 12.2 completada con evidencia del log
- [ ] Prueba 12.3 completada con evidencia del bloqueo
- [ ] Prueba 13.4 completada con evidencia de restauración
- [ ] Prueba 13.5 completada con evidencia del portal funcionando
- [ ] Prueba 13.6 completada con verificación de hash MD5
- [ ] Prueba 13.7 completada con evidencia de persistencia

---

## Solución de Problemas Comunes

| Síntoma | Causa probable | Qué revisar |
|---------|----------------|-------------|
| El contenedor mailserver no inicia | Permisos de carpetas incorrectos | Verifica que la carpeta config/ tenga los permisos correctos |
| Los correos no llegan entre cuentas | Postfix no reconoce el dominio como local | Verifica la variable DOMAINNAME en .env |
| Thunderbird no conecta por IMAP | Puerto 993 bloqueado o TLS mal configurado | Verifica el firewall del host y los certificados |
| Roundcube muestra error de base de datos | MariaDB no está lista cuando Roundcube inicia | Agrega una condición de espera (depends_on con healthcheck) |
| Fail2ban no bloquea IPs | Los logs no están siendo leídos correctamente | Verifica que el volumen de logs está correctamente montado |
| DKIM no funciona | La clave pública no está en el DNS | Espera propagación DNS o verifica el registro TXT |
| Error de certificado en Thunderbird | Usando certificado autofirmado | Acepta la excepción de seguridad manualmente |
