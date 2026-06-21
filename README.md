# Servidor de Correo Privado - reprobados.com

Este proyecto contiene una solución completa y soberana para desplegar un servidor de correo electrónico corporativo con cliente webmail, seguridad criptográfica (TLS y firmas DKIM/SPF) y sistema de respaldos automáticos.

---

## 📂 Estructura del Proyecto

El proyecto está organizado de la siguiente manera:

*   **`docker-compose.yml`**: Orquestación de los servicios (Mailserver, MariaDB, Roundcube y Proxy Nginx).
*   **`.env`**: Archivo de variables de entorno y contraseñas.
*   **`certs/`**: Directorio con los certificados SSL/TLS autofirmados generados (`cert.pem` y `key.pem`).
*   **`config/`**:
    *   `nginx.conf`: Configuración del proxy inverso Nginx para HTTPS forzado.
    *   `roundcube.php`: Configuración personalizada para Roundcube (config.inc.php).
    *   `manage-users.sh` / `manage-users.ps1`: Scripts interactivos para gestionar las cuentas de correo fácilmente.
*   **`backups/`**:
    *   `backup.sh` / `backup.ps1`: Scripts para realizar copias de seguridad de los buzones con hash MD5 y rotación de 7 días.
*   **`logs/`**: Directorio donde se guardan los logs del servidor para auditoría.
*   **`documentacion-practica/`**: Contiene la documentación teórica y operativa detallada.

---

## 🚀 Instrucciones de Despliegue

### 1. Iniciar los Servicios
Para iniciar la infraestructura de contenedores, ejecuta el siguiente comando en la carpeta raíz del proyecto:

```bash
docker compose up -d
```

Esto descargará las imágenes y levantará los servicios en segundo plano.

### 2. Crear Cuentas de Correo
Para crear las cuentas necesarias para las pruebas (`director@reprobados.com` y `admin@reprobados.com`), puedes utilizar el script gestor de usuarios:

**En Linux:**
```bash
chmod +x config/manage-users.sh
./config/manage-users.sh
```

**En Windows:**
```powershell
.\config\manage-users.ps1
```

O si prefieres hacerlo manualmente ejecutando comandos de docker:
```bash
docker exec -it mailserver setup email add director@reprobados.com ContrasenaSegura123
docker exec -it mailserver setup email add admin@reprobados.com ContrasenaSegura456
```

### 3. Obtener e Instalar Registro DKIM
El servidor de correo genera firmas DKIM automáticamente en su primer inicio. Para ver la clave pública que debes añadir en tu servidor DNS, ejecuta:

```bash
docker exec -it mailserver setup config dkim
```

Copia la clave pública de salida y agrégala a tu configuración de registros DNS públicos o locales para `mail._domainkey.reprobados.com`.

---

## 🧪 Pruebas de Aceptación

Consulta la guía operativa completa en [03_instrucciones_operativas.md](file:///C:/Users/Administrator/.gemini/antigravity-ide/scratch/servidor-correo-privado/documentacion-practica/03_instrucciones_operativas.md) para conocer el paso a paso de cada prueba:

1.  **Prueba 12.1 (Envío/Recepción Local)**: Envío de correos entre cuentas usando Thunderbird y Roundcube.
2.  **Prueba 12.2 (Auditoría de Logs)**: Consulta de logs de flujo en `logs/mail.log` en el host.
3.  **Prueba 12.3 (Seguridad Fail2ban)**: Intento de fuerza bruta (5 fallos) y bloqueo automático de IP.
4.  **Prueba 13.4 (Integridad de Respaldo)**: Borrado de correo, restauración mediante `backup.sh`/`backup.ps1` y verificación de integridad.
5.  **Prueba 13.5 (Acceso Webmail)**: Acceso a `https://localhost` y login institucional.
6.  **Prueba 13.6 (Envío de Adjuntos)**: Verificación de hash MD5 de archivos adjuntos.
7.  **Prueba 13.7 (Persistencia de Preferencias)**: Cambiar el idioma de Roundcube y verificar que persiste tras reiniciar el contenedor.
