<?php
declare(strict_types=1);

/**
 * Front controller for the sync API (version 1).
 *
 *   GET  /api/alive              (no auth)
 *   GET  /api/sync/pull?since=
 *   POST /api/sync/push
 *   PUT  /api/photos/{id}        (binary JPEG)
 *   GET  /api/photos/{id}
 *
 * Auth: header "X-User-Key". The key is hashed with SHA-256; the hash is the
 * data space. Unknown keys are auto-created implicitly: there is no users
 * table, the first push under a new key creates that data space.
 */

ini_set('display_errors', '0');
date_default_timezone_set('UTC');
require __DIR__ . '/config.php';

const API_VERSION    = 1;
const MAX_PUSH_BYTES = 4 * 1024 * 1024;
const UUID_RE = '/^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$/';
const TS_RE   = '/^\d{4}-\d{2}-\d{2}[Tt ]\d{2}:\d{2}(:\d{2}(\.\d{1,9})?)?([Zz]|[+-]\d{2}:?\d{2})?$/';

/**
 * Column spec per table: name => [type, required, maxLen?]
 * types: uuid | str | text | num | int | bool | ts | list
 * Tables and columns are never taken from user input.
 */
const SCHEMA = [
    'collections' => [
        'name'       => ['str', true, 255],
        'totalInSet' => ['num', false],
    ],
    'fields' => [
        'collectionId'    => ['uuid', true],
        'key'             => ['str', true, 100],
        'label'           => ['str', true, 255],
        'typeRaw'         => ['str', true, 20],
        'isBuiltIn'       => ['bool', true],
        'isEnabled'       => ['bool', true],
        'sortOrder'       => ['int', true],
        'dropdownOptions' => ['list', false],
    ],
    'items' => [
        'collectionId' => ['uuid', true],
        'statusRaw'    => ['str', true, 20],
    ],
    'values' => [
        'itemId'      => ['uuid', true],
        'fieldId'     => ['uuid', true],
        'stringValue' => ['text', false],
        'numberValue' => ['num', false],
        'dateValue'   => ['ts', false],
        'boolValue'   => ['bool', false],
    ],
    'photos' => [
        'itemId'    => ['uuid', true],
        'sortOrder' => ['int', true],
    ],
];

// ---------------------------------------------------------------- headers
header('Content-Type: application/json; charset=utf-8');
header('Cache-Control: no-store, no-cache, must-revalidate, max-age=0');
header('Pragma: no-cache');
header('Expires: 0');
header('X-Content-Type-Options: nosniff');
// No CORS headers on purpose.

// ---------------------------------------------------------------- helpers
function respond(int $status, ?array $data = null)
{
    http_response_code($status);
    if ($data !== null) {
        $json = json_encode(
            $data,
            JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE | JSON_PRESERVE_ZERO_FRACTION | JSON_INVALID_UTF8_SUBSTITUTE
        );
        echo $json === false ? '{"error":"server_error"}' : $json;
    }
    exit;
}

function fail(int $status, string $code)
{
    respond($status, ['error' => $code]);
}

set_exception_handler(function (Throwable $e): void {
    // Never expose internals to clients.
    error_log('[api] ' . get_class($e) . ': ' . $e->getMessage() . ' @ ' . $e->getFile() . ':' . $e->getLine());
    http_response_code(500);
    echo '{"error":"server_error"}';
});

function db(): PDO
{
    static $pdo = null;
    if ($pdo === null) {
        $pdo = new PDO(
            'mysql:host=' . DB_HOST . ';dbname=' . DB_NAME . ';charset=utf8mb4',
            DB_USER,
            DB_PASS,
            [
                PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION,
                PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
                PDO::ATTR_EMULATE_PREPARES   => false,
            ]
        );
    }
    return $pdo;
}

/** Reads X-User-Key: $_SERVER first, then the rewrite-redirect variant, then getallheaders(). */
function user_key(): string
{
    $k = $_SERVER['HTTP_X_USER_KEY'] ?? $_SERVER['REDIRECT_HTTP_X_USER_KEY'] ?? '';
    if ($k === '' && function_exists('getallheaders')) {
        foreach (getallheaders() as $name => $value) {
            if (strcasecmp((string)$name, 'X-User-Key') === 0) {
                $k = $value;
                break;
            }
        }
    }
    return trim((string)$k);
}

/** Returns the SHA-256 hash of the key (= data space) or sends 401. */
function auth(): string
{
	error_log('[api] key=[' . user_key() . '] hash=' . substr(hash('sha256', user_key()), 0, 8));
    $k = user_key();
    if ($k === '' || strlen($k) > 256) {
        fail(401, 'unauthorized');
    }
    return hash('sha256', $k);
}

function read_body(int $max): string
{
    $len = isset($_SERVER['CONTENT_LENGTH']) ? (int)$_SERVER['CONTENT_LENGTH'] : 0;
    if ($len > $max) {
        fail(413, 'payload_too_large');
    }
    $body = file_get_contents('php://input', false, null, 0, $max + 1);
    if ($body === false) {
        fail(400, 'bad_request');
    }
    if (strlen($body) > $max) {
        fail(413, 'payload_too_large');
    }
    return $body;
}

// ------------------------------------------------------------- timestamps
/** Parses an ISO8601 string to a UTC DateTimeImmutable, truncated to milliseconds. */
function parse_ts($v): ?DateTimeImmutable
{
    if (!is_string($v) || !preg_match(TS_RE, $v)) {
        return null;
    }
    try {
        $utc = new DateTimeZone('UTC');
        $d = (new DateTimeImmutable($v))->setTimezone($utc);
        if ((int)$d->format('Y') < 1000) {
            return null;
        }
        return new DateTimeImmutable(db_ts($d), $utc);   // drop sub-millisecond digits
    } catch (Throwable) {
        return null;
    }
}

function db_ts(DateTimeImmutable $d): string
{
    return $d->setTimezone(new DateTimeZone('UTC'))->format('Y-m-d H:i:s.v');
}

function iso_from_db(?string $s): ?string
{
    if ($s === null) {
        return null;
    }
    return (new DateTimeImmutable($s, new DateTimeZone('UTC')))->format('Y-m-d\TH:i:s.v\Z');
}

function now_iso(): string
{
    return (new DateTimeImmutable('now', new DateTimeZone('UTC')))->format('Y-m-d\TH:i:s.v\Z');
}

// ------------------------------------------------------------ validation
/** Converts one JSON value to its DB value. Returns [valid, dbValue]. */
function to_db(array $spec, $v): array
{
    $type     = $spec[0];
    $required = $spec[1];
    if ($v === null) {
        if ($required) {
            return [false, null];
        }
        return [true, $type === 'list' ? '[]' : null];
    }
    switch ($type) {
        case 'uuid':
            return (is_string($v) && preg_match(UUID_RE, $v)) ? [true, $v] : [false, null];
        case 'str':
            return (is_string($v) && mb_strlen($v) <= $spec[2]) ? [true, $v] : [false, null];
        case 'text':
            return (is_string($v) && strlen($v) <= 65535) ? [true, $v] : [false, null];
        case 'num':
            // json_encode gives a locale-independent, full-precision string.
            return (is_int($v) || is_float($v)) ? [true, json_encode((float)$v)] : [false, null];
        case 'int':
            return (is_int($v) && $v >= -2147483648 && $v <= 2147483647) ? [true, $v] : [false, null];
        case 'bool':
            return is_bool($v) ? [true, $v ? 1 : 0] : [false, null];
        case 'ts':
            $d = parse_ts($v);
            return $d !== null ? [true, db_ts($d)] : [false, null];
        case 'list':
            if (!is_array($v) || $v !== array_values($v)) {
                return [false, null];
            }
            foreach ($v as $s) {
                if (!is_string($s)) {
                    return [false, null];
                }
            }
            $j = json_encode($v, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
            return ($j !== false && strlen($j) <= 65535) ? [true, $j] : [false, null];
    }
    return [false, null];
}

/** Validates one pushed record. Returns a normalized array or null if invalid. */
function validate_record(string $table, $rec): ?array
{
    if (!is_array($rec)) {
        return null;
    }
    $id = $rec['id'] ?? null;
    if (!is_string($id) || !preg_match(UUID_RE, $id)) {
        return null;
    }
    $updated = parse_ts($rec['updatedAt'] ?? null);
    if ($updated === null) {
        return null;
    }
    $created = $updated;                       // createdAt missing -> use updatedAt
    if (isset($rec['createdAt'])) {
        $created = parse_ts($rec['createdAt']);
        if ($created === null) {
            return null;
        }
    }
    $deleted = null;
    if (isset($rec['deletedAt'])) {
        $d = parse_ts($rec['deletedAt']);
        if ($d === null) {
            return null;
        }
        $deleted = db_ts($d);
    }

    $cols = [];
    foreach (SCHEMA[$table] as $name => $spec) {
        [$valid, $val] = to_db($spec, $rec[$name] ?? null);
        if (!$valid) {
            return null;
        }
        $cols[$name] = $val;
    }

    // Unknown properties are kept verbatim in `extra` and returned unchanged.
    $known = array_flip(array_merge(['id', 'createdAt', 'updatedAt', 'deletedAt'], array_keys(SCHEMA[$table])));
    $extra = array_diff_key($rec, $known);
    $extraJson = null;
    if ($extra) {
        $extraJson = json_encode($extra, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
        if ($extraJson === false || strlen($extraJson) > 65535) {
            return null;
        }
    }

    return [
        'id'      => $id,
        'created' => db_ts($created),
        'updated' => $updated,
        'deleted' => $deleted,
        'extra'   => $extraJson,
        'cols'    => $cols,
    ];
}

// ---------------------------------------------------------------- upsert
/** Inserts or updates one record if the incoming updatedAt is strictly newer. */
function upsert(PDO $pdo, string $hash, string $table, array $r, array &$cache): bool
{
    $names = array_keys(SCHEMA[$table]);
    if (!isset($cache[$table])) {
        $quoted = array_map(fn($c) => '`' . $c . '`', $names);
        $cache[$table] = [
            'sel' => $pdo->prepare("SELECT updatedAt FROM `$table` WHERE user_key_hash = ? AND id = ? FOR UPDATE"),
            'ins' => $pdo->prepare(
                "INSERT INTO `$table` (user_key_hash, id, createdAt, updatedAt, deletedAt, extra, " . implode(', ', $quoted) . ') VALUES ('
                . implode(', ', array_fill(0, 6 + count($names), '?')) . ')'
            ),
            'upd' => $pdo->prepare(
                "UPDATE `$table` SET createdAt = ?, updatedAt = ?, deletedAt = ?, extra = ?, "
                . implode(', ', array_map(fn($c) => "`$c` = ?", $names)) . ' WHERE user_key_hash = ? AND id = ?'
            ),
        ];
    }
    $s = $cache[$table];
    $vals = array_values($r['cols']);
    $updatedDb = db_ts($r['updated']);

    $s['sel']->execute([$hash, $r['id']]);
    $existing = $s['sel']->fetchColumn();
    $s['sel']->closeCursor();

    if ($existing === false) {
        $s['ins']->execute(array_merge([$hash, $r['id'], $r['created'], $updatedDb, $r['deleted'], $r['extra']], $vals));
        return true;
    }
    $old = new DateTimeImmutable((string)$existing, new DateTimeZone('UTC'));
    if ($r['updated'] <= $old) {            // only strictly newer records win
        return false;
    }
    $s['upd']->execute(array_merge([$r['created'], $updatedDb, $r['deleted'], $r['extra']], $vals, [$hash, $r['id']]));
    return true;
}

// ---------------------------------------------------------------- output
function row_to_json(string $table, array $row): array
{
    $out = [
        'id'        => $row['id'],
        'createdAt' => iso_from_db($row['createdAt']),
        'updatedAt' => iso_from_db($row['updatedAt']),
        'deletedAt' => iso_from_db($row['deletedAt']),
    ];
    foreach (SCHEMA[$table] as $name => $spec) {
        $v = $row[$name];
        $out[$name] = match ($spec[0]) {
            'num'   => $v === null ? null : (float)$v,
            'int'   => (int)$v,
            'bool'  => $v === null ? null : ((int)$v === 1),
            'ts'    => iso_from_db($v),
            'list'  => json_decode((string)($v ?? '[]'), true) ?? [],
            default => $v,
        };
    }
    if (!empty($row['extra'])) {
        $extra = json_decode($row['extra'], true);
        if (is_array($extra)) {
            $out += $extra;                 // known keys always win
        }
    }
    return $out;
}

// -------------------------------------------------------------- endpoints
function handle_pull(string $hash): void
{
    $since = trim((string)($_GET['since'] ?? '0'));
    $sinceDb = null;
    if ($since !== '' && $since !== '0') {
        // A "+" in a query string arrives as a space: restore it for offsets like +01:00.
        if (str_contains($since, 'T')) {
            $since = preg_replace('/ (\d{2}:?\d{2})$/', '+$1', $since);
        }
        $d = parse_ts($since);
        if ($d === null) {
            fail(400, 'bad_request');
        }
        $sinceDb = db_ts($d);
    }

    $serverTime = now_iso();                // taken BEFORE reading, so nothing is missed
    $pdo = db();
    $out = ['serverTime' => $serverTime];
    foreach (array_keys(SCHEMA) as $t) {
        if ($sinceDb === null) {
            $st = $pdo->prepare("SELECT * FROM `$t` WHERE user_key_hash = ? ORDER BY updatedAt, id");
            $st->execute([$hash]);
        } else {
            $st = $pdo->prepare("SELECT * FROM `$t` WHERE user_key_hash = ? AND updatedAt > ? ORDER BY updatedAt, id");
            $st->execute([$hash, $sinceDb]);
        }
        $out[$t] = [];
        while ($row = $st->fetch()) {
            $out[$t][] = row_to_json($t, $row);
        }
    }
    respond(200, $out);
}

function handle_push(string $hash): void
{
    $data = json_decode(read_body(MAX_PUSH_BYTES), true, 64);
    if (!is_array($data)) {
        fail(400, 'bad_request');
    }
    foreach (array_keys(SCHEMA) as $t) {
        if (isset($data[$t]) && (!is_array($data[$t]) || $data[$t] !== array_values($data[$t]))) {
            fail(400, 'bad_request');
        }
    }

    $pdo = db();
    $cache = [];
    $accepted = 0;
    $rejected = [];

    $pdo->beginTransaction();
    try {
        foreach (array_keys(SCHEMA) as $t) {
            foreach ($data[$t] ?? [] as $rec) {
                $r = validate_record($t, $rec);
                if ($r === null) {
                    if (is_array($rec) && isset($rec['id']) && is_string($rec['id'])) {
                        $rejected[] = $rec['id'];
                    }
                    continue;
                }
                if (upsert($pdo, $hash, $t, $r, $cache)) {
                    $accepted++;
                } else {
                    $rejected[] = $r['id'];
                }
            }
        }
        $pdo->commit();
    } catch (Throwable $e) {
        if ($pdo->inTransaction()) {
            $pdo->rollBack();
        }
        throw $e;
    }
    respond(200, ['serverTime' => now_iso(), 'accepted' => $accepted, 'rejected' => $rejected]);
}

function photo_path(string $hash, string $id): string
{
    return PHOTO_DIR . '/' . $hash . '/' . strtolower($id) . '.jpg';
}

function handle_photo_put(string $hash, string $id): void
{
    if (!preg_match(UUID_RE, $id)) {
        fail(400, 'bad_request');
    }
    // Documented behavior: the photo's meta record must already exist for this
    // user (push first, then upload), otherwise 404.
    $st = db()->prepare('SELECT 1 FROM photos WHERE user_key_hash = ? AND id = ?');
    $st->execute([$hash, $id]);
    if ($st->fetchColumn() === false) {
        fail(404, 'photo_meta_not_found');
    }

    $body = read_body(MAX_PHOTO_BYTES);
    if ($body === '' || substr($body, 0, 3) !== "\xFF\xD8\xFF") {
        fail(400, 'bad_request');           // not a JPEG
    }

    $dir = PHOTO_DIR . '/' . $hash;
    if (!is_dir($dir) && !mkdir($dir, 0755, true) && !is_dir($dir)) {
        error_log('[api] cannot create photo dir');
        fail(500, 'server_error');
    }
    $path = photo_path($hash, $id);
    $tmp  = $path . '.' . bin2hex(random_bytes(6)) . '.tmp';
    if (file_put_contents($tmp, $body, LOCK_EX) !== strlen($body) || !rename($tmp, $path)) {
        @unlink($tmp);
        error_log('[api] cannot write photo file');
        fail(500, 'server_error');
    }
    respond(204);
}

function handle_photo_get(string $hash, string $id): void
{
    if (!preg_match(UUID_RE, $id)) {
        fail(400, 'bad_request');
    }
    // The path contains this user's hash, so other users' photos are unreachable.
    $path = photo_path($hash, $id);
    if (!is_file($path)) {
        fail(404, 'not_found');
    }
    http_response_code(200);
    header('Content-Type: image/jpeg');
    header('Content-Length: ' . filesize($path));
    readfile($path);
    exit;
}

// ----------------------------------------------------------------- router
$method = $_SERVER['REQUEST_METHOD'] ?? 'GET';
$uri    = parse_url($_SERVER['REQUEST_URI'] ?? '/', PHP_URL_PATH) ?: '/';
$pos    = strpos($uri, '/api/');
$route  = $pos === false ? '' : rtrim(substr($uri, $pos + 4), '/');   // e.g. "/sync/pull"
error_log('[api] ' . $method . ' ' . $route . ' len=' . ($_SERVER['CONTENT_LENGTH'] ?? '-'));

$photoId = null;
if ($route === '/alive') {
    $allowed = ['GET'];
} elseif ($route === '/sync/pull') {
    $allowed = ['GET'];
} elseif ($route === '/sync/push') {
    $allowed = ['POST'];
} elseif (preg_match('#^/photos/([^/]+)$#', $route, $m)) {
    $allowed = ['PUT', 'GET'];
    $photoId = rawurldecode($m[1]);
} else {
    fail(404, 'not_found');
}

if (!in_array($method, $allowed, true)) {
    header('Allow: ' . implode(', ', $allowed));
    fail(405, 'method_not_allowed');
}

if ($route === '/alive') {
    respond(200, ['status' => 'ok', 'version' => API_VERSION]);
}

$hash = auth();

if ($route === '/sync/pull') {
    handle_pull($hash);
} elseif ($route === '/sync/push') {
    handle_push($hash);
} elseif ($method === 'PUT') {
    handle_photo_put($hash, $photoId);
} else {
    handle_photo_get($hash, $photoId);
}