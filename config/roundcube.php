<?php
// ==============================================================================
// CONFIGURACIÓN DE ROUNDCUBE WEBMAIL PARA REPROBADOS.COM
// ==============================================================================

$config = [];

// 1. Conexión a la Base de Datos MariaDB
$config['db_dsnw'] = sprintf(
    'mysql://%s:%s@%s/%s',
    getenv('ROUNDCUBEMAIL_DB_USER'),
    getenv('ROUNDCUBEMAIL_DB_PASSWORD'),
    getenv('ROUNDCUBEMAIL_DB_HOST'),
    getenv('ROUNDCUBEMAIL_DB_NAME')
);

// 2. Servidores de Correo Backend (Internos en Docker)
$config['default_host'] = 'ssl://mailserver';
$config['default_port'] = 993;

$config['smtp_server'] = 'tls://mailserver';
$config['smtp_port'] = 587;
$config['smtp_user'] = '%u';
$config['smtp_pass'] = '%p';

// Desactivar verificación de certificado SSL/TLS interno para entorno de pruebas/autofirmado
$config['imap_conn_options'] = [
    'ssl' => [
        'verify_peer'       => false,
        'verify_peer_name'  => false,
        'allow_self_signed' => true,
    ],
];

$config['smtp_conn_options'] = [
    'ssl' => [
        'verify_peer'       => false,
        'verify_peer_name'  => false,
        'allow_self_signed' => true,
    ],
];

// 3. Preferencias Generales e Identidad
$config['product_name'] = 'Correo Corporativo Reprobados';
$config['username_domain'] = 'reprobados.com';
$config['language'] = 'es_ES';

// 4. Seguridad de Sesión
// Expira después de 30 minutos de inactividad
$config['session_lifetime'] = 30;

// Evitar clickjacking
$config['x_frame_options'] = 'sameorigin';

// 5. Plugins por Defecto
$config['plugins'] = [
    'archive',
    'zipdownload',
];
