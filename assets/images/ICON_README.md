# App launcher icon

Android **adaptive icons** only show the center ~66% of the image. If the logo includes **"DishToker" text** at the bottom, it will be cropped on the home screen.

## Best fix (recommended)

1. Export a **1024×1024 PNG** with:
   - **Transparent** background (not orange)
   - Only the **bowl + play** graphic centered
   - **No text** at the bottom
   - ~20% empty padding on all sides

2. Save as `app_icon_foreground.png` in this folder.

3. In `pubspec.yaml` set:
   ```yaml
   adaptive_icon_foreground: "assets/images/app_icon_foreground.png"
   adaptive_icon_foreground_inset: 16
   ```

4. Regenerate icons:
   ```bash
   dart run flutter_launcher_icons
   flutter clean
   flutter build apk --release
   ```

5. Uninstall the old app from the phone, then install the new APK.

## Current setup

Uses `app_icon_foreground.png` (logo only, transparent) with **16% inset** and orange `#E45E1A` adaptive background.

After changing either PNG, run: `dart run flutter_launcher_icons`
