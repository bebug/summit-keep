# Music

Put pieces here as `.ogg`, `.mp3` or `.wav` and open the project in Godot once, which imports them. No code changes.
The start of the file name says when a piece plays:

| Name | Plays | If missing |
|---|---|---|
| `title...` | Start screen | calm |
| `calm...` | Digging and building. A pause of 6 to 20 seconds follows each piece | silence |
| `raid...` | While elves are on the path, over and over | calm |
| `victory...` | After the last assault, behind the fanfare | calm |
| `defeat...` | When the keep has fallen | calm |

Several pieces of a kind are welcome, for example `calm.ogg`, `calm_2.ogg`, `calm_night.ogg`: the game picks one at random, never the same twice in a row. Pieces fade into each other within 2.5 seconds. The signals of the game (horns, fanfare, defeat) stand in D, so pieces in D or a related key fit best.
