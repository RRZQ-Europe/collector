# Collector REST API v1

Build a sync server for Collector in any language. The apps supply record IDs, timestamps and relationships. Your server stores the latest version of each record for each user key and transfers JPEG files separately.

For a first implementation, start with the health check and an empty pull. Then use the [worked example](#worked-example) to test a complete round trip. The reference implementation is [api.php](api.php) with [schema.sql](schema.sql). The [Android sync client](../android/app/src/main/assets/store.js) shows how the app calls these routes.

> [!WARNING]
> The current PHP example writes the full user key to the error log in `auth()`. Remove that debug statement before using real keys. Keep credentials, logs, database configuration and photo storage private. Use HTTPS for deployed servers.

## Routes

Enter a base URL such as `https://example.org/collector` in the app. Collector appends the paths below. Keep the installation prefix and query string when routing requests. Serve the final URL directly because the Android client disables redirects.

| Method | Path | Request body | Success |
| --- | --- | --- | --- |
| GET | `/api/alive` | None | `200` JSON, public |
| POST | `/api/sync/push` | JSON batch, up to 4 MiB (4,194,304 bytes) | `200` JSON with accepted count and rejected IDs |
| GET | `/api/sync/pull?since=0` | None | `200` JSON with five arrays and a cursor |
| PUT | `/api/photos/{id}` | Raw JPEG, up to 5 MiB (5,242,880 bytes) by default | `204` empty body |
| GET | `/api/photos/{id}` | None | `200` raw JPEG |

Use UTF-8 and `Content-Type: application/json` for JSON. Preserve the exact case of JSON property names. Send `Cache-Control: no-store` on responses, including photos. The native clients do not require browser sessions, cookies or CORS.

### User keys and isolation

All routes except `GET /api/alive` require the HTTP header `X-User-Key`. A key grants read and write access to one library. There is no registration endpoint.

1. Trim whitespace from the header value. Reject missing, empty or longer-than-256-byte keys with `401`. Preserve case.
2. The PHP implementation uses the lowercase hexadecimal SHA-256 digest of the trimmed key as the storage namespace. Another storage scheme can work if the same key always selects the same isolated library.
3. Scope every lookup, write, index and file path to that namespace. Never accept a namespace from the JSON body.
4. A new valid key sees an empty library. The first accepted push creates its records. A mistyped nonempty key can therefore produce an empty library even when the server is working.

### Health check

`GET /api/alive` returns HTTP 200 with this body.

```json
{"status":"ok","version":1}
```

The app's **Test connection** button checks this route without a key. The PHP handler does not query the database or test photo storage. Test authenticated push and pull separately.

## Sync sequence

1. **Push** changed records, including deletion markers. Accept a batch with five empty arrays.
2. **Upload** pending JPEGs after their photo metadata exists. A retry may need to upload bytes even when the corresponding metadata was rejected as unchanged.
3. **Pull** changes since the previous successful pull. Use `since=0` on first sync.
4. **Merge** by ID and `updatedAt`, then download missing photos for active records. Save the pull's `serverTime` after processing succeeds.

The Android client subtracts five minutes from the last pull's `serverTime` on subsequent requests. Expect duplicate rows. Never advance the pull cursor using the push response. A large clock difference or a late upload with an old client timestamp can still cause incremental sync to miss a change. Use a full pull to reconcile.

## Data model

A batch groups records into five arrays. Each **collection** has field definitions and items. A **value** connects an item to a field. A **photo** belongs to an item and has its own ID for the binary transfer.

### Properties shared by every record

| Property | JSON type | Rules |
| --- | --- | --- |
| `id` | string | Required UUID in `8-4-4-4-12` hexadecimal form. Accept uppercase and lowercase. |
| `createdAt` | string | Creation timestamp. When absent or null on push, use `updatedAt`. Always return it on pull. |
| `updatedAt` | string | Required client timestamp. Used for conflict resolution and incremental pulls. |
| `deletedAt` | string or null | Null for active records. A timestamp marks a deleted record, also called a tombstone. |

Use ISO 8601 timestamps. Return UTC with three fractional digits, for example `2026-01-15T12:30:45.123Z`. Accept timestamps with or without fractions and with UTC offsets. Convert to UTC and truncate sub-millisecond precision before comparing. The PHP parser also treats timestamps without an offset as UTC.

### Additional properties by array

All properties below are required on push unless marked optional. Return all known properties on pull, using JSON `null` for missing nullable values and `[]` for missing dropdown options.

| Array | Property | Type and constraints |
| --- | --- | --- |
| `collections` | `name` | String, up to 255 characters |
| | `totalInSet` | Optional number, shared set size |
| `fields` | `collectionId` | UUID of the collection |
| | `key` | Stable field key, string up to 100 characters |
| | `label` | Display label, string up to 255 characters |
| | `typeRaw` | Field type, string up to 20 characters |
| | `isBuiltIn`, `isEnabled` | Two JSON booleans |
| | `sortOrder` | Signed 32-bit integer |
| | `dropdownOptions` | Optional array of strings in display order, up to 65,535 bytes encoded as JSON |
| `items` | `collectionId` | UUID of the collection |
| | `statusRaw` | String up to 20 characters. Clients use `owned` or `wanted`. |
| `values` | `itemId`, `fieldId` | UUIDs of the item and field |
| | `stringValue` | Optional string, up to 65,535 UTF-8 bytes |
| | `numberValue` | Optional JSON number |
| | `dateValue` | Optional timestamp |
| | `boolValue` | Optional JSON boolean |
| `photos` | `itemId` | UUID of the item |
| | `sortOrder` | Signed 32-bit integer. The first photo in ascending order is the main photo. |

Use actual booleans and numbers. Preserve `false`, `0` and `null` as distinct values. The reference server stores unknown **record** properties as extra JSON (up to 65,535 bytes per record) and merges them back into the returned object. Known properties take precedence.

### Field conventions

| `typeRaw` | How the clients use it |
| --- | --- |
| `text`, `longText`, `dropdown` | `stringValue` holds text or the selected option. |
| `tags` | `stringValue` holds tags separated by newline characters. |
| `number`, `price` | `numberValue` holds the number. Preserve the text representation in `stringValue` when supplied. |
| `date` | `dateValue` holds a timestamp. Preserve any accompanying `stringValue`. |
| `bool` | `boolValue` holds true or false. A string representation may also be present. |
| `photo` | The `photos` array and JPEG endpoints carry the data. |

The clients may mirror `statusRaw` as `Owned` or `Wanted` in a status field and `totalInSet` in item values. Store those records as sent. Disabling a field hides it and preserves its values. See the [field catalog](../android/app/src/main/assets/catalog.js) for built-in keys, labels and defaults.

## Implementing the endpoints

### POST /api/sync/push

Read a JSON object containing any of the five arrays. Missing arrays count as empty. Reject malformed JSON or a non-list batch property with `400`. Validate individual records separately so one invalid row does not discard valid siblings.

```text
begin transaction
accepted = 0
rejected = []
for table in [collections, fields, items, values, photos]:
    for row in batch[table] or []:
        if row is invalid:
            if row.id is a string: append row.id to rejected
            continue
        atomically compare and write by (namespace, table, row.id):
            if absent or incoming.updatedAt > stored.updatedAt:
                store the complete normalized record
                accepted += 1
            otherwise:
                append row.id to rejected
commit
return {serverTime: current UTC time, accepted, rejected}
```

- A tie keeps the stored version, even if the body differs. Replaying a successful push returns those IDs in `rejected`. This is a normal HTTP 200 response.
- A newer record replaces the entire previous row. Missing nullable properties clear the old values. An invalid row without a string ID is skipped without an entry in `rejected`.
- Use a conditional upsert or transactional locking to prevent two concurrent requests from overwriting a newer version. Roll back on storage failure.
- Allow child rows to arrive before parents. The reference schema deliberately omits foreign keys.
- To delete, send a complete record with `deletedAt` set and a newer `updatedAt`. Keep required type-specific fields. Return tombstones in pulls. The server does not cascade deletions. Clients send separate tombstones for affected children.

### GET /api/sync/pull

Missing, empty or `0` as the `since` value requests all records for the key. Otherwise parse it as a timestamp. URL-encode offsets containing `+`. Return `400` for an invalid cursor.

1. Capture `serverTime` from the server clock **before** reading any table.
2. For each array, select rows belonging to the current key. For an incremental pull, include only rows with `updatedAt > since`. Sort by `updatedAt` and then `id`, both ascending.
3. Return a single JSON object with `serverTime` and all five arrays, including empty arrays. Version 1 has no pagination. The current Android client limits a JSON response to 32 MiB.

An empty pull looks like this.

```json
{
  "serverTime": "2026-01-15T12:31:00.000Z",
  "collections": [],
  "fields": [],
  "items": [],
  "values": [],
  "photos": []
}
```

### PUT and GET /api/photos/{id}

Use the **photo record UUID** in the path. Normalize UUID case consistently for file lookup. The PHP implementation stores files as `storage/photos/<key-hash>/<lowercase-photo-id>.jpg`.

- **PUT** requires an existing photo metadata row under the same key. Return `404 photo_meta_not_found` if absent. Read raw `image/jpeg` bytes, without multipart framing or Base64. The reference checks the first three bytes (`FF D8 FF`). Write to a temporary file and atomically replace the destination. Return `204` with an empty body.
- **GET** returns `200` with `Content-Type: image/jpeg`, `Content-Length` and the original bytes. Return `404 not_found` when no file exists for that key.
- File transfer is separate from metadata versioning. Uploading bytes does not change `updatedAt`. In the reference, soft deletion leaves the file in place and GET checks file existence only. Clients skip downloads for deleted records.

## Worked example

Use an isolated test server, a fresh disposable key and an actual JPEG named `example.jpg`. Save the following JSON as `batch.json`. It creates a collection, a name field, one owned item, its name and one photo metadata row.

```json
{
  "collections": [{
    "id": "AAAAAAAA-AAAA-4AAA-8AAA-AAAAAAAAAAAA",
    "name": "Coins",
    "totalInSet": 12,
    "createdAt": "2026-01-15T12:30:00.000Z",
    "updatedAt": "2026-01-15T12:30:00.000Z",
    "deletedAt": null
  }],
  "fields": [{
    "id": "BBBBBBBB-BBBB-4BBB-8BBB-BBBBBBBBBBBB",
    "collectionId": "AAAAAAAA-AAAA-4AAA-8AAA-AAAAAAAAAAAA",
    "key": "name",
    "label": "Name",
    "typeRaw": "text",
    "isBuiltIn": true,
    "isEnabled": true,
    "sortOrder": 0,
    "dropdownOptions": [],
    "updatedAt": "2026-01-15T12:30:01.000Z"
  }],
  "items": [{
    "id": "CCCCCCCC-CCCC-4CCC-8CCC-CCCCCCCCCCCC",
    "collectionId": "AAAAAAAA-AAAA-4AAA-8AAA-AAAAAAAAAAAA",
    "statusRaw": "owned",
    "updatedAt": "2026-01-15T12:30:02.000Z"
  }],
  "values": [{
    "id": "DDDDDDDD-DDDD-4DDD-8DDD-DDDDDDDDDDDD",
    "itemId": "CCCCCCCC-CCCC-4CCC-8CCC-CCCCCCCCCCCC",
    "fieldId": "BBBBBBBB-BBBB-4BBB-8BBB-BBBBBBBBBBBB",
    "stringValue": "Silver penny",
    "numberValue": null,
    "dateValue": null,
    "boolValue": null,
    "updatedAt": "2026-01-15T12:30:03.000Z"
  }],
  "photos": [{
    "id": "EEEEEEEE-EEEE-4EEE-8EEE-EEEEEEEEEEEE",
    "itemId": "CCCCCCCC-CCCC-4CCC-8CCC-CCCCCCCCCCCC",
    "sortOrder": 0,
    "updatedAt": "2026-01-15T12:30:04.000Z"
  }]
}
```

Set `COLLECTOR_TEST_KEY` in your shell and change `BASE` to your test deployment. The commands below share the same shell variables.

```sh
BASE='https://example.org/collector'
AUTH="X-User-Key: ${COLLECTOR_TEST_KEY:?Set a disposable test key first}"
PHOTO='EEEEEEEE-EEEE-4EEE-8EEE-EEEEEEEEEEEE'

curl -fsS "$BASE/api/alive"
curl -fsS -H "$AUTH" -H 'Content-Type: application/json' \
  --data-binary @batch.json "$BASE/api/sync/push"
```

The first push into an empty library should return the following result with the actual server time.

```json
{"serverTime":"2026-01-15T12:31:00.000Z","accepted":5,"rejected":[]}
```

Upload the photo, fetch all records and check the downloaded bytes.

```sh
curl -fsS -i -X PUT -H "$AUTH" -H 'Content-Type: image/jpeg' \
  --data-binary @example.jpg "$BASE/api/photos/$PHOTO"
curl -fsS -H "$AUTH" "$BASE/api/sync/pull?since=0"
curl -fsS -H "$AUTH" "$BASE/api/photos/$PHOTO" -o downloaded.jpg
cmp example.jpg downloaded.jpg
```

The full pull should contain one row in each array. For rows with no `createdAt` in the request, expect it to equal `updatedAt`. Missing `deletedAt` values should be `null`. With the example timestamps, the next request should return only the photo metadata and four empty arrays.

```sh
curl -fsS -G -H "$AUTH" --data-urlencode 'since=2026-01-15T12:30:03.000Z' \
  "$BASE/api/sync/pull"
```

## Errors

Use an HTTP error status and a JSON object such as `{"error":"unauthorized"}`. Keep internal diagnostics out of the response.

| HTTP status | `error` | When to return it |
| --- | --- | --- |
| 400 | `bad_request` | Malformed batch, invalid cursor, invalid photo UUID or invalid JPEG body |
| 401 | `unauthorized` | Missing, blank or oversized user key |
| 404 | `photo_meta_not_found` | Upload attempted before metadata exists for the current key |
| 404 | `not_found` | Unknown route or missing photo file |
| 405 | `method_not_allowed` | Known route with the wrong method. Include the `Allow` header. |
| 413 | `payload_too_large` | Push or JPEG exceeds its byte limit |
| 500 | `server_error` | Unexpected database, file or server failure |

## Compatibility checklist

| Test | Expected result |
| --- | --- |
| Push the sample twice with the same key | Second push accepts zero records and rejects all five IDs. |
| Pull or fetch the same photo with a different fresh key | Empty arrays and a photo 404. |
| Push a newer item with `statusRaw` set to `wanted`, then replay the old item | The newer version survives. |
| Set `deletedAt` and advance `updatedAt` on that item | The next full pull includes the tombstone. |
| Push one valid row alongside an invalid row with a string ID | The valid row commits. The other ID appears in `rejected`. |
| Round-trip a custom property, a null date, zero and false | The values and JSON types survive. |
| Upload before metadata, then push metadata and retry | First upload returns 404, second returns 204. |
| Connect two Collector clients with the same key | An item and its photo added on one device appear on the other after both sync. |

## Running the PHP reference

1. Configure the database in [config.php](config.php) using private deployment credentials. Import [schema.sql](schema.sql) or run [install.php](install.php) once and remove the installer.
2. Route `/api/*` internally to `api.php` while preserving the original request URI, query string, method, body and `X-User-Key` header. This directory currently has no top-level `.htaccess`. For Apache with `mod_rewrite`, the following rules can go in a directory-level `.htaccess` next to `api.php`.

   ```apache
   RewriteEngine On
   RewriteRule ^api(/.*)?$ api.php [L,QSA]
   ```

3. Allow the service to write to `storage/photos`. Block direct web access to stored photos, configuration and SQL files. The bundled [photo access rules](storage/photos/.htaccess) apply only where Apache honors them.
4. Test the five routes with a disposable key. If a browser displays the health response but a client receives HTML, check for redirects, hosting challenges or incorrect rewrite rules.

