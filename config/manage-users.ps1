# ==============================================================================
# GESTOR DE USUARIOS - WINDOWS POWERSHELL
# ==============================================================================

Write-Host "======================================================================" -ForegroundColor Cyan
Write-Host "GESTOR DE USUARIOS - SERVIDOR DE CORREO PRIVADO (reprobados.com)"
Write-Host "======================================================================" -ForegroundColor Cyan

function Show-Menu {
    Write-Host "1. Crear cuenta de correo (email add)"
    Write-Host "2. Listar cuentas de correo (email list)"
    Write-Host "3. Cambiar contraseña (email update)"
    Write-Host "4. Eliminar cuenta de correo (email del)"
    Write-Host "5. Salir"
    Write-Host ""
}

do {
    Show-Menu
    $choice = Read-Host "Seleccione una opción [1-5]"
    
    switch ($choice) {
        "1" {
            $email = Read-Host "Ingrese correo electrónico completo (ej: director@reprobados.com)"
            $pass = Read-Host "Ingrese contraseña"
            Write-Host "Creando cuenta..." -ForegroundColor Yellow
            docker exec -it mailserver setup email add $email $pass
        }
        "2" {
            Write-Host "Listando cuentas..." -ForegroundColor Yellow
            docker exec -it mailserver setup email list
        }
        "3" {
            $email = Read-Host "Ingrese correo electrónico completo"
            $pass = Read-Host "Ingrese nueva contraseña"
            Write-Host "Actualizando contraseña..." -ForegroundColor Yellow
            docker exec -it mailserver setup email update $email $pass
        }
        "4" {
            $email = Read-Host "Ingrese correo electrónico completo a eliminar"
            Write-Host "Eliminando cuenta..." -ForegroundColor Red
            docker exec -it mailserver setup email del $email
        }
    }
    Write-Host ""
} while ($choice -ne "5")
