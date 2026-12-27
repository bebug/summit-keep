# Repainting dwarves and forge with a picture AI

`python tools/ai_sheet.py export` paints the templates into `art/ai/templates/`.

1. Use an AI that edits a picture you upload (image to image). Upload the template **and** `style.png`, and paste the prompt.
2. Ask for the same proportions as the template: 3:2, e.g. 1536 x 1024. A larger 3:2 size is welcome.
3. Save each result **as PNG** under the name of its template into `art/ai/results/`.
4. Run `python tools/ai_sheet.py import`. It cuts out the figures, puts them back into place and size, and says which ones to look at.
5. Open the project in Godot once, so that it reads the new pictures. `python tools/make_art.py --force sprites/dwarf/body sprites/forge` brings the old ones back.

Start with `dwarf_walk.png` and `forge.png`. What is missing keeps its present picture.
Do the four dwarf sheets in one conversation, and upload the finished first sheet with the next one: that keeps him the same person.

## forge.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light, cool violet shadows, no outlines.
> Subject: cosy dwarf smithy in a hollow in the rock, seen straight from the side. Masonry hearth with hood and glowing coals on the left, bellows, anvil on a tree stump, tool rack, water barrel.
> Keep exactly: picture size, the arched outline of the room, its position, the level floor, and the place of every object. Light comes from the hearth and from the upper left.
> No flames above the coals and no smoke, the game adds them. No stone frame around the arch, no figures, no text.
> Everything outside the arch stays one flat colour, pure magenta #FF00FF, without shadow or gradient.

## dwarf_walk.png, dwarf_swing.png, dwarf_other.png, dwarf_work.png

> Repaint the first picture as a finished animation sheet for a game. Use the second picture only as reference for style: thick oil paint, visible brush strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: the same sturdy, good-natured dwarf eight times, in 4 columns and 2 rows. Big nose, bushy brows, long flowing beard, broad coat, leather belt with brass buckle, heavy boots.
> Keep exactly: picture size, the grid, and in every cell the pose, size and position of the figure, its hands and its feet. All eight are the same person with the same proportions, colours and light; only the pose differs.
> Colours the game needs: the coat is plain blue #2F6FE0 with its light and shadow, hair and beard are white to light grey, boots and belt are brown. Nothing else is blue.
> The head is bare and the hands are empty but closed as if they held a handle. The game adds helmet and tool. Do not draw them.
> The background is one flat colour, pure magenta #FF00FF, without shadow, floor, grid lines or text.

## If something goes wrong

- **Figures drift or change size:** no problem up to about half or double the size, the import corrects it. Each figure has to stay inside its own cell.
- **A figure looks different from the others:** ask for this one cell again, or paste it from another result.
- **Coat keeps its blue in the game:** the blue was too pale or too violet. Ask for "plain saturated blue".
- **"look at this one":** the pose differs a lot from the template, so helmet or tool will not fit there.
