Mouse Wheel Switch and Phone 1.3.8
==================================

The mouse wheel switches your weapons, and zooms while you aim through a scope. In a
vehicle it changes the radio station, and shows the station's icon and name at the top
of the screen. With the phone out, the mouse controls the phone. (Called Mouse Wheel
Switch before 1.2.0.)
For GTA VI on VODKA, Vodka Continued, Tequila or Larp More Better (LMB), with VISE.
Settings are in the VISE menu (F4).

WHAT IT DOES
- On foot: scroll down = next weapon, scroll up = previous weapon.
- Aiming through a scope that can zoom: scroll up = closer, down = back. Your guns are
  not switched then. Aiming from the shoulder or with iron sights: the wheel switches guns.
- In a vehicle, gun hidden: the wheel changes the radio station.
- In a vehicle, gun out: the wheel switches your one-handed guns.
  Hide the gun and the wheel is back on the radio.
- With the phone out: the wheel moves left and right on the home screen, and up and
  down inside apps and in Reminders. Left click selects, right click goes back. Calls
  and the phone's camera are left alone.
- If added apps give your home screen more than one page, scroll past the last icon
  for the next page, and up past the first icon for the page before.
- If a reminder is waiting, the phone opens with the Reminders card selected. Scroll down
  to get to the icons, or left click to open the reminder.
- In phone-kit apps (such as Leonida Estates): the wheel moves up and down, left click
  selects, right click goes back. Hold right click or Backspace for about half a second
  to close the app.
- The station's icon and name show for about 2 seconds after each change. They
  come from your running game, so the names are the game's own.
- Works whether VODKA's own "Scroll wheel switches weapons" is on or off. One
  notch never switches twice, and VODKA's settings are not changed.
- In LMB the wheel normally presses D-pad left/right. While this mod handles the
  wheel, LMB does not get those notches, so nothing happens twice.

The wheel is left alone while you hold Tab (weapon wheel), are in a call or have a
mouse pointer on screen, and in LMB also while you hold Alt. Weapons are not switched in cutscenes.

SETTINGS (F4 -> Extensions -> Mouse Wheel Switch and Phone)
- Wheel switches weapons             default ON
- Wheel changes radio in vehicles    default ON   (off: always switches guns)
- Wheel and mouse control the phone  default ON
- Wheel zooms scopes                 default ON
- Include empty hands                default OFF
- Reverse wheel direction            default OFF
- Show radio station                 default ON
- Radio station size                 Small, Medium (default), Large, Very large
- Weapon sensitivity                 High (every notch, default) to Very low (4)
- Radio sensitivity                  the same, set separately
Click a size or sensitivity row to move to the next value. Changes apply at once
and are kept between sessions.

REQUIREMENTS
- One of these launchers, with VISE (0.9.9 or 0.9.10):
    Tequila (tested on 0.8.1, 0.8.3-rc2 and 1.0.0)
    VODKA (tested on 0.9.2) or Vodka Continued
    Larp More Better (made for 0.8.1)
  New versions are now mainly tested on Tequila. The other launchers are still
  supported, but get less testing, so please report problems there.
  The phone controls and the scope zoom are so far only tested in Tequila, the zoom
  with one rifle (Shrewsbury SM-69).
- GTA VI build 1.0.2.1
- VODKA: "Native mods" enabled (it is by default)
- Single player only

INSTALL IN VODKA
1. Close the game.
2. Copy the "mods" and "scripts" folders into your VODKA folder
   (usually %LOCALAPPDATA%\VODKA), so you end up with:
     VODKA\mods\WheelSwitch.dll
     VODKA\scripts\wheelswitch.luau
3. Start the game.

INSTALL IN VODKA CONTINUED OR TEQUILA
The same, but copy both folders into the folder with vodka-continued.exe or
tequila.exe in it. Tequila does not come with VISE, so install VISE there first.

INSTALL IN LARP MORE BETTER (LMB)
1. Close the game. In larp-launcher.exe open Mods and click Install VISE, if you
   don't have it yet.
2. Drop this ZIP on the Mods page. It puts the files here:
     <LMB folder>\mods\WheelSwitch.dll
     <LMB folder>\bin\scripts\wheelswitch.luau
3. Start the game from the launcher.

More than one launcher? Install the mod in each. They don't affect each other,
and each keeps its own settings.

UNINSTALL
Delete these files from your launcher's folder (in LMB, "scripts" is inside "bin"):
  mods\WheelSwitch.dll, scripts\wheelswitch.luau,
  scripts\.data\wheelswitch.json (your settings)

GOOD TO KNOW
- Throwables and tools are not in the scroll list. Use the weapon wheel for them.
- After you put a gun away in a vehicle, the wheel is back on the radio after about
  1.5 seconds.
- After a fast spin the phone catches up one step at a time, up to 8 notches. A left
  click waits for that. A right click or scrolling the other way cancels the rest.
- Turning a page of the home screen can take up to about a second.
- Added apps do nothing? If you take the phone out again within about 1.5 seconds,
  VISE can lose track of the home screen. Put the phone away, wait 3 seconds and take
  it out again.
- On some setups VISE's phone support is off or does not find the home screen. The mod then
  goes by your clicks to know if an app is open, and the wheel does not turn pages of the home screen. This is only
  tested in a simulation so far, so please report problems.
- If you select an app that does not open, the wheel moves up and down for about 2
  seconds before it moves left and right again.
- A scope without zoom: the first scroll in each direction does nothing while the mod
  checks. After that the wheel switches guns there.
- If you use vise-mnk, turn its wheel option off. It turns the wheel into gamepad
  presses, so one notch could do two things.
- The first time you reach a station its icon can appear a moment after the name,
  while the game loads it.
- On a VISE version without picture support you only see the station's name.
- With Tequila's native engine the station's name is in VISE's own font, because the
  game's font comes out scrambled there.

TROUBLESHOOTING
- The wheel does nothing: check that both files are in place and restart the game.
  vise.log (in the VODKA folder, or in bin in LMB) must have a line
  "wheelswitch: wheel reader connected".
- "WheelSwitch.dll is not loaded" in vise.log: the DLL is missing from mods\, or
  "Native mods" is off in VODKA.
- No "wheelswitch:" lines at all: VISE is not running the script. The file must be
  named wheelswitch.luau (turn on file extensions in Explorer).
- Anything else: post the vise.log lines that start with "wheelswitch:".

HOW IT WORKS (for the curious)
- VISE scripts cannot see the mouse wheel. WheelSwitch.dll counts the wheel notches
  of the game's own window and puts the counts in a small memory page inside the
  game, and notes whether a mouse pointer is showing, so that clicks in a menu do not
  reach the phone. It changes no game code, writes no files and makes no network
  connections. Under VODKA it blocks nothing.
- Key presses: the DLL presses the Down or Up arrow key once to turn a page of the
  phone's home screen, because VISE turns pages only on the real keys. It does this
  only when you scroll past the last or first icon, with the game in front and no
  mouse pointer showing. It sends no other input. The script asks for it through its
  own settings file, which the DLL reads.
- In LMB it also keeps wheel notches from LMB while the script handles the wheel. It
  reads that from the script's own settings file, and when the wheel turns it checks
  if Tab or Alt is held. If the script stops answering, LMB gets the wheel back
  after about a second.
- For the scope the script presses the game's own zoom action. To know if the phone is on
  screen it reads the game's list of open screens from memory, only while the phone may
  be out. It only reads there.
- wheelswitch.luau reads the counts and uses the game's own functions to switch the
  weapon or station. While it handles the wheel it mutes the game's next/previous
  weapon actions. With the phone out it presses the phone's own left, right, up, down,
  select and back actions, and mutes shooting and aiming. In the top row of a further
  page of the home screen it keeps "up" from the game, so that VISE can turn the page.
- Some antivirus programs may be wary of an unsigned DLL. The full source code is
  in the "source" folder. Build: source\build.sh (Zig 0.17.1).

SOURCE AND UPDATES
https://github.com/FIftyFivesDev/MouseWheelSwitch

CHANGES
1.3.8  Fix: if VISE does not find the phone's home screen, scrolling down there jumped a
       whole row of apps, while apps worked normally.
       Updating from 1.2.6 or newer: only scripts\wheelswitch.luau changed. From older
       versions: close the game and replace both files. Your settings are kept.
1.3.7  Fix: with a reminder waiting, the wheel did nothing on the home screen until you
       pressed the down arrow.
       Fix: with a reminder waiting, you could get stuck on the second page of the home
       screen.
       Fix: on launchers where VISE's phone support is off, scrolling down on the home
       screen jumped a whole row of apps.
       Updating from 1.2.6 or newer: only scripts\wheelswitch.luau changed. From older
       versions: close the game and replace both files. Your settings are kept.
1.3.6  Fix: when Reminders was the first thing opened on the phone, the wheel went left and
       right instead of moving through the list.
       Updating from 1.2.6 or newer: only scripts\wheelswitch.luau changed. From older
       versions: close the game and replace both files. Your settings are kept.
1.3.5  Fix: 1.3.4 lowered the frame rate all the time (about 32 fps became 25 on the test
       PC, in Tequila). If you have 1.3.4, please update.
       Updating from 1.3.4 or 1.2.6: only scripts\wheelswitch.luau changed. From older
       versions: close the game and replace both files. Your settings are kept.
1.3.4  New: while you aim through a scope that can zoom, the wheel zooms instead of
       switching guns. Can be turned off.
       New: wheel and mouse work in phone-kit apps such as Leonida Estates. Holding right
       click or Backspace closes the app.
       Fix: the wheel went left and right in the messages when a text was the first thing
       opened on the phone.
       Fix: right click could be ignored after a text opened the phone.
       Updating from 1.2.6: only scripts\wheelswitch.luau changed. From older versions:
       close the game and replace both files. Your settings are kept.
1.2.6  New: scrolling past the last or first icon turns the page of the phone's home
       screen, so apps on the second page can be reached with the wheel.
       Fix: fast scrolling on the phone no longer loses notches.
       Fix: in some added apps the wheel stopped scrolling after about 2 seconds.
       Fix: when a message opens the phone straight in the chats, the wheel scrolls
       there and no longer switches weapons.
       Fix: the wheel went the wrong way after taking the phone out again quickly.
       Updating from any older version: close the game and replace both files. Your
       settings are kept.
1.2.2  Fix: in an app opened right after taking out the phone, the wheel did not scroll
       the list. Updating from 1.2.0: only scripts\wheelswitch.luau changed.
1.2.0  New name: Mouse Wheel Switch and Phone.
       New: the mouse controls the phone while it is out. Wheel = move, left click =
       select, right click = back. Can be turned off.
       Fix: the wheel no longer switches weapons while the phone is out.
       Fix: switching guns quickly in a vehicle no longer changes the radio station.
       Updating: close the game and replace both files. Your settings are kept.
1.1.1  Fix: scrambled letters in the station's name with Tequila's native engine.
       Updating from 1.1.0: only scripts\wheelswitch.luau changed.
1.1.0  New: works in Larp More Better (LMB) as well as VODKA, from the same ZIP.
       Fix: scrolling while the game is paused no longer switches a weapon or
       station afterwards.
       Updating: close the game and replace both files.
1.0.0  First release.

This mod contains:
– No files belonging to Rockstar Games
– No port or files required for a port
– No bypassing of anti-piracy protections
