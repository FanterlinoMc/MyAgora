Asset audit and recommendations

Found assets (project `assets/`):

- myagoraz.png
- myagoraz.ico
- myagoraz.png
- heart_animation.json
- hosting-samples/assetlinks.json
- icon-192.png

Recommendations

- Convert large PNG/JPEG images to WebP (lossy or lossless depending on quality needs):
  - `myagoraz.png` -> `myagoraz.webp`
  - `myagoraz.png` -> `myagoraz.webp`

- Remove duplicate icons or consolidate (if `myagoraz.ico` and `myagoraz.png` are similar, keep one canonical source and generate platform icons).

- Animate JSON (`heart_animation.json`) is small but verify it's used; remove unused Lottie files.

- Use font subsetting for included fonts (Roboto). If you only use a few characters/languages, run `pyftsubset` or use Google Fonts subset tooling.

Size-saving estimates

- Converting large PNGs -> WebP: 30–70% savings depending on images (High impact).
- Removing duplicate icons: small savings but reduces APK surface (Low impact).
- Subsetting fonts: 10–40% depending on weights removed (Medium/High impact).

Next actions (I can perform)

1. Convert `myagoraz.png` and `myagoraz.png` to WebP and update asset references.
2. Run a quick scan for unused assets across `assets/` and `pubspec.yaml` and produce a report.

If you want me to convert the PNGs now, say "Convert PNGs to WebP" and I'll create `assets/*.webp` replacement files and a small script to regenerate `pubspec.yaml` asset entries (note: I cannot run external image conversion tools here unless you provide them or allow me to add a simple script using a Node/Python tool available in your environment).
