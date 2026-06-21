# Plan de Implementación: Servidor de Correo Privado Corporativo
## Dominio: reprobados.com · Stack: Docker Compose

---

## Resumen Ejecutivo

Este documento define el plan técnico y organizacional para desplegar una solución de correo electrónico **completamente autónoma y soberana** basada en contenedores Docker. La solución cubre desde la transferencia de mensajes hasta el acceso web institucional, garantizando que ningún dato salga de la infraestructura de la organización.

---

## Arquitectura General del Sistema

```
INTERNET
    │
    ▼ Puerto 25 (SMTP entrante)
┌──────────────────────────────────────────────────────────┐
│                   RED DOCKER PRIVADA                     │
│                                                          │
│  ┌──────────┐    ┌──────────┐    ┌──────────────────┐   │
│  │ POSTFIX  │◄──►│  RSPAMD  │    │    FAIL2BAN      │   │
│  │  (MTA)   │    │ (AntiSp) │    │  (Intrusiones)   │   │
│  │Puerto:25 │    │          │    │                  │   │
│  │Port: 587 │    └──────────┘    └──────────────────┘   │
│  └────┬─────┘                                            │
│       │ Entrega local                                    │
│  ┌────▼─────┐    ┌──────────┐    ┌──────────────────┐   │
│  │ DOVECOT  │    │ OPENDKIM │    │    ROUNDCUBE     │   │
│  │  (MDA)   │◄──►│  (DKIM)  │    │   (Webmail UI)   │   │
│  │IMAP:993  │    │          │    │  Puerto: 80/443   │   │
│  │POP3: 995 │    └──────────┘    └──────┬───────────┘   │
│  └────┬─────┘                           │               │
│       │                          ┌──────▼───────────┐   │
│  ┌────▼─────────────────────┐    │     MARIADB      │   │
│  │  VOLUMEN: mail_data      │    │  (Preferencias)  │   │
│  │  /var/mail (buzones)     │    └──────────────────┘   │
│  └──────────────────────────┘                            │
└──────────────────────────────────────────────────────────┘
         │
         ▼ Respaldo comprimido cada 24h → /backups/
```

---

## Fases del Proyecto

### FASE 1 · Preparación del Entorno (Día 1)
**Objetivo:** Tener el host listo para recibir contenedores.

| # | Tarea | Detalle |
|---|-------|---------|
| 1.1 | Verificar requisitos del host | Docker Engine mayor o igual a 24, Docker Compose v2, puertos 25/80/443/587/993/995 libres |
| 1.2 | Crear estructura de directorios del proyecto | Carpeta raíz con subcarpetas para config, certs, logs, backups |
| 1.3 | Definir variables de entorno | Archivo .env con dominio, usuarios iniciales, rutas de volúmenes |
| 1.4 | Reservar IP estática en el host | Necesaria para que el registro MX del DNS apunte correctamente |

---

### FASE 2 · Identidad DNS (Día 1-2)
**Objetivo:** Configurar los registros DNS para que el dominio reprobados.com apunte al servidor.

| Registro | Tipo | Valor | Propósito |
|----------|------|-------|-----------|
| reprobados.com | MX | 10 mail.reprobados.com | Indica cuál servidor recibe correos |
| mail.reprobados.com | A | IP_DEL_HOST | Resuelve el nombre del servidor |
| reprobados.com | TXT | "v=spf1 ip4:IP -all" | Autoriza al servidor a enviar |
| _dmarc.reprobados.com | TXT | "v=DMARC1; p=quarantine; rua=mailto:admin@reprobados.com" | Política de autenticación |
| mail._domainkey.reprobados.com | TXT | Clave pública DKIM generada | Verificación criptográfica del remitente |

> [!IMPORTANT]
> El registro DKIM TXT solo puede completarse **después** de generar las claves en la Fase 3. Dejar pendiente hasta ese momento.

---

### FASE 3 · Stack de Correo – docker-compose (Día 2-3)
**Objetivo:** Levantar Postfix + Dovecot + Rspamd + Fail2ban + OpenDKIM como servicios orquestados.

#### 3.1 Servicio: Postfix (SMTP)
- Imagen base: docker.io/mailserver/docker-mailserver
- Puertos expuestos: 25 (recepción MX), 587 (submission autenticado), 465 (SMTPS)
- Forzar TLS en todos los puertos con certificados generados en 3.3
- Configurar mynetworks solo para la red Docker interna

#### 3.2 Servicio: Dovecot (IMAP/POP3)
- Integrado en la misma imagen docker-mailserver
- Puertos: 993 (IMAPS), 995 (POP3S)
- Autenticación: contraseñas hasheadas SHA-512
- Directorios de buzones: mapeados al volumen mail_data

#### 3.3 Servicio: Rspamd (Antispam/Antivirus)
- Umbral de rechazo configurable (por defecto: 15 puntos)
- Integrar ClamAV para escaneo de archivos adjuntos
- Panel de administración web disponible internamente

#### 3.4 Servicio: Fail2ban (IPS)
- Monitorear /var/log/mail.log dentro del contenedor
- Configuración: 5 intentos fallidos → bloqueo de 24 horas
- Jails activos: postfix, dovecot, roundcube

#### 3.5 Servicio: OpenDKIM
- Generar par de claves RSA-2048 por dominio
- Firmar todos los correos salientes
- Exportar la clave pública para agregar al DNS (completar Fase 2)

#### 3.6 Volúmenes nombrados (persistencia)

| Nombre del Volumen | Ruta en Contenedor | Contenido |
|--------------------|--------------------|-----------|
| mail_data | /var/mail | Buzones de todos los usuarios |
| mail_state | /var/mail-state | Estado interno del MTA |
| mail_logs | /var/log/mail | Registros de auditoría |
| mail_config | /tmp/docker-mailserver | Configuraciones persistentes |
| dkim_keys | /tmp/docker-mailserver/opendkim/keys | Claves DKIM privadas |

---

### FASE 4 · Seguridad y Certificados TLS (Día 3)
**Objetivo:** Cifrar todas las comunicaciones en tránsito.

| Sub-tarea | Descripción |
|-----------|-------------|
| 4.1 Generación de certificados | Usar certbot (Let's Encrypt) o autofirmados para entorno de laboratorio |
| 4.2 Configuración TLS en Postfix | smtpd_tls_cert_file, smtpd_tls_key_file, smtp_tls_security_level = may |
| 4.3 Configuración TLS en Dovecot | ssl_cert, ssl_key, deshabilitar ssl = no |
| 4.4 Configuración HTTPS en Roundcube | Nginx como proxy inverso con redirect 80→443 |
| 4.5 Renovación automática | Cron diario que compruebe y renueve certificados |

> [!CAUTION]
> Las claves privadas TLS y DKIM **nunca** deben incluirse en imágenes Docker ni en repositorios de código fuente. Siempre se montan como volúmenes externos.

---

### FASE 5 · Gestión de Usuarios (Día 3)
**Objetivo:** Crear las cuentas de correo institucionales.

| Cuenta | Buzón | Rol |
|--------|-------|-----|
| director@reprobados.com | /var/mail/reprobados.com/director | Prueba de envío/recepción |
| admin@reprobados.com | /var/mail/reprobados.com/admin | Administración y auditoría |

- Herramienta: script setup.sh incluido en docker-mailserver
- Contraseñas: mínimo 12 caracteres, almacenadas con hash SHA-512 en /tmp/docker-mailserver/postfix-accounts.cf

---

### FASE 6 · Portal Webmail Roundcube (Día 4)
**Objetivo:** Desplegar interfaz gráfica web para acceso al correo.

#### 6.1 Servicio: Roundcube
- Imagen: roundcube/roundcubemail:latest
- Puerto expuesto: 443 (HTTPS)
- Conexión IMAP: apunta a mailserver:993 (nombre de servicio Docker)
- Conexión SMTP: apunta a mailserver:587 (STARTTLS)
- Variable de sesión: expiración a los 30 minutos de inactividad

#### 6.2 Servicio: MariaDB (Base de datos del webmail)
- Imagen: mariadb:10.11
- Datos persistidos en volumen roundcube_db
- Solo accesible desde la red Docker interna (sin puerto expuesto al host)

#### 6.3 Personalización Institucional

| Elemento | Configuración |
|----------|---------------|
| Logo | Reemplazar el SVG en la carpeta del skin activo |
| Dominio por defecto | username_domain = 'reprobados.com' |
| Nombre de la app | product_name = 'Correo Corporativo Reprobados' |
| Idioma | language = 'es_ES' |

---

### FASE 7 · Logging y Auditoría (Día 4)
**Objetivo:** Garantizar trazabilidad de todos los mensajes.

| Log | Ubicación | Información registrada |
|-----|-----------|------------------------|
| mail.log | /var/log/mail/mail.log | Flujo completo SMTP: origen, destino, resultado |
| dovecot.log | /var/log/mail/dovecot.log | Conexiones IMAP: IP, usuario, hora |
| rspamd.log | /var/log/mail/rspamd.log | Puntuación de spam de cada mensaje |
| fail2ban.log | /var/log/mail/fail2ban.log | IPs bloqueadas y razón del bloqueo |
| roundcube_errors.log | /var/www/html/logs/errors.log | Errores de sesión web |

- Rotación: logrotate configurado para rotar cada 7 días, conservar 90 días
- Todos los volúmenes de logs montados en el host para acceso del administrador de auditoría

---

### FASE 8 · Estrategia de Respaldo (Día 5)
**Objetivo:** Garantizar recuperación ante desastres de los buzones.

#### Política de Respaldos

| Frecuencia | Tipo | Destino | Retención |
|------------|------|---------|-----------|
| Cada 24 horas | Incremental comprimido (.tar.gz) | /backups/daily/ | 7 días |
| Semanal (lunes 02:00) | Completo comprimido | /backups/weekly/ | 4 semanas |
| Mensual (día 1, 03:00) | Completo + verificación MD5 | /backups/monthly/ | 12 meses |

#### Elementos a respaldar
1. Volumen mail_data → buzones de correo completos
2. Volumen mail_config → configuración de cuentas y filtros
3. Volumen dkim_keys → claves criptográficas
4. Volumen roundcube_db → preferencias y libretas de direcciones
5. Archivo .env y docker-compose.yml → configuración de orquestación

#### Script de respaldo (descripción funcional)
- Detiene escrituras temporalmente (snapshot del volumen)
- Comprime con tar incluyendo fecha y dominio en el nombre del archivo
- El nombre del archivo incluye hash MD5 para verificación de integridad
- Elimina respaldos más antiguos que el periodo de retención
- Registra resultado en /var/log/backup.log

---

## Matriz de Pruebas de Aceptación

| ID | Prueba | Componente | Criterio de Éxito |
|----|--------|-----------|-------------------|
| 12.1 | Envío y recepción local con Thunderbird | Postfix + Dovecot | Correo llega sin errores de cifrado |
| 12.2 | Auditoría de registros en mail.log | Logging | Log muestra conexión → auth → transferencia → desconexión |
| 12.3 | Bloqueo Fail2ban tras 5 intentos fallidos | Fail2ban | IP bloqueada automáticamente en firewall |
| 13.4 | Restauración de respaldo e integridad | Backup Script | Correo reaparece sin pérdida de metadatos |
| 13.5 | Inicio de sesión en Roundcube | Webmail | Bandeja de entrada carga correctamente |
| 13.6 | Envío de adjuntos desde portal web | Roundcube + Postfix | Archivo adjunto recibido con integridad |
| 13.7 | Persistencia de preferencias del webmail | MariaDB | Cambios persisten tras reinicio del contenedor |

---

## Dependencias entre Fases

```
Fase 1 (Entorno)
    └──► Fase 2 (DNS)
    └──► Fase 3 (Stack Docker) ──► Fase 5 (Usuarios)
              └──► Fase 4 (TLS) ──► Fase 6 (Webmail)
                       └──► Fase 7 (Logging)
                       └──► Fase 8 (Respaldo)
                                         └──► Pruebas 12 y 13
```

---

## Entregables del Proyecto

| # | Entregable | Fase | Formato |
|---|-----------|------|---------|
| E1 | Archivo docker-compose.yml con todos los servicios | 3 + 6 | YAML |
| E2 | Configuración TLS documentada | 4 | Documento + capturas |
| E3 | Cuentas de usuario creadas y funcionales | 5 | Evidencia de pruebas |
| E4 | Script de respaldo funcional | 8 | Shell script + log |
| E5 | Evidencia de las 7 pruebas de aceptación | Todas | Capturas + logs |
| E6 | Informe final (3 documentos) | Todas | Markdown / PDF |
