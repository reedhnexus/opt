# Purvansh Optimizer 1.3.0

Windows desktop optimizer built with C++ and Qt Quick. The dashboard shows live hardware usage and the current or most recent game session. It uses layered glass surfaces, pointer-driven 3D parallax and a shader accent. Settings remembers your theme and controls motion for theme, tab and parallax transitions. Local profiles and existing licences keep their original formats.

## Game Mode and hardware monitor

**Balanced** selects the standard Windows Balanced power plan where available and enables Windows Game Mode. The Power plans page can restore the previous plan. The Game Mode toggle is also available separately. **Maximum performance** previews the custom Purvansh playbook. Its apply control is disabled until a playbook is implemented.

To monitor a game, launch it, open **Hardware**, choose its window, and select **Start tracking**. The app samples the chosen process until it exits or you stop tracking. The latest session remains visible until you sign out or start another. CPU usage is normalized to the machine’s logical processors, RAM is the process working set, and GPU usage shows the busiest engine exposed by Windows. GPU readings can be unavailable on some drivers, and frame-rate capture is outside this version.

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

Open a new Command Prompt in the extracted project, then run `tools\keygen.cmd` for interactive prompts or use a command below. Keep both issuer files in `tools` alongside the source tree. Keep your private PEM outside the repository and customer installer.

```cmd
tools\keygen.cmd -Action issue -KeyPath "C:\Private\license_private.pem" -Name "Customer Name" -Machine AAAAA-BBBBB-CCCCC-DDDDD -Tier Pro -Days 365
tools\keygen.cmd -Action issue -KeyPath "C:\Private\license_private.pem" -Name "Customer Name" -Lifetime
```

The command prints a `PVOP1` licence for the app's **Licence** page. Copy the customer’s Machine ID from that page when you want a machine-bound licence. If you omit `-Machine`, it can activate on any PC. You can also set the `PVOP_PRIVATE_KEY` environment variable for your issuer session instead of supplying `-KeyPath`.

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

The build writes the unsigned `PurvanshOptimizer-1.3.0-win-x64.exe` and `PurvanshOptimizer-1.3.0-win-x64.msi` to `dist`. Test UAC launch, activation, tweaks, live GPU sampling and app removal on Windows before distributing. The build does not include the issuer tool or your private key. Review Qt redistribution terms before sharing bundled installers.

To rebuild the optional dashboard shader after editing its source, use Qt 6.8’s shader baker.

```powershell
qsb --glsl '100 es,120,150' --hlsl 50 --msl 12 -o ui/shaders/liquid-lens.frag.qsb ui/shaders/liquid-lens.frag
```
