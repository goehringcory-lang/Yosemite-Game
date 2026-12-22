# Ideas

Things that came up while hunting bugs and were left alone, because they are
new work or a design choice.

- **Keep the woods' last layouts.** The biggest hitch left in Yosemite Village
  is laying out the woods past the map edges again each time a neighbouring area
  comes or goes. Keeping the last two layouts and swapping them back would stop
  it (`seam_backdrop.gd`, `cover()`).
- **Forage by elevation.** Give each wild food a lowest and highest elevation,
  as the trees have, once the facts in AUDIT.md are checked.
- **Slackline medals.** Gold is 5,000 / 5,800 / 6,000 on lines of very different
  length, and a steady player who does poses gets it nearly every time.
- **A medal for each length** of your own slackline, which shares one best score.
- **Check every sheet's frames.** A test that each animation sheet's frames line
  up would have caught the jittering flags.
- **Check saves key by key everywhere.** Each part of the game could say what
  type each thing it saves is, and one check could cover them all.
