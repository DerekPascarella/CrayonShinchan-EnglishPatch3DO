# Crayon Shin-chan: Mystery of the Puzzle Demon King

<img width="165" align="right" src="cover.png" alt="Crayon Shin-chan: Mystery of the Puzzle Demon King">English translation patch for the 3DO puzzle game "Crayon Shin-chan: Puzzle Daimaou no Nazo" (クレヨンしんちゃん パズル大魔王の謎).

Download [Crayon Shin-chan - Mystery of the Puzzle Demon King (T-En v1.0) \[3DO\].zip](https://github.com/DerekPascarella/CrayonShinchan-EnglishPatch3DO/releases/download/1.0/Crayon.Shin-chan.-.Mystery.of.the.Puzzle.Demon.King.T-En.v1.0.3DO.zip) for use with [Delta Patcher](https://www.romhacking.net/utilities/704/) (or equivalent tools).

Included are patches for both the BIN and ISO versions of the disc. See the [Patching Instructions](#patching-instructions) section below for details.

## Table of Contents

1. [Patching Instructions](#patching-instructions)
2. [Credits](#credits)
3. [Release Changelog](#release-changelog)
4. [Reporting Bugs and Typos](#reporting-bugs-and-typos)
5. [What's Changed](#whats-changed)
6. [About the Game](#about-the-game)
7. [How to Play](#how-to-play)
8. [Special Moves](#special-moves)
9. [Action Cards](#action-cards)
10. [Cheat Mode](#cheat-mode)
11. [Patch Build Kit](#patch-build-kit)

## Patching Instructions

<img align="right" width="250" src="https://i.imgur.com/r4b04e7.png" alt="Delta Patcher">The XDelta patch files shipped with this release can be used with any number of Delta utilities, such as [Delta Patcher](https://www.romhacking.net/utilities/704/).

Note that only one of the two patches is needed.

- **BIN Format (Redump)**  
  Those with the [Redump disc image](http://redump.org/disc/39249/) should use the patch labeled `[BIN]`.
- **ISO Format (TOSEC)**  
  Those with the [TOSEC disc image](https://data.spludlow.co.uk/tosec/tosec-iso/3DO%203DO%20Interactive%20Multiplayer%20-%20Games/Crayon%20Shin-chan%20-%20Puzzle%20Daimaou%20no%20Nazo%20%281995%29%28Bandai%29%28JP%29) should use the patch labeled `[ISO]`.

Before proceeding, ensure that the MD5 checksum of the original disc image matches the one listed below.

| Disc Image | Original MD5 | Patched MD5 |
|---|---|---|
| BIN | `E9169AAB7615DFF717A9850BC67A2C3F` | `9119AD7A1DF91D3F370C72708CE6EC77` |
| ISO | `9497A20210E9D15AF3D50769C960A562` | `ECA3A9EB876AA0BB6F6A22CD22D0AEA1` |

1. Extract the [release ZIP](https://github.com/DerekPascarella/CrayonShinchan-EnglishPatch3DO/releases/download/1.0/Crayon.Shin-chan.-.Mystery.of.the.Puzzle.Demon.King.T-En.v1.0.3DO.zip) to a folder of your choosing.
2. Make a copy of the original disc image, along with its accompanying CUE file, if present.
3. Launch Delta Patcher, click the settings icon (appears as a gear), enable **Checksum validation**, and disable **Backup original file**.
4. Click the "Original file" browse icon and select your copy of the BIN or ISO file.
5. Click the "XDelta patch" browse icon and select either `Crayon Shin-chan - Mystery of the Puzzle Demon King (T-En v1.0) [BIN].xdelta` or `Crayon Shin-chan - Mystery of the Puzzle Demon King (T-En v1.0) [ISO].xdelta`, depending on the format of the disc image selected above.
6. Click "Apply patch" to overwrite the selected file with the English-patched version.
7. Verify the MD5 checksum of the patched disc image against the table above.

Leave the CUE file as-is, provided the filename of the disc image hasn't been changed.

## Credits

- **Programming**
  - Derek Pascarella (ateam)
- **Graphics Editing**
  - Derek Pascarella (ateam)
- **Translation**
  - Walnut

## Release Changelog

- **Version 1.0 (2026-12-22)**
  - Initial release.

## Reporting Bugs and Typos

Should a player encounter a bug or typo, it's kindly requested that they [submit a new issue](https://github.com/DerekPascarella/CrayonShinchan-EnglishPatch3DO/issues/new) to this project page, including as much detailed information as possible.

## What's Changed

<img align="right" width="267" height="200" src="screenshots/mom_kitchen.png" alt="Shin-chan asks his mom about his Kantam Robo">

Below is a high-level list of changes implemented for this English translation patch.

- All of the game's spoken dialogue now has English subtitles, covering the story scenes, the title call, the menus, the match calls, every character's shouts, and the ending.
- Mouth movement in the story scenes has been re-timed to match the spoken dialogue. In the original game, characters' mouths often started moving well after a line had begun, kept flapping through pauses, or moved while someone else was talking.
- All graphics have been translated into English, including the menus, the effects panel, the match banners, the story title cards, the location plates on the story map, the continue and game over screens, and the staff roll.
- A brand-new logo has been drawn for the title screen and the story map, modeled after the original Japanese logo.
- Signs and storefronts in the story backgrounds have been translated (e.g., "BUTCHER", "ACTION BURGER", "KASUKABE", "PARK").
- Localized character names and terms follow the official English dub of the anime (e.g., "Action Kamen", "Kasukabe Defense Group").
- A brand-new Cheat Mode has been added (see the [Cheat Mode](#cheat-mode) section).

## About the Game

<table>
 <tr>
  <td><b>Original Title</b></td>
  <td>Crayon Shin-chan: Puzzle Daimaou no Nazo (クレヨンしんちゃん パズル大魔王の謎)</td>
 </tr>
 <tr>
  <td><b>Localized Title</b></td>
  <td>Crayon Shin-chan: Mystery of the Puzzle Demon King</td>
 </tr>
 <tr>
  <td><b>Developer</b></td>
  <td><a href="https://en.wikipedia.org/wiki/Tose_(company)">Tose</a></td>
 </tr>
 <tr>
  <td><b>Publisher</b></td>
  <td><a href="https://en.wikipedia.org/wiki/Bandai">Bandai</a></td>
 </tr>
 <tr>
  <td><b>Release Date</b></td>
  <td>1995-03-10</td>
 </tr>
 <tr>
  <td><b>Supported Peripherals</b></td>
  <td>3DO Control Pad</td>
 </tr>
</table>

<img align="right" width="267" height="200" src="screenshots/title.png" alt="Title screen">"Crayon Shin-chan: Mystery of the Puzzle Demon King" (クレヨンしんちゃん パズル大魔王の謎) is a puzzle game developed by Tose and published by Bandai. It was released for the 3DO in Japan on March 10th, 1995, and was never localized for any other region.

Based on Yoshito Usui's manga and anime series "Crayon Shin-chan", the game pits five-year-old Shinnosuke Nohara against his family, his friends, and his kindergarten teachers in head-to-head falling block puzzle matches. Every character is voiced by the cast of the TV anime.

<img align="left" width="267" height="200" src="screenshots/masao_butcher.png" alt="Masao outside the butcher shop">One afternoon, Shin-chan goes to play with his toys and finds that his beloved Kantam Robo is gone. Nobody at home has seen it, so he sets out across Kasukabe to look for it. Before long, it turns out that a weird man has been handing pieces of it to Shin-chan's friends, with orders not to give them back. None of them will part with theirs unless Shin-chan can beat them at puzzles.

Story Mode sends Shin-chan up against nine opponents in turn, from his dad and mom to Shiro, his friends Masao, Kazama, and Nene, his teachers Ms. Yoshinaga and Ms. Matsuzaka, and finally the Puzzle Demon King. Each match is set up and wrapped up by a fully voiced scene.

Battle Mode offers matches against the COM or a second player, with settings for the COM's strength, the number of block types in play, and a handicap for each side.

## How to Play

<img align="right" width="267" src="images/how_to_play.png" alt="A match against Ms. Matsuzaka, and the title menu">Blocks fall into each player's field in pieces that start out as pairs and grow longer as a match goes on. Lining up four or more blocks of the same kind, either vertically or horizontally, makes them disappear, as does arranging four of them in a 2x2 square. Two matching blocks side by side stick together into one bigger block. The first player whose field fills to the top loses.

<table>
 <tr>
  <td><b>Button</b></td>
  <td><b>Action</b></td>
 </tr>
 <tr>
  <td>Left / Right</td>
  <td>Move the falling piece</td>
 </tr>
 <tr>
  <td>Down</td>
  <td>Drop the piece faster</td>
 </tr>
 <tr>
  <td>A button / B button</td>
  <td>Rotate the piece</td>
 </tr>
 <tr>
  <td>C button</td>
  <td>Swap the order of the piece's blocks</td>
 </tr>
 <tr>
  <td>X button</td>
  <td>Play an Action Card</td>
 </tr>
 <tr>
  <td>P button</td>
  <td>Pause</td>
 </tr>
</table>

The title menu has two options that apply to both modes. "Block Type" chooses between candies and the character blocks, where each character has their own set of six. "Wide TV" is meant for widescreen TVs set to zoom, and squeezes the picture so that nothing is cut off at the top or bottom of the screen.

In Battle Mode, "Block Types" sets how many kinds of blocks are in play, from three to six. In Story Mode, the number goes up as Shin-chan wins, until all six are in play.

## Special Moves

<img align="right" width="267" height="200" src="screenshots/effects_panel.png" alt="The effects panel before a match">Clearing blocks with a 2x2 square puts a Magic Block, marked with a "?", into the next piece. A Magic Block can stand in for any kind of block, and clearing one sets off a special move. Which move it is depends on the kind of block it was cleared with.

The effects panel shown before each match lists the move tied to each kind of block. Press any button to start the match.

- **Triple Clear**  
  Clears the bottom three rows of the player's own field.
- <img align="right" width="267" height="200" src="screenshots/gift.png" alt="Ms. Matsuzaka sends a gift">**Nuisance Blocks**  
  Drops nuisance blocks into the opponent's field.
- **Gift**  
  Sends a "gift" over to the opponent.
- **Panic**  
  Makes the opponent's blocks spin or turn see-through.
- **Mega Clear**  
  Clears away a large number of blocks from the player's own field.
- **Fever Chance**  
  For a short while, the player's pieces all come in one kind of block.

Lining up nine blocks of the same kind in a 3x3 square forms a giant block and starts a Fever. While the giant block is on the field, any blocks dropped into it are sent to the opponent's field as nuisance blocks.

Each character also has a super special move of their own, such as Hiroshi's beer shower or Misae's noogie attack.

## Action Cards

<img align="right" width="267" height="200" src="screenshots/action_chance.png" alt="Action Chance">Each player has a limited number of Action Cards, shown beside their field. Pressing the X button plays one, and Action Kamen appears in a picture split into three strips, each spinning on its own. The A, B, and C buttons stop the top, middle, and bottom strips, respectively.

Note that a strip doesn't stop right away. It slows down first, so the button needs to be pressed a little before the picture lines up.

How many strips end up lined up decides what Action Kamen does.

<table>
 <tr>
  <td><b>Strips Lined Up</b></td>
  <td><b>Result</b></td>
 </tr>
 <tr>
  <td>One</td>
  <td>Action Punch: knocks the bottom rows out of the player's own field</td>
 </tr>
 <tr>
  <td>Two</td>
  <td>Action Rolling Thunder: buries the opponent's field in nuisance blocks</td>
 </tr>
 <tr>
  <td>Three</td>
  <td>Action Change: the two players trade fields</td>
 </tr>
</table>

If none of the strips line up, nothing happens.

## Cheat Mode

<img align="right" width="267" height="200" src="screenshots/cheat_mode.png" alt="Cheat Mode counting down in a match against Ms. Yoshinaga">A brand-new Cheat Mode has been implemented for this English translation patch to aid players who are interested in experiencing every outcome of the story regardless of their puzzle skill level.

To take advantage of this new feature, a player can use one of the button combinations listed below during a Story Mode match. A message appears above Shin-chan's field to confirm the choice, then counts down from three before the match ends with that result.

<table>
 <tr>
  <td><b>Button Combination</b></td>
  <td><b>Result</b></td>
 </tr>
 <tr>
  <td>Hold A + B + C, then press Up</td>
  <td>Win the current match</td>
 </tr>
 <tr>
  <td>Hold A + B + C, then press Down</td>
  <td>Lose the current match</td>
 </tr>
 <tr>
  <td>Hold A + B + C, then press Left</td>
  <td>Cancel</td>
 </tr>
</table>

Entering a different combination during the countdown replaces the previous one and starts the countdown over. The countdown stops while the game is paused, and if an Action Card is being played when it runs out, the match ends as soon as the card is finished.

Note that Cheat Mode only lasts for the current match, and thus must be triggered again in each new one. It isn't available in Battle Mode.

## Patch Build Kit

For those interested in seeing how this patch was made, or in translating "Crayon Shin-chan: Mystery of the Puzzle Demon King" into another language, a patch build kit is included in the [tools](tools) folder.

The kit requires the original Japanese 3DO disc image in ISO format and a copy of it with this patch applied. It extracts the English subtitles and graphics from the patched ISO, then rebuilds the game from the Japanese original, applying the various assembly hacks in the process.

The kit runs under Windows and requires Strawberry Perl, along with the Imager module. For complete instructions, see [README.txt](tools/README.txt).
