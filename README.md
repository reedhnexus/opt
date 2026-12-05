# Purvansh Optimizer

A Windows desktop utility for Purvansh Gaming. The backend uses C++17. The Qt Quick interface has layered glass panels, a pointer-driven 3D parallax ring, animated buttons and a motion toggle.

## What it does

- Create one local profile per Windows user and sign in offline. The app saves a random salt and a PBKDF2-HMAC-SHA256 password hash. The profile acts as an app lock for your device. It has no server or subscriptions.
- Monitor live CPU load, memory usage and the Windows system drive.
- **Licensing:** monitoring is free; every optimizing action (one-click **Optimize now**, applying a power plan, opening the Windows tool shortcuts) is locked until a valid licence is activated. See *Licensing* below.
- Apply an existing Windows power plan. The app saves the original plan across restarts so you can restore it. A PC that only exposes one plan will show one option.
- Open Windows Settings for Startup apps, Game Mode and Storage. Windows handles any settings changes and file cleanup you choose there.

## Build the EXE and MSI on Windows

1. Install **Visual Studio 2022** or **Build Tools 2022** with **Desktop development with C++** and a Windows SDK. Install **CMake 3.30+** and **Qt 6.8+ for MSVC 2022 64-bit**. Include Qt Quick and Qt Quick Controls in your Qt kit.
2. Install **NSIS 3** and the **.NET 6 SDK** for WiX 4. In PowerShell, install WiX and its UI extension.

   ```powershell
   dotnet tool install --global wix --version 4.0.6
   wix extension add -g WixToolset.UI.wixext/4.0.6
   ```

3. Open PowerShell in the extracted `PurvanshOptimizer` folder. Replace the Qt path below with your kit path, then run the build script.

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\scripts\build-windows.ps1 -QtRoot 'C:\Qt\6.8.3\msvc2022_64'
   ```

The script creates both unsigned installers in `dist`. Use one installer format per PC.

| File | Purpose |
| --- | --- |
| `PurvanshOptimizer-1.1.0-win-x64.exe` | EXE installer |
| `PurvanshOptimizer-1.1.0-win-x64.msi` | MSI installer |
| `build/Release/PurvanshOptimizer.exe` | Build-tree app executable, which needs the matching Qt runtime |

For a manual build without installers, configure and build the app with CMake. Run `cmake --install build --config Release --prefix staged` after building to deploy the app and its runtime files into `staged`. The staged executable is under `staged/bin`.

### Build through GitHub Actions

Commit the contents of the extracted project folder at the root of a repository, including `.github`. Open **Actions → Windows installers** to run the included Windows workflow. Download the installers from the completed run's **Artifacts** section.

## Licensing

Licences are signed offline keys (`PVOP1.<payload>.<signature>`, ECDSA P-256 + SHA-256). The app embeds only the **public** key (`src/license_pubkey.h`) and verifies keys with Windows CNG, so no server is needed and keys cannot be forged without your private key. The lock is enforced in the C++ backend (`requireLicense()` guards `optimizeNow`, `applyPlan` and `openSettings`), not just in the UI. *Restore previous plan* stays available so an expired customer can always undo a change.

Each key can carry a holder name, tier, expiry (or lifetime) and optional **machine binding**. The customer copies the *Machine ID* from the app's Licence page and sends it to you.

**Easiest:** copy `license_private.pem` into the `tools` folder and double-click `tools\keygen.cmd`. It installs what it needs, then asks for the customer name, Machine ID, plan and days (or `L` for lifetime), prints the key, copies it to the clipboard and records it in `licenses_issued.log`. Keep `tools` (the keygen) away from customers.

Command-line equivalents:

```powershell
pip install cryptography
cd tools

# One time. Writes src/license_pubkey.h and your private key. Rebuild the app afterwards.
python license_tool.py --key ..\..\license_private.pem init

# Per customer (omit --machine for a key that works on any PC)
python license_tool.py --key ..\..\license_private.pem issue --name "Customer Name" --machine XXXXX-XXXXX-XXXXX-XXXXX --days 365
python license_tool.py --key ..\..\license_private.pem issue --name "Customer Name" --lifetime

# Check a key
python license_tool.py --key ..\..\license_private.pem verify "<key>"
```

**Keep `license_private.pem` secret and backed up, outside the repository.** Anyone holding it can mint keys, and if you lose it you cannot issue new ones for this build. Re-running `init --force` invalidates every key already issued. The `.gitignore` excludes `*.pem`.

Security notes: the licence is stored in `%LOCALAPPDATA%\Purvansh Gaming\Purvansh Optimizer\license.key`. Expiry uses the system clock, with a basic check that detects the clock being set back after the app has seen a later date. Offline licensing cannot be revoked remotely, and a determined person can still patch a locally installed binary, so treat this as protection against casual sharing and unlicensed use. Code-sign the installers and add online activation if you later need revocation or per-seat limits.

## First run

Open **Purvansh Optimizer** from the Start menu and create your profile with a display name and a password of at least 12 characters. Without a licence the Optimize and Apply buttons show a lock and lead to the Licence page. To check an installation, sign out and sign back in, confirm the resource readings update, and try switching to a second power plan and restoring the original if the PC provides two plans. Open each Windows Settings shortcut and verify the page it opens. Test the EXE and MSI separately on a clean Windows VM before distributing either.

## Source layout

| Path | Purpose |
| --- | --- |
| `src/optimizer.cpp` | Local sign-in, telemetry, Windows power plan controls, settings links and licence gating |
| `src/license.cpp` | Licence key parsing, signature check (Windows CNG) and machine ID |
| `tools/license_tool.py` | Vendor-side key generator (not shipped to customers) |
| `ui/` | Design tokens (`Theme.qml`), components, pages, sign-in and licence screens |
| `CMakeLists.txt` | Qt application build and EXE/MSI packaging |
| `scripts/build-windows.ps1` | Windows build and packaging command |

Qt is a separate dependency. Review your chosen Qt licence and the distribution terms for any bundled runtime before sharing installers with customers.
