# ClashBar Privacy Policy

Mac App Store edition · Updated December 31, 2026

ClashBar is a menu bar companion for a controller you already use. It does not operate a proxy or VPN service or supply subscriptions. We do not run a server that collects app data. This edition includes no advertising, tracking or analytics SDKs.

## What stays on your Mac

Controller names, addresses and secrets are stored in the app sandbox. Secrets are stored in a user-readable JSON file without encryption. Preferences use local macOS defaults. You can remove saved controllers in Settings. Uninstalling the app may leave its container on disk.

Switch History records controller names, modes, node and group names, selection paths, observation times and existing health-check results for up to 30 days. It uses a digest of the connection parameters to identify a controller and omits separate address fields and plaintext secrets. It does not log visited domains or individual connections. Avoid putting sensitive information in names.

When recording is enabled, local preferences also keep 30 calendar days of refresh counts, failure categories, sleep and network change counts and peak sampled resident memory. These statistics exclude request contents. They are never uploaded or exported.

## Your choices

You can pause recording or clear history and statistics in Switch History. Removing a controller does not clear its history. The app makes no history backups. Exporting creates a JSON file containing records for all controllers, including names, paths and test URLs. Keep it private. Clearing history does not delete exported files. Exit information goes to the clipboard only when you choose to copy it.

## Network connections

ClashBar sends requests with the configured secret to your controller and reads its nodes, groups, mode, latency and engine version. Use HTTPS for remote connections. Plain HTTP exposes your requests and secret to the network. Your controller operator may process these requests according to its own policies.

The app may check local ports 9090 and 9097. It does not scan the gateway or automatically read other apps’ configuration files. macOS may ask for local network permission to connect to a LAN controller. Denying access can prevent that connection.

ClashBar reads existing health-check timestamps, results and test URLs without initiating additional latency tests. Region labels are inferred from names without using device location. App updates are handled by the Mac App Store.

## Contact

For support or privacy questions, visit [ClashBar Support](https://github.com/fangxuanxin/ClashBar/issues). GitHub processes website visits under its [privacy statement](https://docs.github.com/en/site-policy/privacy-policies/github-general-privacy-statement). Do not post controller secrets, private configuration or history exports in public issues.
