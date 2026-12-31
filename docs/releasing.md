# Releasing and hosting

## One-time setup

1. **Update key.** `generate_keys` from Sparkle made the key pair in your login keychain. The public half is `SUPublicEDKey` in `project.yml`. Export the private half and store it as a secret, then delete the file:

   ```bash
   tool="$(find .derived-data-release ~/Library/Developer/Xcode/DerivedData -name generate_keys -type f | head -1)"
   "$tool" --account keepclean -x sparkle.key && gh secret set SPARKLE_PRIVATE_KEY < sparkle.key; rm -f sparkle.key
   ```

   Keep a backup of this key. Without it, installed apps cannot be updated.

2. **Stable signature (strongly advised).** Ad-hoc builds change identity on every release, so macOS asks users for Accessibility and Input Monitoring again after each update. A self-signed "Code Signing" certificate (Keychain Access → Certificate Assistant) fixes that. Export it as `.p12`, then set `SIGN_P12_BASE64`, `SIGN_P12_PASSWORD` and `SIGN_IDENTITY_NAME`.
3. **Notarization (optional, 99 USD per year).** With an Apple Developer ID, run `script/notarize_release.sh` and upload the notarized `universal` zip and dmg to the release yourself; the release workflow does not notarize. Only those two are notarized (not the thin builds or the `.pkg`).
4. **Cloudflare Pages.**
   - `npx wrangler login`, then `npx wrangler pages project create keepclean --production-branch main`.
   - Set the `CLOUDFLARE_API_TOKEN` (Pages: Edit) and `CLOUDFLARE_ACCOUNT_ID` secrets.
5. **Domain `keepclean.adhamhaithameid.is-a.dev`.**
   - In the Pages project, add the custom domain.
   - Open a pull request to `is-a-dev/register` that adds `domains/keepclean.adhamhaithameid.json`, copied from [`is-a-dev/`](is-a-dev/keepclean.adhamhaithameid.json). Check that the CNAME matches the `pages.dev` host that Cloudflare gave you.

## Each release

1. Set `MARKETING_VERSION` in `project.yml` and add a `CHANGELOG.md` entry.
2. Merge to `main`, then `git tag v1.1.0 && git push origin v1.1.0`.
3. The release workflow builds, signs, publishes and updates the Homebrew cask.
