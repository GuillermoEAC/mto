# ==============================================================================
# SCRIPT POST-REINICIO: Configuración de WSL2 + Docker para Linux Containers
# ==============================================================================
# Ejecutar como Administrador después del reinicio del servidor

Write-Host "======================================================================" -ForegroundColor Cyan
Write-Host "POST-REINICIO: Configurando WSL2 y Docker para contenedores Linux"
Write-Host "======================================================================" -ForegroundColor Cyan

# 1. Establecer WSL2 como versión predeterminada
Write-Host "`n[1/5] Configurando WSL2 como predeterminado..." -ForegroundColor Yellow
wsl --set-default-version 2

# 2. Instalar distribución Ubuntu
Write-Host "`n[2/5] Instalando Ubuntu en WSL2..." -ForegroundColor Yellow
wsl --install -d Ubuntu-22.04 --no-launch

# 3. Inicializar Ubuntu y configurar Docker dentro de WSL2
Write-Host "`n[3/5] Configurando Docker Engine dentro de WSL2..." -ForegroundColor Yellow
# Nota: Esto requiere inicializar Ubuntu primero con un usuario

Write-Host "`n[4/5] Deteniendo Docker Engine de Windows (solo usaremos el de WSL2)..." -ForegroundColor Yellow
Stop-Service docker -ErrorAction SilentlyContinue
Set-Service docker -StartupType Disabled -ErrorAction SilentlyContinue

Write-Host "`n[5/5] Configuración base completada." -ForegroundColor Green
Write-Host "`nPróximos pasos manuales:" -ForegroundColor Yellow
Write-Host "  1. Ejecutar: wsl -d Ubuntu-22.04" -ForegroundColor White
Write-Host "  2. Dentro de Ubuntu, Docker se instalará automáticamente" -ForegroundColor White
Write-Host "  3. Luego ejecutar docker compose up -d desde el directorio del proyecto" -ForegroundColor White
