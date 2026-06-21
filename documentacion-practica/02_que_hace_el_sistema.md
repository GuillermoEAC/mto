# ¿Qué Hace el Sistema? Explicación Técnica Completa
## Servidor de Correo Privado · reprobados.com

---

## 1. Visión General

Este sistema es un **servidor de correo electrónico autoprovisionado** que reemplaza servicios como Gmail, Outlook o Yahoo dentro de una organización. Todos los correos, contraseñas, adjuntos y preferencias viven **únicamente** en los servidores de la propia organización: ningún dato viaja a infraestructura de terceros.

La diferencia clave con un proveedor de correo comercial:

| Aspecto | Proveedor Externo (Gmail) | Nuestro Servidor Privado |
|---------|--------------------------|--------------------------|
| Dónde viven los datos | Servidores de Google (EE.UU.) | Infraestructura propia |
| Quién puede leerlos | Google + gobiernos con órdenes judiciales | Solo el administrador designado |
| Costo mensual | Por usuario | Solo infraestructura propia |
| Auditoría de acceso | No disponible | Control total con logs propios |
| Cumplimiento normativo | Limitado | Total (GDPR, LFPDPPP, etc.) |

---

## 2. Los Protocolos: El Idioma del Correo Electrónico

### SMTP — Simple Mail Transfer Protocol
**¿Qué hace?** Transporta correos de un servidor a otro, como el sistema postal entre ciudades.

**Analogía:** SMTP es el camión de mensajería que lleva el sobre desde tu oficina hasta la oficina del destinatario. No abre el sobre, solo lo transporta.

**Detalles técnicos:**
- Puerto 25: Comunicación entre servidores (servidor a servidor, sin autenticación de usuario)
- Puerto 587: Envío autenticado desde clientes (Thunderbird, Roundcube → servidor)
- Puerto 465: SMTP sobre SSL/TLS directo (modo heredado pero aún usado)
- El servidor Postfix gestiona estos tres puertos

### IMAP — Internet Message Access Protocol
**¿Qué hace?** Permite al cliente (Thunderbird, Roundcube) leer y gestionar los correos que están almacenados en el servidor, sin descargarlos permanentemente.

**Analogía:** IMAP es como ver los documentos de una caja fuerte a través de una ventana de cristal. Los documentos siempre quedan en la caja; tú solo los lees y organizas desde fuera.

**Detalles técnicos:**
- Puerto 993: IMAP sobre TLS (cifrado siempre activo)
- Los correos permanecen en el servidor (volumen mail_data)
- Permite sincronización entre múltiples dispositivos
- El servidor Dovecot gestiona este puerto

### TLS — Transport Layer Security
**¿Qué hace?** Crea un túnel cifrado entre dos puntos de comunicación para que nadie en el camino pueda leer el contenido.

**Analogía:** TLS es como poner el sobre dentro de una caja fuerte portátil que solo pueden abrir el remitente y el destinatario.

**Importancia en nuestro sistema:**
- Postfix usa TLS para cifrar el tránsito SMTP
- Dovecot usa TLS para cifrar las sesiones IMAP
- Nginx usa TLS (HTTPS) para cifrar la sesión web en Roundcube
- Sin TLS, cualquier persona en la red podría leer las contraseñas y correos en texto plano

---

## 3. Los Componentes: Qué Hace Cada Pieza

### POSTFIX — El Agente de Transferencia de Correo (MTA)

**Rol:** Es la "puerta principal" del servidor de correo. Recibe correos desde Internet y los entrega a Dovecot para que los guarde.

**Qué hace concretamente:**
1. Escucha el puerto 25 esperando correos de otros servidores del mundo
2. Verifica que el dominio destino (@reprobados.com) le corresponde
3. Pasa el correo a Rspamd para análisis de spam antes de aceptarlo
4. Si pasa el filtro, entrega el correo a Dovecot para guardarlo en el buzón
5. Para correos salientes: recibe el correo del usuario autenticado (puerto 587), solicita firma DKIM a OpenDKIM, y lo envía al servidor destino

**Archivos de configuración clave:**
- main.cf: Configuración principal (dominio, TLS, límites de tamaño)
- master.cf: Definición de servicios y puertos activos
- postfix-accounts.cf: Lista de buzones válidos

---

### DOVECOT — El Agente de Entrega de Correo (MDA)

**Rol:** Es la "bodega" del sistema. Guarda los correos en los buzones de cada usuario y permite que los clientes los lean mediante IMAP.

**Qué hace concretamente:**
1. Recibe los correos ya aceptados de Postfix y los escribe en el sistema de archivos
2. Organiza cada correo en carpetas: INBOX, Enviados, Papelera, Spam
3. Cuando el cliente (Thunderbird o Roundcube) se conecta por IMAP, Dovecot verifica las credenciales
4. Entrega los correos al cliente para su visualización (sin moverlos del servidor)
5. Gestiona operaciones: marcar como leído, mover a carpeta, eliminar

**Formato de almacenamiento:** Maildir — cada correo es un archivo independiente dentro de una jerarquía de carpetas por usuario. Esto facilita los respaldos incrementales.

---

### RSPAMD — El Filtro Antispam e Inteligencia de Amenazas

**Rol:** Es el "guardia de seguridad" que inspecciona cada correo entrante antes de dejarlo pasar.

**Qué analiza:**
1. **Reputación del servidor remitente:** ¿La IP de origen está en listas negras?
2. **Verificación SPF:** ¿El servidor que envía está autorizado por el dominio que dice ser?
3. **Verificación DKIM:** ¿La firma criptográfica del correo es válida?
4. **Análisis de contenido:** ¿Tiene patrones típicos de phishing, fraude o spam?
5. **Archivos adjuntos:** Integración con ClamAV para escaneo de virus en archivos

**Sistema de puntuación:**
- Cada regla que se cumple suma o resta puntos al correo
- Por debajo de 6 puntos: correo limpio, se entrega normalmente
- Entre 6 y 15 puntos: marcado como spam, va a carpeta Spam
- Más de 15 puntos: rechazado directamente, no se acepta en el servidor

---

### FAIL2BAN — El Sistema de Prevención de Intrusiones (IPS)

**Rol:** Es el "portero electrónico" que bloquea automáticamente a atacantes que intentan adivinar contraseñas.

**Cómo funciona:**
1. Lee continuamente los archivos de log de Postfix y Dovecot
2. Detecta patrones de autenticación fallida repetida desde la misma IP
3. Cuando una IP acumula 5 fallos en un período definido (ej. 10 minutos), Fail2ban actualiza las reglas del firewall (iptables/nftables) para bloquear esa IP
4. El bloqueo dura 24 horas por defecto, luego se levanta automáticamente

**Ataques que previene:**
- Fuerza bruta en SMTP (intentar adivinar contraseñas de cuentas para enviar spam)
- Fuerza bruta en IMAP (intentar acceder a buzones ajenos)
- Fuerza bruta en el portal web Roundcube

---

### OPENDKIM — La Firma Digital de los Correos Salientes

**Rol:** Es el "sello notarial" que certifica que un correo realmente proviene de reprobados.com y no fue falsificado.

**Cómo funciona la criptografía DKIM:**
1. Se genera un par de claves RSA-2048: una privada (secreta, en el servidor) y una pública (publicada en el DNS)
2. Cuando Postfix envía un correo, OpenDKIM toma un hash del contenido y lo firma con la clave privada
3. Esta firma se agrega como un encabezado especial del correo (DKIM-Signature)
4. El servidor receptor descarga la clave pública del DNS de reprobados.com
5. Usa esa clave pública para verificar que la firma es legítima
6. Si la firma es válida, el correo recibe puntos positivos de confianza y no es marcado como spam

**Por qué es importante:** Sin DKIM, cualquier persona puede enviar un correo diciendo que viene de director@reprobados.com. Con DKIM, el receptor puede verificar matemáticamente que el correo fue generado por alguien con acceso a la clave privada del servidor legítimo.

---

### SPF — Marco de Políticas del Remitente

**Rol:** Es la "lista blanca" oficial de servidores autorizados para enviar correos desde reprobados.com.

**Cómo funciona:**
1. Se publica un registro TXT en el DNS de reprobados.com
2. Ese registro dice: "Solo la IP X está autorizada a enviar correos desde @reprobados.com"
3. Cuando otro servidor recibe un correo de @reprobados.com, consulta ese registro DNS
4. Si la IP del servidor que envió coincide con la lista, el correo pasa la verificación SPF
5. Si no coincide, el correo es sospechoso de ser falsificado (spoofing)

**Combinado con DKIM:** SPF verifica el servidor; DKIM verifica el contenido. Juntos forman una defensa doble contra el spoofing.

---

### ROUNDCUBE — El Portal Webmail

**Rol:** Es la "interfaz gráfica" que permite a los usuarios leer y enviar correos desde cualquier navegador web, sin necesidad de instalar ningún programa.

**Cómo funciona técnicamente:**
1. El usuario abre el navegador y va a https://mail.reprobados.com
2. Escribe sus credenciales (usuario y contraseña)
3. Roundcube (ejecutándose en PHP dentro de un contenedor Docker) se conecta internamente a Dovecot por IMAP para leer los correos
4. Renderiza los correos como páginas web HTML en el navegador del usuario
5. Cuando el usuario redacta un correo, Roundcube lo envía a Postfix por SMTP para su entrega
6. El usuario nunca se comunica directamente con SMTP o IMAP; Roundcube actúa como intermediario

**Ventaja de seguridad DLP (Data Loss Prevention):**
Como los correos no se descargan al dispositivo del usuario (a diferencia de Thunderbird), los datos siempre permanecen en el servidor. Si el laptop del empleado es robado, los correos no están en él.

---

### MARIADB — La Base de Datos del Portal Web

**Rol:** Almacena todo lo que Roundcube necesita "recordar" sobre cada usuario.

**Qué guarda:**
- Preferencias de interfaz: idioma, tema visual, tamaño de fuente
- Libreta de direcciones personal de cada usuario
- Identidades de envío configuradas
- Carpetas personalizadas y sus propiedades
- Historial de correos vistos (para marcar como leído de forma sincronizada)

**Importante:** MariaDB NO almacena los correos en sí. Los correos están en el volumen mail_data gestionado por Dovecot. MariaDB solo guarda metadatos de la aplicación web.

---

## 4. Flujo Completo de un Correo: De Principio a Fin

### Escenario: director@reprobados.com envía a admin@reprobados.com

```
PASO 1: El director abre Roundcube en su navegador (HTTPS puerto 443)
        │
PASO 2: Roundcube autentica al director con Dovecot (IMAP interno)
        │
PASO 3: El director redacta el correo y hace clic en "Enviar"
        │
PASO 4: Roundcube envía el correo a Postfix (SMTP interno, puerto 587)
        │
PASO 5: Postfix recibe el correo y solicita a OpenDKIM que lo firme digitalmente
        │
PASO 6: OpenDKIM añade la firma DKIM al encabezado del correo
        │
PASO 7: Postfix detecta que el destinatario es local (@reprobados.com)
        → NO necesita salir a Internet, entrega directamente a Dovecot
        │
PASO 8: Dovecot escribe el correo en el buzón de admin: /var/mail/reprobados.com/admin/
        │
PASO 9: Todo el flujo queda registrado en /var/log/mail/mail.log
        │
PASO 10: El admin abre Roundcube y Dovecot le muestra el nuevo correo
```

### Escenario: correo externo llega desde info@proveedor.com a admin@reprobados.com

```
PASO 1: El servidor de proveedor.com se conecta al puerto 25 de nuestro servidor
        │
PASO 2: Postfix verifica que el dominio @reprobados.com es nuestro
        │
PASO 3: Postfix pasa el correo a Rspamd para análisis
        │
PASO 4: Rspamd verifica SPF de proveedor.com, DKIM del mensaje, listas negras
        → Si pasa (bajo puntaje): continúa al paso 5
        → Si falla (alto puntaje): rechazado o movido a spam
        │
PASO 5: Postfix entrega el correo a Dovecot
        │
PASO 6: Dovecot lo escribe en /var/mail/reprobados.com/admin/
        │
PASO 7: El admin lo lee desde Roundcube o Thunderbird
```

---

## 5. El Sistema de Volúmenes: Por Qué los Datos No Se Pierden

Docker, por defecto, borra todos los datos de un contenedor cuando este se elimina. Los **volúmenes nombrados** son carpetas especiales gestionadas por Docker que viven **fuera** del contenedor, en el disco del host.

| Volumen | Qué pasaría si se pierde |
|---------|--------------------------|
| mail_data | Se pierden todos los correos de todos los usuarios |
| mail_config | Se pierden cuentas, contraseñas y configuraciones |
| dkim_keys | El servidor ya no puede firmar correos; los externos los marcarán como spam |
| roundcube_db | Se pierden preferencias y libretas de contactos de todos los usuarios |
| mail_logs | Se pierde el historial de auditoría |

Por esto, **el respaldo de estos volúmenes es la operación más crítica** del sistema.

---

## 6. La Cadena de Cifrado: Cómo Viaja Segura la Contraseña del Usuario

Desde que el usuario escribe su contraseña en el navegador hasta que llega al servidor:

```
[Teclado del usuario]
        │ (en memoria del navegador)
        ▼
[Navegador] ──TLS/HTTPS (puerto 443)──► [Nginx en el contenedor Roundcube]
                                                │ (desencripta el HTTPS)
                                                ▼
                                        [PHP de Roundcube]
                                                │ (reencripta para Dovecot)
                                                ▼
                                [TLS interno] ──► [Dovecot]
                                                        │
                                                        ▼
                                            [Verifica hash SHA-512]
                                            (contraseña nunca en texto
                                             plano en base de datos)
```

En ningún punto la contraseña viaja sin cifrar ni se almacena en texto plano.

---

## 7. Por Qué Este Sistema Supera a un Proveedor Externo para Uso Corporativo

### Soberanía de Datos
Los correos con estrategias comerciales, contratos, datos de clientes y secretos industriales nunca abandonan el edificio (o datacenter propio) de la organización.

### Cumplimiento Normativo
Muchas regulaciones (GDPR en Europa, Ley Federal de Protección de Datos Personales en México) requieren que los datos personales estén bajo control explícito de la organización que los recopila. Un servidor propio facilita enormemente esta demostración de control.

### Auditoría Total
Con los logs propios, el administrador puede saber exactamente cuándo se envió cada correo, desde qué IP, con qué resultado, qué archivos se adjuntaron. Esto es imposible con proveedores externos.

### Personalización Sin Límites
Límites de almacenamiento, dominios adicionales, reglas de filtrado, flujos de trabajo personalizados: todo es configurable sin pagar licencias adicionales.

### Sin Publicidad ni Minería de Datos
Los proveedores gratuitos analizan el contenido de los correos para mostrar publicidad relevante. Un servidor privado no tiene ningún incentivo para hacerlo.
