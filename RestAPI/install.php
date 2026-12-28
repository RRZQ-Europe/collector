<?php
declare(strict_types=1);

/**
 * ONE-TIME INSTALLER. Creates the tables from schema.sql using config.php.
 * DELETE THIS FILE FROM THE SERVER AFTER RUNNING IT.
 */

ini_set('display_errors', '0');
header('Content-Type: text/html; charset=utf-8');
header('Cache-Control: no-store');
require __DIR__ . '/config.php';

$ok = false;
try {
    $pdo = new PDO(
        'mysql:host=' . DB_HOST . ';dbname=' . DB_NAME . ';charset=utf8mb4',
        DB_USER,
        DB_PASS,
        [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]
    );
    $sql = file_get_contents(__DIR__ . '/schema.sql');
    if ($sql === false) {
        throw new RuntimeException('schema.sql not found');
    }
    $sql = preg_replace('/^\s*--.*$/m', '', $sql);       // strip comment lines
    foreach (explode(';', $sql) as $stmt) {
        $stmt = trim($stmt);
        if ($stmt !== '') {
            $pdo->exec($stmt);
        }
    }
    if (!is_dir(PHOTO_DIR)) {
        mkdir(PHOTO_DIR, 0755, true);
    }
    $ok = true;
} catch (Throwable $e) {
    // Details go to the error log only, never to the browser.
    error_log('[install] ' . $e->getMessage());
}
$writable = is_dir(PHOTO_DIR) && is_writable(PHOTO_DIR);
$htaccess = is_file(PHOTO_DIR . '/.htaccess');
?>
<!doctype html>
<html lang="en"><head><meta charset="utf-8"><title>Installer</title>
<meta name="robots" content="noindex">
<style>body{font:16px/1.5 system-ui,sans-serif;max-width:640px;margin:3rem auto;padding:0 1rem}
.ok{color:#116611}.bad{color:#aa1111}.warn{background:#fff3cd;border:1px solid #e0c060;padding:1rem;border-radius:8px}</style>
</head><body>
<h1>Installer</h1>
<?php if ($ok): ?>
  <p class="ok"><strong>Tables created (or already present).</strong></p>
  <p>Photo folder writable: <?= $writable ? 'yes' : '<span class="bad">NO – check permissions of storage/photos</span>' ?></p>
  <p>storage/photos/.htaccess present: <?= $htaccess ? 'yes' : '<span class="bad">NO – upload it, photos must not be public</span>' ?></p>
<?php else: ?>
  <p class="bad"><strong>Installation failed.</strong> Check the DB values in config.php
  (host, database, user, password) and the error log in the hosting control panel.</p>
<?php endif; ?>
<p class="warn"><strong>Delete install.php from the server now.</strong></p>
</body></html>