# Mouse Wheel Switch and Phone

The mouse wheel switches your weapons in GTA VI, and zooms while you aim through a scope. In a vehicle it changes the radio station, with the station's icon and name on screen. With the phone out, the wheel moves through icons and lists, left click selects and right click goes back. A script mod for VISE, for VODKA, Vodka Continued, Tequila and Larp More Better (LMB). Single player only.

**Version 1.3.8.** Settings, requirements, troubleshooting and the changelog are in [README.txt](README.txt).

**Mainly tested on Tequila.** The other launchers are still supported, but new versions get less testing there. Please report problems.

## Install

1. Install VISE in your launcher and close the game.
2. Copy the `mods` and `scripts` folders into your launcher's folder: `%LOCALAPPDATA%\VODKA`, or the folder with `vodka-continued.exe` or `tequila.exe` in it. On LMB, copy `mods` into the LMB folder and `scripts` into its `bin` folder.
3. Start the game.

## Files

| Path | What it is |
| --- | --- |
| `scripts/wheelswitch.luau` | The mod |
| `mods/WheelSwitch.dll` | Counts the wheel notches, because VISE scripts cannot see the wheel, notes if a mouse pointer is showing, and presses the Down or Up arrow key to turn a page of the phone's home screen |
| `source/wheelswitch.c` | Source code of that DLL |
| `source/build.sh` | How to build the DLL |

This mod contains:

- No files belonging to Rockstar Games
- No port or files required for a port
- No bypassing of anti-piracy protections

The code was written almost entirely by an AI assistant.
