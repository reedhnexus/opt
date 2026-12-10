# Purvansh Optimizer 1.2.0

Windows desktop optimizer built with C++ and Qt Quick. The overview monitors CPU, memory and system drive usage. Settings applies and remembers the light or dark appearance immediately. Local profiles and existing licences use the same formats as 1.1.0.

## Windows controls

Sign in and activate a licence to apply tweaks or remove apps. Power-plan changes still offer an undo action.

| Control | What it changes |
| --- | --- |
| Limit diagnostic data | Sets the machine policy to Required diagnostic data or preserves an existing stricter setting. Turning it off clears that policy value. Windows edition and organization policy determine the effective diagnostic level. |
| Reduce background activity | Applies the default Force Deny policy for Windows apps. Turning the toggle off clears that default. Per-app policies can take precedence. |
| Optimize storage | Turns Storage Sense on or off for the current Windows user. Windows follows the existing cleanup schedule and rules. |
| Prefer the power-saving GPU | Sets the Windows power-saving graphics preference for the selected desktop executable. Windows typically chooses the integrated GPU on hybrid systems. Restart the selected app to apply its preference. Turning the toggle off clears the GPU preference for that executable. |
| Disable Windows hypervisor at boot | Sets the current Windows boot entry to Off after confirmation. Turning it off sets launch back to Auto. Either change takes effect at the next Windows restart. |

The two machine policies and hypervisor setting require an administrator session. The **Restart as administrator** button relaunches the app with a Windows UAC prompt. Sign back in after relaunching. If you enter credentials for a different Windows user, per-user settings and app removals apply to that account.

Hypervisor changes can affect Hyper-V, WSL 2, Windows Sandbox and virtualization-based protections such as Memory Integrity. Windows can block boot configuration changes. The app reports that error and leaves recovery and security settings under Windows control.

**Debloat** lists installed, removable packages from a curated set of optional inbox apps, such as Clipchamp, Xbox Game Bar, Microsoft News and Phone Link. Select the apps to remove, review the exact list and confirm. Removal applies to the current Windows account. Debloat can remove local app data, and its result identifies any failures.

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

With GitHub, commit the extracted project contents including `.github`. Run **Actions → Windows installers** and download the build artifact.

For a local build, install Visual Studio 2022 with Desktop development with C++, CMake 3.30+, Qt 6.8+ for MSVC 2022 x64, NSIS 3 and the .NET 6 SDK for WiX 4. Install the packaging tools and run the build script from PowerShell.

```powershell
dotnet tool install --global wix --version 4.0.6
wix extension add -g WixToolset.UI.wixext/4.0.6
powershell -ExecutionPolicy Bypass -File .\scripts\build-windows.ps1 -QtRoot 'C:\Qt\6.8.3\msvc2022_64'
```

The build writes the unsigned `PurvanshOptimizer-1.2.0-win-x64.exe` and `PurvanshOptimizer-1.2.0-win-x64.msi` to `dist`. Test installation, activation, toggles and app removal on Windows before distributing. The build does not include the issuer tool or your private key. Review Qt redistribution terms before sharing bundled installers.
