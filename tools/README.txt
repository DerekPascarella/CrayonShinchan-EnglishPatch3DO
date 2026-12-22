Crayon Shin-chan: Mystery of the Puzzle Demon King (3DO) - Patch Build Kit
==========================================================================

For those interested in seeing how the patch build process works, or in
modifying this patch for their own language, this is a portable kit
with all of the tooling used to build the English v1.0 patch.

The kit doesn't include the game's text or graphics. Those are pulled
from a patched copy of the game when you run _01_extract_sources.bat.
Every build step then starts from the original Japanese files, so the
subtitles, the graphics and all of the code patches are really applied,
not copied.

Requirements
------------
Windows and Strawberry Perl, along with the Imager module, plus about
1.5 GB of free space in addition to the two ISOs. 3dt and 3it are
included in the tools folder.

Before you start
----------------
Make a folder named discs beside these BAT files and put two ISOs in it:

1. The TOSEC Japanese 3DO dump:
    - Crayon Shin-chan - Puzzle Daimaou no Nazo (1995)(Bandai)(JP).iso

2. The same ISO with the English v1.0 patch applied (the [ISO] XDelta
   patch from the release ZIP).

Filenames don't matter. The expected SHA-256 hashes are listed in
custom_tools\misc\discs.json.

Building the game
-----------------
Run the BAT files in order.

_01_extract_sources.bat   Unpacks both ISOs and pulls the English
                          subtitles and graphics from the patched one.
_02_build_text.bat        Starts over from the Japanese files and builds
                          the subtitles.
_03_build_graphics.bat    Inserts the English graphics.
_04_patch_executable.bat  Applies the code patches to launchme.
_05_build_iso.bat         Packs and verifies the ISO in the build folder.

An unedited build matches the English-patched ISO, and _05 says so when
it's done. 3dt warns about development signatures on five system files
from the Japanese disc. The image still passes verification.

After any change, run _02 to _05 in order.

Running _01 again unpacks both ISOs again, but it leaves the files in
custom_tools alone so your edits are kept. If you want the patch's
version of a file back, delete it and run _01 again.

The files _01 recovers can differ slightly from the ones the patch was
built from. The Japanese lines and notes used during translation aren't
on the disc, cue times come back rounded to the nearest 1/60th of a
second, and a clip found in two sound banks lists both of them. They
still build the same disc.

Where things are
----------------
custom_tools\text       Subtitle sources, the font and subtitle_insert.pl.
custom_tools\graphics   Graphics sources and graphics_insert.pl.
custom_tools\asm        Code patch sources (.asm) and asm_patch.pl, which
                        applies the assembled bytes.
custom_tools\lib        Shared modules for SUBF containers, cels and IMAG
                        images.
custom_tools\misc       build.pl (run by every BAT file), the extraction
                        scripts used by _01, iso_build.pl, discs.json, and
                        layout.json, the original disc's file layout.
                        Files that outgrow their place on the disc are
                        moved to free space near the end of it.

Subtitles
---------
The game has no text for its voices, so the patch draws its own
subtitles. Keep both text files in UTF-8.

text\subtitles.txt covers voice clips in the sound banks (menus, match
calls and character shouts). Each @BLOCK names a clip and the bank it's
in, followed by one EN line. The line stays on screen a little longer
than the clip plays (longer still if it takes a while to read), or for
"hold=" seconds if that's added to the @BLOCK line.

text\bgm_subtitles.txt covers the story scenes, the title call and the
ending, whose dialogue is streamed with the music. Each @TRACK is a BGM
stream, and each @CUE gives the start and end time in seconds, followed
by one EN line.

A line longer than 256 pixels is split onto two rows at the space that
balances them best. "\n" forces the split instead.

The font is Ark Pixel 12px (text\font), so any character it has can be
used.

During a match, a character's own lines are drawn above that player's
field, and the shared match calls above the middle. The call that opens
a match is in Shin-chan's voice, so it is drawn above his field when he
is playing (and above the middle when he isn't, or when both players are
him). These lines have to fit on one row. The positions and the name of
that clip are near the top of text\subtitle_insert.pl, as are the Cheat
Mode messages shown above Shin-chan's field during a Story Mode match.

Mouth movement
--------------
The patch makes the characters' mouths in the story scenes follow the
voices. text\lip_sync.txt holds the data for it and comes with the kit,
since it contains none of the game's text or graphics.

Each @POSE line names an animation whose frames differ only in the
mouth, the character it belongs to, how many frames it has, the frame
shown while that character is silent, the frames replaced by it, and the
frames played in turn while the character speaks. Each @VOICE line under
a @TRACK gives a stretch of speech in seconds and who is speaking.

Graphics
--------
Each folder under custom_tools\graphics is named after a .grf container
on the disc, and each PNG is named <member>_<frame>_<name>.png. IMAG
holds full-screen images and CEL holds loose cel files.

A PNG can only use colors the 3DO can store (5 bits per channel), and in
a coded cel only colors from its palette. graphics_insert.pl says which
pixel is wrong if a PNG breaks either rule. To change a palette entry,
put a .plut file beside the PNG with one "<entry> <RRGGBB>" line per
entry, as the title screen logo does. A PNG of a different size replaces
a single-frame cel with a new one.

graphics\END\new_members.txt adds the English translation card to the
staff roll as a new member of END.grf, copied from member 27.

Code patches
------------
The .asm files are the source of every code change, written for the GNU
assembler (ARM60, big-endian ARMv3). asm_patch.pl holds the assembled
bytes and checks that launchme has the original bytes at each address
before writing, so no assembler is needed to build the game. To change
the code, assemble the edited file with arm-none-eabi-as -EB
-march=armv3, link it at the address listed for it in asm_patch.pl, and
replace that entry's bytes.

lip_sync.asm is the exception. It is position independent and is stored
in the Subtitles file rather than in launchme, so its bytes are in
text\subtitle_insert.pl ($lip_code). Link it at address 0.

Credits
-------
Subtitles use Ark Pixel Font by TakWolf, licensed under the SIL Open
Font License 1.1 (text\font\OFL.txt).

3dt and 3it are by trapexit, licensed under the ISC License (tools).
