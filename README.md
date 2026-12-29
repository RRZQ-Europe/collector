# Collector

**Your collections, your photos, your own server.**

Collector helps you keep track of what you own and what you’re still looking for. Create a collection, choose the fields that matter to you, and mark each item as **Owned** or **Wanted**. Everything works offline. If you want to share a collection across devices, you can run your own sync server.

<!-- Replace https://github.com/OWNER/REPOSITORY with the repository URL.
     Attach collector.apk and collectorAPI.zip to the latest GitHub release.
     Add the iOS and macOS links when available. -->
<p>
  <a href="https://github.com/OWNER/REPOSITORY/releases/latest/download/collector.apk"><img src="docs/images/download-apk.svg" alt="Download Collector for Android (APK)" height="44"></a>
</p>

## Download
- **Android:** [Download Collector.apk](https://github.com/RRZQ-Europe/collector/releases/latest/download/Collector-1.0.apk)
- **macOS:** [Download Collector.dmg](https://github.com/RRZQ-Europe/collector/releases/latest/download/Collector-1.0.dmg)
- **RestAPI:** [Download collectorAPI.zip](https://github.com/RRZQ-Europe/collector/releases/latest/download/collectorAPI-1.0.zip)

[Download the sync server (ZIP)](https://github.com/OWNER/REPOSITORY/releases/latest/download/collectorAPI.zip)

## Features

- **Custom fields.** Track names, numbers, dates, prices, tags, and other details for each collection.
- **Photo galleries.** Attach several photos to an item and choose a main photo.
- **Offline access.** Browse and edit collections without an internet connection.
- **Self-hosted sync.** Use the same server URL and user key on each device to sync records and photos.
- **Conflict handling.** Collector marks deleted records so deletions can sync. If two devices edit the same record, the most recent timestamp wins.

## Gallery

<p>
  <img src="docs/images/screenshot1.jpg" alt="Collector app screenshot 1" width="31%">
  <img src="docs/images/screenshot2.jpg" alt="Collector app screenshot 2" width="31%">
  <img src="docs/images/screenshot3.jpg" alt="Collector app screenshot 3" width="31%">
</p>

## Set up the sync server on InfinityFree

Skip this section if you only want to use Collector offline.

> **Hosting compatibility**  
> InfinityFree may return a browser verification page to the app. A successful browser check alone does not confirm that the app can sync. If the app receives HTML instead of JSON, see [Troubleshooting](#troubleshooting).

1. Download the [sync server ZIP](https://github.com/RRZQ-Europe/collector/releases/latest/download/collectorAPI-1.0.zip) and extract it.
2. Create an [InfinityFree account](https://www.infinityfree.com/) and a hosting account. Note your domain or subdomain.
3. In the hosting control panel, create a MySQL database. Save the database host, database name, username, and password.
4. Enter those values in `config.php`. Keep the configured file private.
5. Upload the **contents** of the extracted `collectorAPI` folder to `htdocs/` using FTP or the file manager. Preserve the directory structure and hidden files, including `.htaccess` and `storage/photos/.htaccess`.
6. Open `https://yourdomain/install.php` once, or import `schema.sql` using phpMyAdmin. **Delete `install.php` from the server** after setup.
7. Open `https://yourdomain/api/alive` in a browser. The expected response is

   ```json
   {"status":"ok","version":1}
   ```

## Connect Collector

<img src="docs/images/setup.jpg" alt="Collector settings with the server URL and user key fields" width="320">

1. Open **Settings** and enable **Sync**.
2. Enter your **Server URL**, for example `https://yourdomain`. If you installed the server in a subfolder, include that folder in the URL. Leave off `/api`.
3. Choose a long, random **User key**. Use the same key on every device that should share this collection library.
4. Tap **Test connection** to check that the server responds.
5. Tap **Sync now** to exchange records and photos.

**Keep your user key secret.** The server creates a separate data space for each key on first use. Anyone with your server URL and key can access that data.

## MacOS

This app was intentionally built without a paid Apple Developer certificate. After dragging it into your Applications folder, you can allow it to run on first launch via System Settings → Privacy & Security → "Open Anyway" (or by running xattr -cr /Applications/Collector.app in the Terminal).

## Troubleshooting

| Symptom | What to check |
| --- | --- |
| The browser works but the app receives HTML | The host may require a browser challenge. If it persists, use a host that accepts direct API requests from mobile apps. |
| Connection fails or redirects | Use the exact HTTPS address, including any installation subfolder. Check that the app’s server URL does not end in `/api`. |
| HTTP 401 | Check the user key and confirm that the server receives the `X-User-Key` header. Verify that the hidden `.htaccess` files were uploaded. |
| HTTP 413 | The photo exceeds the upload limit. Check `MAX_PHOTO_BYTES` (5 MB by default) and any lower limit imposed by the host. |
| A second device shows an empty library | Check that both devices use the same server URL and user key, then run **Sync now** on both. |
