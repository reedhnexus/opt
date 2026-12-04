# Purvansh Optimizer

A Windows desktop utility for Purvansh Gaming. The backend uses C++17. The Qt Quick interface has layered glass panels, a pointer-driven 3D parallax ring, animated buttons and a motion toggle.

## What it does

- Create one local profile per Windows user and sign in offline. The app saves a random salt and a PBKDF2-HMAC-SHA256 password hash. The profile acts as an app lock for your device. It has no server, subscriptions or licence verification.
- Monitor live CPU load, memory usage and the Windows system drive.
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
| `PurvanshOptimizer-1.0.0-win-x64.exe` | EXE installer |
| `PurvanshOptimizer-1.0.0-win-x64.msi` | MSI installer |
| `build/Release/PurvanshOptimizer.exe` | Build-tree app executable, which needs the matching Qt runtime |

For a manual build without installers, configure and build the app with CMake. Run `cmake --install build --config Release --prefix staged` after building to deploy the app and its runtime files into `staged`. The staged executable is under `staged/bin`.

### Build through GitHub Actions

Commit the contents of the extracted project folder at the root of a repository, including `.github`. Open **Actions → Windows installers** to run the included Windows workflow. Download the installers from the completed run's **Artifacts** section.

## First run

Open **Purvansh Optimizer** from the Start menu and create your profile with a display name and a password of at least 12 characters. To check an installation, sign out and sign back in, confirm the resource readings update, and try switching to a second power plan and restoring the original if the PC provides two plans. Open each Windows Settings shortcut and verify the page it opens. Test the EXE and MSI separately on a clean Windows VM before distributing either.

## Source layout

| Path | Purpose |
| --- | --- |
| `src/optimizer.cpp` | Local sign-in, telemetry, Windows power plan controls and settings links |
| `ui/` | Dashboard, sign-in, QML animations and glass artwork |
| `CMakeLists.txt` | Qt application build and EXE/MSI packaging |
| `scripts/build-windows.ps1` | Windows build and packaging command |

Qt is a separate dependency. Review your chosen Qt licence and the distribution terms for any bundled runtime before sharing installers with customers.
