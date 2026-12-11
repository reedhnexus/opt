# Adrenaline 1.4.0

Windows desktop optimizer built with C++ and Qt Quick. The dashboard shows live hardware usage and the current or most recent game session. It uses layered glass surfaces, pointer-driven 3D parallax and a shader accent. The white glass theme is the default. Settings remembers your theme and controls motion for theme, tab, slider and parallax transitions. The rebrand retains the original local profile and preference storage. If you generated your own issuer key, use your existing `src/license_pubkey.h` when building Adrenaline so it accepts your existing licences.

## Game Mode and hardware monitor

**Balanced** selects the standard Windows Balanced power plan where available and enables Windows Game Mode. The Power plans page can restore the previous plan. The Game Mode toggle is also available separately. **Maximum performance** opens **Adrenaline Maximum**, the review screen for the official ReviOS 26.10 playbook by Revision. The first selection looks for `Revi-PB-26.10.apbx` in Downloads or asks for the original file. Adrenaline verifies it against Revision’s published SHA-256, then shows where to find it. Choose **Show playbook folder**, open AME Wizard, and drag in the file to review and confirm the Windows changes. The playbook can change Windows security settings and may require a restart. AME Wizard reports its own progress.

Adrenaline keeps the original playbook with its upstream attribution. Use the matching file supplied separately or obtained from the [ReviOS 26.10 release](https://github.com/meetrevision/playbook/releases/tag/26.10). See [Revision’s installation guide](https://www.revi.cc/docs/playbook/install) for the supported workflow.

To monitor a game, launch it, open **Hardware**, choose it, and select **Start tracking**. The picker recognizes supported game executables, including VALORANT, Roblox, Fortnite, Counter-Strike 2 and Minecraft for Windows. The latest session remains visible until you sign out or start another. CPU usage is normalized to logical processors and GPU usage shows the busiest engine exposed by Windows.

Average FPS comes from displayed-frame timing recorded by Intel PresentMon for the selected process. The reading shows a dash until usable frames arrive. It can remain unavailable when Windows or the game does not expose display events. The package contains the version 2.3.1 console binary and its MIT licence, and verifies the release hash before capture.

## Windows controls

Sign in and activate a licence to apply tweaks or remove apps. Power-plan changes still offer an undo action.

| Control | What it changes |
| --- | --- |
| Limit diagnostic data | Sets the machine policy to Required diagnostic data or preserves an existing stricter setting. Turning it off clears that policy value. Windows edition and organization policy determine the effective diagnostic level. |
| Reduce background activity | Applies the default Force Deny policy for Windows apps. Turning the toggle off clears that default. Per-app policies can take precedence. |
| Optimize storage | Turns Storage Sense on or off for the current Windows user. Windows follows the existing cleanup schedule and rules. |
| Prefer the power-saving GPU | Sets the Windows power-saving graphics preference for the selected desktop executable. Windows typically chooses the integrated GPU on hybrid systems. Restart the selected app to apply its preference. Turning the toggle off clears the GPU preference for that executable. |
| Disable background game capture | Turns off the Windows setting for recording recent gameplay in the background. |
| Reduce Windows transparency | Turns off the Windows transparency preference. |
| Disable Windows tips | Applies the Windows tips policy on supported editions. |
| Disable Windows hypervisor at boot | Sets the current Windows boot entry to Off after confirmation. Turning it off sets launch back to Auto. Either change takes effect at the next Windows restart. |

Each Windows launch requests administrator privileges through the app manifest. Windows shows UAC when elevation is required. If you enter credentials for a different Windows user, per-user tweaks and package removals apply to that account.

Hypervisor changes can affect Hyper-V, WSL 2, Windows Sandbox and virtualization-based protections such as Memory Integrity. Windows can block boot configuration changes. The app reports that error and leaves recovery and security settings under Windows control.

**Debloat** lists Store packages for the current account and desktop apps registered with Windows across both registry views. Portable or otherwise unregistered programs may be absent. It shows known app-specific effects where available and general removal consequences for other entries. Desktop sizes come from installer metadata. Store sizes are estimates from readable package files within a scan budget. Both can show “Unknown size.”

Eligible Store apps and machine-wide MSI products can be removed after reviewing the selection. Store removal applies to the current Windows account. MSI removal can affect all users and may show its own confirmation dialog. Other desktop apps can be opened through **Windows uninstall** to use their publisher’s uninstaller. Protected packages and shared dependencies are ineligible. Sizes describe installed content and can differ from actual space reclaimed.

## Issue licences from Command Prompt

The issuer tool uses PowerShell 7.4 or newer. Customers only need the app. Install the issuer prerequisite with:

```cmd
winget install --id Microsoft.PowerShell --source winget
```

**One-time issuer setup.** Place your existing matching signing key at `%LOCALAPPDATA%\PurvanshOptimizer\issuer.pem`, or set the `PVOP_PRIVATE_KEY` environment variable to its path. Keep the key outside the project and customer installer.

Run `tools\keygen.cmd` from the extracted project. It asks for the customer name and validity, then prints a Pro licence. Enter a number of days, a shortcut such as `1m` (minute), `1mon` (calendar month) or `1y` (calendar year), or `L` for lifetime. The tool copies the customer message after issuing the licence. The command-line options below are available for device binding or automation.
```cmd
tools\keygen.cmd -Action issue -KeyPath "C:\Private\license_private.pem" -Name "Customer Name" -Machine AAAAA-BBBBB-CCCCC-DDDDD -Tier Pro -Days 365
tools\keygen.cmd -Action issue -KeyPath "C:\Private\license_private.pem" -Name "Customer Name" -Lifetime
```

The command prints a `PVOP1` licence for the app's **Licence** page. Use **Copy** on the customer’s Licence page to get the full Machine ID for a machine-bound licence. The page displays a shortened preview. If you omit `-Machine`, it can activate on any PC. You can also set the `PVOP_PRIVATE_KEY` environment variable for your issuer session instead of supplying `-KeyPath`.

The archive retains the original public key. Using the original matching ECDSA P-256 private PEM preserves compatibility with issued keys and existing installs. If that PEM is lost, generate a new private key and update the source public key in a private copy of the project.

```cmd
tools\keygen.cmd -Action init -KeyPath "C:\Private\new_license_private.pem"
```

Create the private directory first and restrict access to it. `init` requires a new filename and updates `src\license_pubkey.h`. Rebuild after changing the public key. Previous licences and installers remain tied to the original key, so issue replacement licences for the new build. The optional `-Action public` updates the header from an existing private PEM without generating a new one.

## Build Windows x64 installers

Commit the extracted project contents to the GitHub repository root on its default branch. Check that `.github/workflows/windows-installers.yml` is present beside `CMakeLists.txt`, `src` and `ui`. Run **Actions → Windows installers** and download the build artifact.

For a local build, install Visual Studio 2022 with Desktop development with C++, CMake 3.30+, Qt 6.8+ for MSVC 2022 x64, NSIS 3 and the .NET 6 SDK for WiX 4. Install the packaging tools and run the build script from PowerShell.

```powershell
dotnet tool install --global wix --version 4.0.6
wix extension add -g WixToolset.UI.wixext/4.0.6
powershell -ExecutionPolicy Bypass -File .\scripts\build-windows.ps1 -QtRoot 'C:\Qt\6.8.3\msvc2022_64'
```

The build writes the unsigned `Adrenaline-1.4.0-win-x64.exe` and `Adrenaline-1.4.0-win-x64.msi` to `dist`. Test UAC launch, activation, tweaks, live GPU and FPS sampling, and app removal on Windows before distributing. The installer workflow checks the exact bridge with Windows PowerShell before building. The build does not include the issuer tool or your private key. Review Qt redistribution terms before sharing bundled installers.

To rebuild the optional dashboard shader after editing its source, use Qt 6.8’s shader baker.

```powershell
qsb --glsl '100 es,120,150' --hlsl 50 --msl 12 -o ui/shaders/liquid-lens.frag.qsb ui/shaders/liquid-lens.frag
```
