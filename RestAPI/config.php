<?php
/**
 * Central configuration. Edit the placeholders, then upload.
 * Direct web access to this file is blocked in .htaccess.
 */

// MySQL: copy these from the InfinityFree control panel (MySQL Databases).
define('DB_HOST', 'localhost');
define('DB_NAME', 'collector1');
define('DB_USER', 'root');
define('DB_PASS', '');

// Photos live here; storage/photos/.htaccess denies direct access.
define('PHOTO_DIR', __DIR__ . '/storage/photos');

// Maximum size of one uploaded JPEG, in bytes (5 MB).
define('MAX_PHOTO_BYTES', 5 * 1024 * 1024);
