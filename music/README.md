# Music

Put pieces here as `.ogg`, `.mp3` or `.wav` and open the project in Godot once, which imports them. No code changes.
The start of the file name says when a piece plays:

| Name | Plays | If missing |
|---|---|---|
| `title...` | Start screen, again after 3 to 5 seconds | calm |
| `calm...` | Digging and building. A pause of 6 to 20 seconds follows each piece. After a raid the piece goes on where it was | silence |
| `raid...` | While elves are on the path, over and over | calm |
| `victory...` | After the last assault, behind the fanfare | calm |
| `defeat...` | When the keep has fallen | calm |

Several pieces of a kind are welcome, for example `calm.ogg`, `calm_2.ogg`, `calm_night.ogg`: the game picks one at random, never the same twice in a row. Pieces fade into each other within 2.5 seconds. All pieces should be equally loud (the present ones have about -14 LUFS); `LEVEL` in `src/music.gd` then plays the calm ones more softly.

`title.mp3`, `calm.mp3` and `raid.mp3` are made with a music AI, which Steam wants to be told.

The signals of the game (horns, fanfare, defeat) stand in D, so pieces in D or a related key fit best.
