# Google Play release

The Google Play preset builds a signed ARM64 bundle for Android API 36 and later.
The initial version code is 1. Increase it for each subsequent Play upload.

1. Back up `.signing/upload.jks` and its password from
   `.godot/export_credentials.cfg` securely before clearing Godot's cache.
   Keep both private. The public certificate is `.signing/upload_certificate.pem`.
   For an existing Play listing, confirm the registered upload certificate matches
   before using this key.
2. Install the matching Godot 4.7 export templates, configure the JDK and
   Android SDK with platform 36, then choose Project → Install Android Build Template.
3. In Project → Export → Google Play, verify the release keystore path, especially
   after moving the checkout. To restore credentials, select the backed-up JKS,
   set Release User to `upload`, and enter the saved Release Password.
4. Select Export Project, clear Export With Debug, and save `ants.aab`.
   Alternatively run `godot --headless --export-release "Google Play" ants.aab`.
5. Run `jarsigner -verify ants.aab` and check for "jar verified".
   Upload the AAB to the Play Console release track.
