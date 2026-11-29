# Changelog (English) — Shadsun Gold Lens

The detailed changelog is in French: `CHANGELOG.md`. This file summarizes each release in English, starting with 0.17.0.

## App 1.8.1 — November 29, 2026

- Fixed "CERTIFICATE_VERIFY_FAILED: unable to get issuer certificate" on some PCs (version check and price updates failing): the app now uses both the Windows certificate store and the certifi bundle shipped in the exe. HTTPS verification always stays on.
- On a certificate error, the message suggests a fix (antivirus HTTPS scanning, or opening https://github.com and https://forever-ah.com in Edge).

## 0.17.0 and app 1.8.0 — November 28, 2026 — English version

- The add-on and the desktop app are now available in **English and French**.
  - **Automatic**: French if the game client (add-on) or Windows (app) is in French, English for any other language.
  - **Manual**: add-on Settings → **Language: Automatic / Français / English**, then **Apply (reload)**, or `/sgl lang en | fr | auto`; in the app, the **English / Français** link in the header or the tray menu **Langue / Language**.
- Add-on: about 650 strings translated (tabs, filters, tables, tooltips, AH panel, scan bar, shopping lists, settings, chat messages, `/sgl` help). English formats: "1,234", "4.5%", "3 d ago", "26 Nov 18:22", "g / s / c", "Alliance AH".
- App: about 310 strings translated (main window, 4-step setup, Blizzard key guide, messages, tray menu). The update log is written in the chosen language ("RESULT: OK"); logs mixing both languages are still read correctly.
- Unchanged by the language: item, zone, category and quality names (they come from the game, in the client's language), the price file `Prix.lua`, and the diagnostic reports (`/sgl diag`, `/sgl hdv`), which stay in French for support.
- English documentation: `ShadsunGoldLens/README.md`, `README-APP.md`, `GUIDE-API-EN.md`; bilingual repository README.
- New checks: every displayed string must have an English translation (add-on and app), and tests walk through the whole interface in English.
