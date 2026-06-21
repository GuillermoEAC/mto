#!/bin/bash
# ==============================================================================
# SCRIPT DE RESPALDO DE BUZONES - LINUX / CONTENEDOR
# ==============================================================================

BACKUP_DIR="/backups/daily"
SRC_DIR="/var/mail"
DATE=$(date +%Y-%m-%d_%H%M%S)
FILENAME="backup-mail-${DATE}.tar.gz"
DEST_FILE="${BACKUP_DIR}/${FILENAME}"

echo "======================================================================"
echo "[$(date '+%Y-%m-%d %H:%M:%S')] Iniciando respaldo de buzones..."
echo "Origen: ${SRC_DIR}"
echo "Destino: ${DEST_FILE}"
echo "======================================================================"

# Asegurar que existe la ruta de respaldo
mkdir -p "${BACKUP_DIR}"

# Comprimir los datos de correo
tar -czf "${DEST_FILE}" -C "${SRC_DIR}" .

if [ $? -eq 0 ]; then
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] Compresión exitosa."
    
    # Generar Hash MD5 para control de integridad
    md5sum "${DEST_FILE}" > "${DEST_FILE}.md5"
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] Hash MD5 generado correctamente."
    
    # Rotación: Eliminar respaldos de más de 7 días
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] Ejecutando política de rotación (7 días)..."
    find "${BACKUP_DIR}" -name "backup-mail-*.tar.gz" -mtime +7 -delete
    find "${BACKUP_DIR}" -name "backup-mail-*.tar.gz.md5" -mtime +7 -delete
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] Rotación completada."
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] RESPALDO COMPLETADO CON ÉXITO."
else
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] ERROR: Falló la compresión de los datos." >&2
    exit 1
fi
