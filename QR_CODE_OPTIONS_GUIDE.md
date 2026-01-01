# QR Code Options - Visual Guide

## 📱 QR Code Display & Options

When you create a table, here's what you see:

```
┌─────────────────────────────────────────────┐
│          Table 21                        ✕  │  ← Close QR display
├─────────────────────────────────────────────┤
│                                             │
│            ███████████████                  │
│            ██░░░░░░░░░░██                  │
│            ██░█████████░██                  │
│            ██░█░░░░░░█░██                  │  ← QR Code
│            ██░█░█████░█░██                  │    (200x200 pixels)
│            ██░█░░░░░░█░██                  │
│            ██░█████████░██                  │
│            ██░░░░░░░░░░██                  │
│            ███████████████                  │
│                                             │
│          Scan to view menu                  │
│                                             │
├─────────────────────────────────────────────┤
│ QR Code URL:                                │
│ https://cloudestores.com/cloudehub/menu... │  ← Full URL (selectable)
└─────────────────────────────────────────────┘
```

---

## 🎯 Available Actions

### 1️⃣ **Download QR** Button

```
Button: [⬇️ Download QR]

What it does:
  - Captures the QR code as a PNG image
  - Platform-specific behavior:

  📱 Mobile:
    - Saves to Downloads folder
    - Fallback: Documents folder
    - Shows: "QR code saved to Downloads/table_21_qr_code.png"

  💻 Web:
    - Downloads to browser's download folder
    - Uses browser's download mechanism
    - Shows: "QR code downloaded successfully"

File naming: table_{tableNumber}_qr_code.png
Example: table_21_qr_code.png
```

### 2️⃣ **Share** Button

```
Button: [📤 Share]

What it does:
  Platform-specific behavior:

  📱 Mobile:
    - Opens native share sheet
    - Can share via:
      • WhatsApp
      • Email
      • SMS
      • Messages
      • Social media
    - Includes: QR code image + text
    - Text: "QR Code for Table 21\nScan to view menu: [URL]"

  💻 Web:
    - Uses Web Share API (if available)
    - Copies URL to clipboard
    - Shows: "Link copied to clipboard"
    - Shares: URL only (web limitation)
```

### 3️⃣ **Go to Menu** Button

```
Button: [🍽️ Go to Menu]

What it does:
  - Opens the menu page for this table
  - Navigates to: cloudehub_menu route
  - Passes: tableId and storeId
  - Shows: Complete menu for the table
  - Available: Only after table is created
```

---

## 📋 QR Code Information Displayed

### URL Display

```
QR Code URL: https://cloudestores.com/cloudehub/menu?storeId={storeId}&tableId={tableId}&qr={token}

Components:
  • Domain: cloudestores.com
  • Path: /cloudehub/menu
  • storeId: Your store/user ID
  • tableId: Unique table identifier
  • qr: QR token (changes on regeneration)

Features:
  • Selectable text (can copy)
  • Clickable (opens in browser if web)
  • Color: Blue/primary color
  • Underlined: Shows it's a link
```

---

## 🔄 QR Code Actions Flow

```
Table Created
    ↓
QR Code Generated
    ↓
QR Code Card Displayed
    ├─→ [Download QR] ─→ Save as PNG
    │
    ├─→ [Share] ─→ Share via platform
    │
    ├─→ [Go to Menu] ─→ Open menu page
    │
    └─→ [Show URL] ─→ View/copy URL
```

---

## 📲 Mobile Experience

### Android

```
[Download QR]
  → Saves to: /sdcard/Download/table_21_qr_code.png
  → Can open with: Gallery, Photos, etc.

[Share]
  → Shows share sheet with apps:
    • WhatsApp
    • Email
    • Gmail
    • Messages
    • etc.
  → Shares: QR image + text
```

### iOS

```
[Download QR]
  → Saves to: Files app / Documents
  → Can open with: Photos, Files, etc.

[Share]
  → Shows iOS share sheet with:
    • Messages
    • Mail
    • Notes
    • AirDrop
    • etc.
  → Shares: QR image + text
```

---

## 💻 Web Experience

### Desktop Browser

```
[Download QR]
  → Browser downloads PNG to Downloads folder
  → Filename: table_21_qr_code.png
  → Shows: "QR code downloaded successfully"

[Share]
  → Uses Web Share API (if supported)
  → Copies URL to clipboard
  → Shows: "Link copied to clipboard"
  → Text shared: "QR Code for Table 21..."

[Go to Menu]
  → Opens menu in same or new tab
```

---

## 🎨 Visual Elements

### QR Code Display

```
Properties:
  • Size: 200x200 pixels
  • Version: Auto-detected
  • Error Correction: Level M (15%)
  • Background: White
  • Format: PNG (for downloads)
  • Resolution: 3x pixel ratio (for capture)

Capture Method:
  • RepaintBoundary widget for rendering
  • High resolution export for quality
  • Works on all platforms
```

### Card Design

```
┌─ Elevation: 2
├─ Padding: 16pt
├─ Border radius: 12pt (on QR)
├─ Colors: Theme-based
└─ Layout: Column with centered items

Components:
  1. Title row with close button
  2. QR Code display
  3. "Scan to view menu" text
  4. URL display (selectable)
  5. Action buttons (Download, Share)
  6. Navigation button (Go to Menu)
```

---

## 🔐 QR Code Security

```
QR Token:
  • Unique per table
  • Changes on regeneration
  • Server-validated
  • Time-stamped
  • Version-tracked

Validation:
  • Server-side only
  • Checks if table exists
  • Checks if QR token matches
  • Checks if QR is enabled
  • Rejects if disabled

Regeneration:
  • Old QR codes become invalid
  • New token generated
  • Version incremented
  • Timestamp updated
  • Atomic transaction
```

---

## 📊 QR Code Workflow Example

### Creating Table T-21

```
1. User fills form:
   - Table Number: 21
   - Capacity: 5
   - Status: Available

2. User clicks "Create Table"
   ↓
3. Table created in Firestore
   ↓
4. QR token generated (UUID)
   ↓
5. QR link built:
   https://cloudestores.com/cloudehub/menu?
   storeId=user123&
   tableId=table456&
   qr=abc123def456

6. QR Code card displays with options:
   - Download QR → Save PNG
   - Share → Send via app
   - Go to Menu → View menu
   - Copy URL → Clipboard
```

---

## ✨ Key Features

| Feature       | Status             |
| ------------- | ------------------ |
| QR Display    | ✅ Dynamic         |
| Download      | ✅ Platform-aware  |
| Share         | ✅ Platform-aware  |
| URL Copy      | ✅ Selectable text |
| Menu Access   | ✅ Direct link     |
| Responsive    | ✅ Mobile & Web    |
| High Quality  | ✅ 3x pixel ratio  |
| Theme Support | ✅ Auto-themed     |

---

## 🚀 Usage Tips

1. **Download for Printing**

   - Click "Download QR"
   - Print the PNG image
   - Laminate or frame it
   - Place at table

2. **Share Digitally**

   - Click "Share"
   - Send via WhatsApp/Email
   - Staff can view menu
   - Customers can access

3. **Quick Access**

   - Click "Go to Menu"
   - Test the menu page
   - Verify QR code works
   - Check customer experience

4. **Copy Link**
   - Select the URL
   - Copy to clipboard
   - Use in digital platforms
   - Share in messages

---

**All QR code features are fully functional and production-ready!** ✅
