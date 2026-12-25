# Ideas

Things that came up while hunting bugs and were left alone, because they are
new work or a design choice.

- **String lights ahead.** The first walk into Curry Village each session paints
  the glow of its string lights in one frame, about 40 ms (`string_lights.gd`,
  `glow_for()`). The bulbs are 2x2 blocks, so painting it block by block would
  be about 20 times less work for the same picture.
- **Forage by elevation.** Give each wild food a lowest and highest elevation,
  as the trees have, once the facts in AUDIT.md are checked.
- **Slackline medals.** Gold is 5,000 / 5,800 / 6,000 on lines of very different
  length, and a steady player who does poses gets it nearly every time.
- **A medal for each length** of your own slackline, which shares one best score.
- **Check every sheet's frames.** A test that each animation sheet's frames line
  up would have caught the jittering flags.
- **Check saves key by key everywhere.** Each part of the game could say what
  type each thing it saves is, and one check could cover them all.
