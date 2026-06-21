# ==============================================================================
# SCRIPT DE RESPALDO DE BUZONES - WINDOWS POWERSHELL (USANDO DOCKER)
# ==============================================================================

$BackupDir = "C:\Users\Administrator\.gemini\antigravity-ide\scratch\servidor-correo-privado\backups\daily"
$Date = Get-Date -Format "yyyy-MM-dd_HHmmss"
$Filename = "backup-mail-$Date.tar.gz"
$DestFile = "$BackupDir\$Filename"

Write-Host "======================================================================" -ForegroundColor Cyan
Write-Host "[$(Get-Date)] Iniciando respaldo del volumen mail_data..."
Write-Host "Destino: $DestFile"
Write-Host "======================================================================" -ForegroundColor Cyan

# Asegurar que el directorio de respaldos existe
if (-not (Test-Path $BackupDir)) {
    New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null
}

# Ejecutar contenedor Alpine temporal para comprimir el volumen mail_data
Write-Host "[$(Get-Date)] Comprimiendo volumen mail_data..." -ForegroundColor Yellow
docker run --rm -v mail_data:/var/mail -v "${BackupDir}:/backups" alpine sh -c "tar -czf /backups/$Filename -C /var/mail ."

if ($LASTEXITCODE -eq 0) {
    Write-Host "[$(Get-Date)] Compresión completada correctamente." -ForegroundColor Green
    
    # Generar Hash MD5 en Windows
    Write-Host "[$(Get-Date)] Generando Hash MD5..." -ForegroundColor Yellow
    $md5 = Get-FileHash -Path $DestFile -Algorithm MD5
    $md5.Hash | Out-File -FilePath "$DestFile.md5" -Encoding ascii
    Write-Host "[$(Get-Date)] Hash MD5 guardado." -ForegroundColor Green
    
    # Rotación: Eliminar respaldos mayores a 7 días
    Write-Host "[$(Get-Date)] Aplicando política de rotación (7 días)..." -ForegroundColor Yellow
    Get-ChildItem -Path $BackupDir -Filter "backup-mail-*" | Where-Object { $_.LastWriteTime -lt (Get-Date).AddDays(-7) } | Remove-Item -Force
    Write-Host "[$(Get-Date)] Rotación finalizada." -ForegroundColor Green
    Write-Host "[$(Get-Date)] PROCESO DE RESPALDO FINALIZADO CON ÉXITO." -ForegroundColor Green
} else {
    Write-Error "[$(Get-Date)] ERROR: Falló el comando de compresión de Docker."
    exit 1
}
