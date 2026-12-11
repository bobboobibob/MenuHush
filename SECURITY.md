# Security and privacy

MenuHush requests Full Disk Access because macOS protects the Control Center preferences container. In that container the app reads and writes only the `trackedApplications` key. It uses local process and bundle information for app names, icons and running status. It makes no network requests and requests neither Accessibility nor Screen Recording permission.

Before the first change, MenuHush saves the original data under `~/Library/Application Support/MenuHush/`. It validates the document structure, preserves unknown fields during group changes, and reads the value back to verify a write. Missing interfaces, denied permissions and unrecognized structures stop the operation. Private system interfaces can change between macOS releases.

**Reset groups** allows all recognized apps and clears their groups. **Restore backup** restores the entire first snapshot, which can remove entries added later. Both keep MenuHush visible.

Public downloads are ad-hoc signed. After an update, macOS may require you to turn Full Disk Access off and on again, or remove and re-add the installed app.

## Reporting a vulnerability

Use [GitHub private vulnerability reporting](https://github.com/bobboobibob/MenuHush/security/advisories/new). Include the affected macOS and MenuHush versions and a minimal synthetic example. Keep original preference files, usernames and screenshots of personal app lists private.
