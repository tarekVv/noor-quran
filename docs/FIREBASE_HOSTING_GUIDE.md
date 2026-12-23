# Publish Noor (نور) on Google Firebase Hosting (FREE)

Your project is configured for **Google Firebase Hosting (Spark Plan — 100% Free, no credit card required)** serving **ONLY the lightweight web app (`/`) and download/sources page (`/download.html`)**.

Android APK binaries (`Noor-v1.0.0.apk`, `66.08 MB`) are excluded from Firebase Hosting (`firebase.json` ignores `**/*.apk` and `**/*.aab`) and hosted on **GitHub Releases** so Firebase stays well inside its free daily bandwidth quota.

## Free Tier Limits (Spark Plan)
- **Storage:** 10 GB
- **Bandwidth:** 360 MB/day (~10 GB/month)
- **Free SSL & URL:** `https://noor-quran-eg.web.app` & `https://noor-quran-eg.firebaseapp.com`

## One-Time Setup & Deploy
1. Open [https://console.firebase.google.com/](https://console.firebase.google.com/).
2. Click **Add project**, select **`<YOUR_FIREBASE_PROJECT_ID>`** in Firebase Console, and disable Google Analytics if desired (recommended for zero tracking). `firebase.json` targets `"site": "noor-quran-eg"` (`https://noor-quran-eg.web.app/`).
3. Authenticate once from your terminal:
   ```powershell
   npx -y firebase-tools@latest login
   ```
4. Deploy with one command:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\scripts\deploy_firebase.ps1 -ProjectId <YOUR_FIREBASE_PROJECT_ID>
   ```

## Live URLs
- **Web App / iPhone Safari PWA:** `https://noor-quran-eg.web.app/`
- **Download Page & Full Sources/Credits:** `https://noor-quran-eg.web.app/download.html`
- **Android APK (GitHub Releases):** `https://github.com/tarekVv/noor-quran/releases/latest/download/Noor-v1.0.0.apk`

## Custom Domain Note (e.g. `noor.com`)
- Firebase Project IDs cannot contain `.com` (they only allow lowercase letters, digits, and hyphens).
- Connecting a custom domain such as `noor.com` requires **owning that domain** and adding the verification DNS records in **Firebase Console → Hosting → Add custom domain**. Free hosted URLs always use `*.web.app` / `*.firebaseapp.com`.

> [!NOTE]
> `firebase.json` automatically enforces `Content-Security-Policy: upgrade-insecure-requests`, `Referrer-Policy: no-referrer`, `X-Content-Type-Options: nosniff`, and `X-Frame-Options: SAMEORIGIN` in production while keeping local HTTP LAN testing unaffected.
