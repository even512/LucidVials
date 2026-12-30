# Changelog

## 1.2.6

- New option "Color" for the party frames on the "Party & Raid" tab: show each member's health tube in their class color. The default stays green.

## 1.2.5

- Fixed: your energy and focus now fill smoothly as they regenerate instead of jumping about every two seconds.

## 1.2.4

- Updated the interface version for Retail 12.1.7.
- New player frame ornament (elite, rare, rare elite, boss) in the Portrait tab "Ornament & class crest"; try it with `/vials test player <kind>`.
- New small class crest on the ring next to the portrait for player, target and focus (players only, off by default).
- Fixed: Blizzard's XP text could show over the Vials text after login or /reload.

## 1.2.3

- New pet frame: your pet gets a small vial in Blizzard's size and place, with its own portrait style, facing and numbers. Turn it off on the General tab to get Blizzard's frame back.
- New focus frame in the full target look (ring, ornaments, auras, numbers), plus a target-of-focus vial like the target of target. Both follow Blizzard's large/small focus setting and can be turned off on the General tab.
- Party and raid frames now follow Blizzard's health text setting. A new "Health text" option on the "Party & Raid" tab can override it with percent, value, missing health or off.
- Fixed: with "always face left/right" and a portrait style other than Default, the old portrait could stay or vanish briefly when you changed targets. It now updates right away.
- Fixed: the facing option now also works for NPCs when the Class icon style is used.
- Fixed: the target of target no longer covers the target's buffs and debuffs. With the target of target shown, the aura rows get shorter so nothing sits underneath it.
- Fixed: two-column checkboxes in the settings could overlap their neighbours with long labels.
- Updated tooltips for the five-second rule and the health colour; the health colour "Default" is now called "Default (Blizzard)", as it follows Blizzard's reaction colours.

## 1.2.2

- New option "Healer trail" per frame group on the "Party & Raid" tab (off by default): health a member has just lost stays as a dark red liquid in the empty part of the tube (same texture and glass look as the fill, slightly translucent) and then drains away slowly, so you can see at a glance who is taking a lot of damage. More damage before it has drained makes the trail grow, healing shortens it from below. The hold time (1-5 seconds) can be set. Works with the Full and Light look and replaces the short glowing trail of these tubes.
- New option "Fill height" for raid frames on the "Party & Raid" tab: choose how much air stays above the liquid. "Thin air layer" or "Filled to the top" make full tiles read as full at a glance; bubbles, flow and the piston stay. The default is unchanged.
- The Light look of party and raid frames now lets the liquid slosh like the Full look, at a reduced update rate. It still shows no hit or heal effects and no glowing damage trail, which keeps large raids cheap.
- New option "Damage trail" per frame group (on by default) next to the hit and heal effects: turns the short glowing damage trail of the tubes on or off on its own. The hit effects tooltip no longer mentions it.
- Fixed: after switching a frame group from Full to Light, the last slices of the liquid could stay raised near the end of the fill and show as lighter blocks (also in the preview). They now lie flat again.

## 1.2.1

- Party and raid frames now show hit and heal effects like your own frame: a flash, sparks and a damage trail when a member takes damage, a streak of light and sparkles when they are healed. Two new options per frame group (Hit effects, Heal effects) on the "Party & Raid" tab, on by default; they only work with the Full look.
- The party and raid test (/vials test party, /vials test raid) now shows these effects in a fixed 6.4-second loop that repeats exactly.

## 1.2.0

- Party and raid frames: Blizzard's party and raid frames get Lucid Vials liquid tubes, with role crest, level gem and auras set in the frame. Raid frames are off by default; turn them on in the new "Party & Raid" tab.
- New "Party & Raid" tab with look (full, lite, static), role crest size, piston at the fill edge, animation rate and test buttons for party and raid.
- New "Animation rate" option per frame group: draw every frame, every 2nd or every 3rd frame to save performance in large raids.
- Health tube colour for player, target and target of target: default green, class colour, or class colour with NPCs by reaction.
- Names in party and raid frames: font, size, outline, shadow, colour, alignment and maximum length on the Font tab.
- Druids get a mana tube while in forms; Retail shows the alternate power bar as a tube.
- New portrait style "Class icon".
- Five-second rule: the countdown now only appears after spells that cost mana, with new styles (ring, tint, fill from the left, rays); rays light up when regeneration starts, and nothing shows at full mana. All styles can be tried in the preview.
- The dead text on frames is hidden behind the tube, a subtle shimmer marks combat, and portraits face the right way automatically.
- New commands: /vials perf raid to measure raid frame cost, /vials test party and /vials test raid.

## 1.1.4

- Target buffs and debuffs now wrap into further rows like Blizzard's, instead of stopping after one row.
- On Forever, Blizzard's small faction crest at the side of the portrait no longer shows next to our crest.
- New "Facing" option on the Portrait tab, separately for the player and the target: mirror the portrait of every style so it looks the other way; models show their mirrored view.

## 1.1.3

- New option "Countdown to regeneration" on the Liquid tab (off by default): after each spell a small ring next to your mana tube fills up over the five seconds until mana regeneration resumes, optionally with the seconds shown.
- New slider "Heal preview strength" on the Liquid tab: higher values make the incoming heal preview brighter, with a soft shimmer at its edge; 100 % keeps the current look.
- The preview's "Heal" button now also shows the heal preview, and a new "Countdown" button plays the ring.
- With PvP enabled, Blizzard's large faction flag no longer covers the portrait ring and tubes; a small faction crest now sits neatly on the ring instead.

## 1.1.2

- Hidden Blizzard buff and debuff buttons under the target frame no longer catch the mouse, so tooltips match the icons you see.
- With Blizzard's "Both" status text the percent and the number now sit cleanly at the left and right of the tube, clear of the portrait ring.
- The settings preview now shows exactly the numbers and positions of your real frames, including Blizzard's rounding and short numbers.
- New option "Show regeneration clearly" on the Liquid tab (off by default): a bright pulse marks the moment mana regeneration resumes after the five-second rule, with a test button in the preview.

## 1.1.1

- Leftovers of Blizzard's power bar (full-resource pulse, gain/loss flash, cost preview, spark) no longer show on top of the power tube.
- Your own number formats show nothing instead of "0 / 0" or "0%" for a unit without that resource.
- The target-of-target tube now changes colour when its resource type changes.

## 1.1.0

- Redesigned settings window with six tabs (General, Liquid, Portrait, Text & numbers, Font, Profiles) and its own values per frame.
- A live preview sits beside every tab, with sliders for health, power and experience, a target type picker, test buttons and a dark, light or game-world background.
- Every slider marks its default value, and a right-click resets it; dropdowns and checkboxes name their default too.
- Choose the font for every text element: three new bundled fonts, the Blizzard fonts and the fonts of other addons via LibSharedMedia.
- Health, power and experience can show a permanent value text, with several formats, a number that floats on the liquid level or one etched into the glass.
- Blizzard-style numbers can stay in Blizzard's spot or sit centred in the tube.
- The player and target portraits get four animated styles: living painting, submerged in the vial, a reacting model and a plain animated model.
- The new Profiles tab lets every character use its own profile, with create, copy, rename and reset.
- Out of the box everything looks exactly as before; all of this is optional.

## 1.0.2

- The boss ornament on the target portrait now sits cleanly on the ring, and the quest symbol no longer covers a horn.

## 1.0.1

- In combat the liquid now takes the colour of the debuff's border: blue for magic, purple for curse, orange for disease, green for poison, red for everything else.
- The grey veil in combat is gone.
- In WoW Forever the frames show the full name with surname.

## 1.0.0

- First release: the player, target and target-of-target frames become bronze glass vials with liquid health and resource.
- The liquid sloshes with your movement, glides to new values and leaves a glowing damage trail.
- Hits, heals, mana regeneration, shields and debuffs show as effects inside the glass.
- The experience bar becomes a liquid tube with a rested section and a level-up effect.
- The target portrait gets dragons for elite and rare, a crest for bosses, a raid marker, the quest symbol and a level gem.
- Two looks: piston chamber (default) or plain liquid edge, switchable with `/vials style`.
- Settings window via `/vials config` and in the game's AddOns options; `/vials` lists all commands.
- Works on WoW Forever and Retail, alone or together with Lucid.
