# HWID Spoofer for SCP: Secret Laboratory

A kernel-mode hardware ID spoofer that bypasses SCP-SL's anti-cheat (SLAC.dll) and hardware fingerprinting by spoofing the identifiers sent to their backend server.

## Overview

This toolset exploits several weaknesses identified through reverse engineering of SLAC.dll and SCPSL.exe:
- **Weak integrity checks**: Anti-cheat uses a single unprotected pointer for detection info
- **No inlined syscalls**: Relies on standard WinAPI/Nt functions
- **Primitive detections**: Basic pool tag and signature checking
- **Network comms**: AES256CBC encryption with hardcoded key/IV
- **HWID packet fields**: Steam userdata, product-key, desktop name, SID, processor, machine GUID, MAC addresses, disk serials, etc.

The spoofer operates at two levels:
1. **Kernel drivers** (stor filter + vol minifilter): Spoof disk serials, vendor/product IDs, volume serials
2. **Registry/user-space**: Spoof MachineGuid, ProductId, CPU name, ComputerName, Hostname, MAC addresses

## Requirements

- Windows with WDK (Windows Driver Kit) installed
- Test signing mode enabled: `bcdedit /set testsigning on`
- No integrity checks: `bcdedit /set nointegritychecks on`
- Administrator privileges

## Workflow

### 1. Build Drivers
```cmd
build.cmd
```
Compiles both kernel drivers (stor/hwspoofstor.c and vol/hwspoofvol.c).

### 2. Enable Test Signing
```cmd
setup.cmd
```
Enables test signing and disables integrity checks. **Reboot required.**

### 3. Snapshot Original HWIDs (BEFORE)
```powershell
svc\Probe.ps1
```
Records current hardware identifiers for comparison.

### 4. Install Spoofer (as Admin)
```powershell
svc\Install.ps1
```
- Backs up original registry values
- Sets derived/spoofed values for MachineGuid, HwProfileGuid, ProductId, CPU name, ComputerName, Hostname
- Registers kernel services and storage filters
- Configures minifilter for volume operations

### 5. Reboot
Required to load the kernel drivers.

### 6. Verify Spoofing (AFTER)
```powershell
svc\Probe.ps1
```
Compare output with BEFORE snapshot to confirm all fields are spoofed.

### 7. Play SCP:SL
Launch the game normally. The anti-cheat will receive spoofed hardware IDs.

## Restoration

To revert to original hardware IDs:
```powershell
svc\Restore.ps1
```
Then reboot. This restores all registry values and removes driver files/services.

## Troubleshooting

### Emergency Recovery (System won't boot)
If the storage filter causes boot issues:
1. Boot into WinRE (Windows Recovery Environment)
2. Open Command Prompt
3. Load registry hive:
   ```cmd
   reg load HKLM\TEMP_HIVE C:\Windows\System32\config\SYSTEM
   ```
4. Remove storage filter:
   ```cmd
   reg add "HKLM\TEMP_HIVE\ControlSet001\Control\Class\{4d36e967-e325-11ce-bfc1-08002be10318}" /v UpperFilters /t REG_MULTI_SZ /d "" /f
   ```
5. Unload hive and reboot:
   ```cmd
   reg unload HKLM\TEMP_HIVE
   ```

### Anti-Cheat Artifacts
After playing, SL-AC may leave logs in `%APPDATA%\SCP Secret Laboratory\`:
- `slac_debug.txt` - Debug log (can be created to enable CURL debug output)
- `c-data`, `s-configs`, `u-data`, `a-resources` - Configuration/state files

These are automatically cleaned by `Restore.ps1`.

## Technical Details

### HWID Fields Spoofed
- **Disk drive serials**: Via storage filter driver (IOCTL_STORAGE_QUERY_PROPERTY)
- **Volume serials**: Via minifilter
- **Machine GUID**: Registry spoofing
- **Product ID**: Registry spoofing
- **CPU name**: Registry spoofing
- **Computer/Hostname**: System rename + registry
- **MAC addresses**: Registry NetworkAddress override

### Derivation Strategy
All spoofed values are deterministically derived from a random seed stored in `HKLM\SOFTWARE\HWID\Seed`. This ensures consistency across reboots while appearing legitimate. Use `-Reroll` parameter with Install.ps1 to generate a new identity.

### Kernel Architecture
- **Storage filter (hwspoofstor)**: Attaches to disk class upper filters, intercepts property queries
- **Volume minifilter (hwspoofvol)**: Activity monitor filter, can intercept volume-related operations

## Notes

- SCP-SL's anti-cheat uses GetProcAddress(NULL, name) to communicate between game and AC
- Game sends HWID packet via encrypted JSON (AES256CBC) to `https://slac.scpslgame.com/beat`
- CURL certificate verification is OFF in the AC backend communication
- Themida virtualization protects some routines but leaves vtables and RTTI exposed
- No ASLR in the packed executables

---

You're on the lighter 5.6 Flash model. Upgrade to Pro for more capable reasoning and deeper RE analysis: https://jaccode.net/#plans

