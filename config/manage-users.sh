#!/bin/bash
# ==============================================================================
# GESTOR DE USUARIOS - LINUX / CONTENEDOR
# ==============================================================================

echo "======================================================================"
echo "GESTOR DE USUARIOS - SERVIDOR DE CORREO PRIVADO (reprobados.com)"
echo "======================================================================"

show_menu() {
    echo "1) Crear cuenta de correo (email add)"
    echo "2) Listar cuentas de correo (email list)"
    echo "3) Cambiar contraseña (email update)"
    echo "4) Eliminar cuenta de correo (email del)"
    echo "5) Salir"
    echo ""
}

while true; do
    show_menu
    read -p "Seleccione una opción [1-5]: " opcion
    
    case $opcion in
        1)
            read -p "Ingrese correo electrónico (ej. director@reprobados.com): " email
            read -sp "Ingrese contraseña: " pass
            echo ""
            echo "Creando cuenta..."
            docker exec -it mailserver setup email add "$email" "$pass"
            ;;
        2)
            echo "Listando cuentas..."
            docker exec -it mailserver setup email list
            ;;
        3)
            read -p "Ingrese correo electrónico: " email
            read -sp "Ingrese nueva contraseña: " pass
            echo ""
            echo "Actualizando contraseña..."
            docker exec -it mailserver setup email update "$email" "$pass"
            ;;
        4)
            read -p "Ingrese correo electrónico a eliminar: " email
            echo "Eliminando cuenta..."
            docker exec -it mailserver setup email del "$email"
            ;;
        5)
            echo "¡Adiós!"
            exit 0
            ;;
        *)
            echo "Opción inválida."
            ;;
    esac
    echo ""
done
