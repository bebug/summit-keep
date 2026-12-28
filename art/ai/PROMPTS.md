# Repainting the game with a picture AI

`python tools/ai_sheet.py export` paints 78 templates into `art/ai/templates/`, each with its prompt beside it as a text file. They cover every picture of the game. The folder is not in git, the command makes it again at any time. With names behind it only those are done, for example `export forge scout`.

1. Use an AI that edits a picture you upload (image to image). Upload the template **and** `style.png`, and paste the prompt.
2. Ask for the same proportions as the template: 3:2 for most, 2:3 for the keep, square for rock and sky. Larger is welcome.
3. Save each result **as PNG** under the name of its template into `art/ai/results/`.
4. Run `python tools/ai_sheet.py import`, or `import forge` for one of them. It cuts out the pictures, puts them back into place and size, and says which ones to look at.
5. Open the project in Godot once, so that it reads the new pictures.

What is missing keeps its present picture, so you can go on one by one. `python tools/make_art.py --force sprites/forge` brings an old picture back.

## Order

The prompts below stand in the order in which it pays most: dwarves and rooms are what you see all the time, icons and boards change least.

- **One style for all:** as soon as a result pleases you, upload it instead of `style.png`.
- **One person on several sheets:** do the sheets of a dwarf or an elf in one conversation, and upload the finished first sheet with the next one. The same goes for the four pictures of the keep.
- **Not every AI manages all of it.** Single rooms, keep and rock are easy. Sheets with eight poses are hard: try `dwarf_walk` before you plan with it.

## If something goes wrong

- **Pictures drift or change size:** no problem up to about half or double the size, the import corrects it. Each one has to stay inside its own cell.
- **"the background is not one flat colour":** the AI painted scenery around it. Ask for plain magenta. For rooms the import helps itself and takes only what lies inside the old outline.
- **The background became a painted wine red:** fine for rooms and keep, the import cuts it out. This also works if you gave the AI the picture of the game instead of the template, as long as the result has its proportions.
- **It cuts away too much or too little there:** a file `<name>.json` beside the result helps, with polygons in pixels of the result: `{"clear": [[[x, y], [x, y], [x, y]]]}` takes away, `keep` protects, `loose` counts everything reddish or violet as background, `shape` keeps only what lies inside. `"fade": [1165, 1222]` lets the picture melt into the ground between two rows, `"edge": "new"` uses the outline of the AI instead of the old one.
- **A room was painted with a stone arch around it:** put a file like `forge.json` beside the result, with the opening in pixels of the result: `{"left": 150, "right": 1390, "top": 120, "spring": 520}`. `spring` is the height at which the straight sides begin to bend.
- **"other proportions" or "look at this one":** the shape differs a lot from the template, so hat, tool or spear may not fit there.
- **Coat keeps its blue in the game:** the blue was too pale or too violet. Ask for "plain saturated blue".
- **Arches, foundations and rubble look grey:** that is right, the game gives them the colour of the rock.
- **"the edges did not fit together":** the import blends them. If you see the seam, ask for "a seamless tile".

<!-- made by ai_sheet.py -->

# Dwarves

## dwarf_walk.png

> Repaint the first picture as a finished animation sheet for a game. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: the same sturdy, good-natured dwarf eight times, in 4 columns and 2 rows, walking. Big nose, bushy brows, long flowing beard, broad coat, leather belt with brass buckle, heavy boots.
> Keep exactly: picture size, the grid, and in every cell the pose, size and position of the figure, its hands and its feet. All eight are the same person with the same proportions, colours and light; only the pose differs.
> Colours the game needs: the coat is plain blue #2F6FE0 with its light and shadow, hair and beard are white to light grey, boots and belt are brown. Nothing else is blue.
> The head is bare and the hands are empty but closed as if they held a handle. The game adds hat and tool. Do not draw them.
> The background is one flat colour, pure magenta #FF00FF, without shadow, floor, grid lines or text.
> Format 1536 x 1024.

## dwarf_swing.png

> Repaint the first picture as a finished animation sheet for a game. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: the same sturdy, good-natured dwarf eight times, in 4 columns and 2 rows, swinging a tool from above. Big nose, bushy brows, long flowing beard, broad coat, leather belt with brass buckle, heavy boots.
> Keep exactly: picture size, the grid, and in every cell the pose, size and position of the figure, its hands and its feet. All eight are the same person with the same proportions, colours and light; only the pose differs.
> Colours the game needs: the coat is plain blue #2F6FE0 with its light and shadow, hair and beard are white to light grey, boots and belt are brown. Nothing else is blue.
> The head is bare and the hands are empty but closed as if they held a handle. The game adds hat and tool. Do not draw them.
> The background is one flat colour, pure magenta #FF00FF, without shadow, floor, grid lines or text.
> Format 1536 x 1024.

## dwarf_other.png

> Repaint the first picture as a finished animation sheet for a game. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: the same sturdy, good-natured dwarf eight times, in 4 columns and 2 rows: four times standing, four times climbing. Big nose, bushy brows, long flowing beard, broad coat, leather belt with brass buckle, heavy boots.
> Keep exactly: picture size, the grid, and in every cell the pose, size and position of the figure, its hands and its feet. All eight are the same person with the same proportions, colours and light; only the pose differs.
> Colours the game needs: the coat is plain blue #2F6FE0 with its light and shadow, hair and beard are white to light grey, boots and belt are brown. Nothing else is blue.
> The head is bare and the hands are empty but closed as if they held a handle. The game adds hat and tool. Do not draw them.
> The background is one flat colour, pure magenta #FF00FF, without shadow, floor, grid lines or text.
> Format 1536 x 1024.

## dwarf_work.png

> Repaint the first picture as a finished animation sheet for a game. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: the same sturdy, good-natured dwarf eight times, in 4 columns and 2 rows: four times working in front of him, four times drinking. Big nose, bushy brows, long flowing beard, broad coat, leather belt with brass buckle, heavy boots.
> Keep exactly: picture size, the grid, and in every cell the pose, size and position of the figure, its hands and its feet. All eight are the same person with the same proportions, colours and light; only the pose differs.
> Colours the game needs: the coat is plain blue #2F6FE0 with its light and shadow, hair and beard are white to light grey, boots and belt are brown. Nothing else is blue.
> The head is bare and the hands are empty but closed as if they held a handle. The game adds hat and tool. Do not draw them.
> The background is one flat colour, pure magenta #FF00FF, without shadow, floor, grid lines or text.
> Format 1536 x 1024.

## hats_1.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: nine hats of dwarves, one for each profession, seen from the side, front to the right.
> The 9 pictures in 3 columns and 3 rows, row by row: 1. miner's helmet with a brass band and lamp. Its metal is **plain light grey**; 2. yellow helmet with a candle on it; 3. pale linen cap with a tail at the neck; 4. broad straw hat with a red band; 5. green woodcutter's hat with a red feather; 6. floppy brown cap with a yellow pencil; 7. folded white paper hat; 8. leather cap with orange goggles and a neck flap; 9. green cap with pale goggles and a neck flap.
> Keep exactly: picture size, the grid, position, size and outline of every picture in its cell, and the direction it faces.
> Only the hats, no heads and no faces: each one is put on the head of a dwarf who looks to the right. Keep their width and their lower edge exactly, or they will not fit.
> Everything around them stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## hats_2.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: nine hats of dwarves, one for each profession, seen from the side, front to the right.
> The 9 pictures in 3 columns and 3 rows, row by row: 1. brown cap with a bobble and a red headband knotted at the back; 2. blue cap with a brass gear; 3. steel helmet with brass rim and red crest; 4. black hood that falls over the neck; 5. singed purple top hat with a yellow band; 6. tall white chef's hat; 7. green hat with a yellow hop cone; 8. dark cap with neck flap and a blue face shield pushed up; 9. hammered copper hat with a green feather.
> Keep exactly: picture size, the grid, position, size and outline of every picture in its cell, and the direction it faces.
> Only the hats, no heads and no faces: each one is put on the head of a dwarf who looks to the right. Keep their width and their lower edge exactly, or they will not fit.
> Everything around them stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## tools.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: twelve tools.
> The 12 pictures in 4 columns and 3 rows, row by row: 1. pick of rough stone, tied to the handle; 2. pick of dark iron; 3. pick of bright blue steel; 4. pick of glowing blue crystal; 5. smith's hammer; 6. woodcutter's axe; 7. hoe; 8. hand saw; 9. long smith's tongs; 10. wrench; 11. ladle; 12. wooden beer mug with foam.
> Keep exactly: picture size, the grid, position, size and outline of every picture in its cell, and the direction it faces.
> Every tool stands upright and keeps its length and the place of its handle, the dwarf holds it there.
> Everything around them stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.


# Rooms

## forge.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: cosy dwarf smithy. Masonry hearth with hood and glowing coals on the left, bellows, anvil on a tree stump, tool rack, water barrel. No flames above the coals, in a hollow in the rock, seen straight from the side.
> Keep exactly: picture size, position, size and outline of the subject, and the direction it faces.
> Keep the outline of the room exactly. No stone frame around it: the game adds one. No figures.
> Everything around it stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## smelter.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: iron smelter: a low vaulted furnace mouth with a chimney of masonry on top, a bed of dark coals inside, a small stack of iron bars outside on the right. The fire is out, in a hollow in the rock, seen straight from the side.
> Keep exactly: picture size, position, size and outline of the subject, and the direction it faces.
> Keep the outline of the room exactly. No stone frame around it: the game adds one. No figures.
> Everything around it stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## copper_smelter.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: copper smelter: a round furnace with a riveted copper hood and a copper chimney, dark coals inside, green copper ore on the left and copper bars on the right. The fire is out, in a hollow in the rock, seen straight from the side.
> Keep exactly: picture size, position, size and outline of the subject, and the direction it faces.
> Keep the outline of the room exactly. No stone frame around it: the game adds one. No figures.
> Everything around it stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## steelworks.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: steelworks: a tall red brick furnace with iron bands on the left, a casting trough with glowing steel, chains and hooks from the ceiling, blue-grey steel bars, in a hollow in the rock, seen straight from the side.
> Keep exactly: picture size, position, size and outline of the subject, and the direction it faces.
> Keep the outline of the room exactly. No stone frame around it: the game adds one. No figures.
> Everything around it stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## coppersmith.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: coppersmith's workshop: copper coils and discs on the wall, bent pipes, a workbench with a half-rolled pipe, a stack of copper pipes, in a hollow in the rock, seen straight from the side.
> Keep exactly: picture size, position, size and outline of the subject, and the direction it faces.
> Keep the outline of the room exactly. No stone frame around it: the game adds one. No figures.
> Everything around it stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## sawmill.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: sawmill: a bench with a big round saw blade and a log on it, a pile of cut logs with pale ends, in a hollow in the rock, seen straight from the side.
> Keep exactly: picture size, position, size and outline of the subject, and the direction it faces.
> Keep the outline of the room exactly. No stone frame around it: the game adds one. No figures.
> Everything around it stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## stonecutter.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: stonecutter's workshop: a rough boulder with a chisel stuck in it, hammers on a rack, neat stacks of squared pale blocks, in a hollow in the rock, seen straight from the side.
> Keep exactly: picture size, position, size and outline of the subject, and the direction it faces.
> Keep the outline of the room exactly. No stone frame around it: the game adds one. No figures.
> Everything around it stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## workshop.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: mechanic's workshop: brass and steel gear wheels on the wall, a workbench with vice and tools, a small drawer, in a hollow in the rock, seen straight from the side.
> Keep exactly: picture size, position, size and outline of the subject, and the direction it faces.
> Keep the outline of the room exactly. No stone frame around it: the game adds one. No figures.
> Everything around it stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## quarry.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: small quarry: steps of pale grey rock with wedges driven in, a wooden pallet with broken stone, in a hollow in the rock, seen straight from the side.
> Keep exactly: picture size, position, size and outline of the subject, and the direction it faces.
> Keep the outline of the room exactly. No stone frame around it: the game adds one. No figures.
> Everything around it stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## pitch.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: pitch kitchen: a big iron cauldron on chains under a wooden frame, firewood below it, two small barrels. The fire is out, in a hollow in the rock, seen straight from the side.
> Keep exactly: picture size, position, size and outline of the subject, and the direction it faces.
> Keep the outline of the room exactly. No stone frame around it: the game adds one. No figures.
> Everything around it stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## powder.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: powder mill: a millstone with wooden crank, a heap of yellow sulphur, small red powder kegs with a white mark, in a hollow in the rock, seen straight from the side.
> Keep exactly: picture size, position, size and outline of the subject, and the direction it faces.
> Keep the outline of the room exactly. No stone frame around it: the game adds one. No figures.
> Everything around it stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## kitchen.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: kitchen: a stone stove with a big copper pot and a ladle, a string of dried mushrooms, a table with bowls. The fire is out, in a hollow in the rock, seen straight from the side.
> Keep exactly: picture size, position, size and outline of the subject, and the direction it faces.
> Keep the outline of the room exactly. No stone frame around it: the game adds one. No figures.
> Everything around it stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## brewery.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: brewery: a copper still with a bent neck on the left, three big barrels stacked on the right, in a hollow in the rock, seen straight from the side.
> Keep exactly: picture size, position, size and outline of the subject, and the direction it faces.
> Keep the outline of the room exactly. No stone frame around it: the game adds one. No figures.
> Everything around it stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## storage.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: storeroom: a shelf with pumpkins, sacks and a crate, below it wooden crates and a barrel lying on its side, in a hollow in the rock, seen straight from the side.
> Keep exactly: picture size, position, size and outline of the subject, and the direction it faces.
> Keep the outline of the room exactly. No stone frame around it: the game adds one. No figures.
> Everything around it stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## niche.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: empty hollow, only rough rounded rock at the back and a worn floor. Used while a room is being built, in a hollow in the rock, seen straight from the side.
> Keep exactly: picture size, position, size and outline of the subject, and the direction it faces.
> Keep the outline of the room exactly. No stone frame around it: the game adds one. No figures.
> Everything around it stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## farm.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: mushroom farm in a wide hollow of damp blue-green rock: two long wooden beds with dark soil, one above the other. The beds are empty, the game plants the mushrooms.
> Keep exactly: picture size, position, size and outline of the subject, and the direction it faces.
> Keep the outline of the room exactly. No stone frame around it: the game adds one. No figures.
> Everything around it stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## grove.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: tall cave of blue-green rock for giant mushrooms: mossy floor, a chopping block with an axe at the bottom. No mushrooms, the game adds them.
> Keep exactly: picture size, position, size and outline of the subject, and the direction it faces.
> Keep the outline of the room exactly. No stone frame around it: the game adds one. No figures.
> Everything around it stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## house.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: front of a dwarf house: round-arched wooden door in a stone surround, a round lit window with flower box on each side, a stone lintel with carved runes above. Between these parts there is nothing but background.
> Keep exactly: picture size, position, size and outline of the subject, and the direction it faces.
> Keep the free space between door, windows and lintel in the background colour.
> Everything around it stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## mine.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: timber frame of a mine entrance: two posts with rope bindings, a heavy beam on top, rails at the bottom and a cart full of stone on the right. The inside of the frame is empty.
> Keep exactly: picture size, position, size and outline of the subject, and the direction it faces.
> The inside of the frame stays in the background colour, ore shines through there.
> Everything around it stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## frames_1.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: four arches of hewn stones.
> The 4 pictures in 2 columns and 2 rows, row by row: 1. wide arch; 2. small arch of a door; 3. narrow arch; 4. very wide arch.
> Keep exactly: picture size, the grid, position, size and outline of every picture in its cell, and the direction it faces.
> **Everything is plain light grey stone, without any colour of its own**: the game tints it like the rock around it. Keep every outline exactly, also the free space inside the arches.
> Everything around them stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## frames_2.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: an arch, a heap of rubble and two pieces of a foundation, all of hewn stone.
> The 4 pictures in 2 columns and 2 rows, row by row: 1. tall arch; 2. low heap of broken stone, a flat strip; 3. foundation: a level slab on short piers; 4. stepped pier that carries the end of a slab.
> Keep exactly: picture size, the grid, position, size and outline of every picture in its cell, and the direction it faces.
> **Everything is plain light grey stone, without any colour of its own**: the game tints it like the rock around it. Keep every outline exactly, also the free space inside the arches.
> Everything around them stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.


# Keep

## keep.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: a sturdy dwarf keep on a mountain top, seen straight from the front: square tower of blue-grey stone with battlements and round-arched door, one small turret with a red roof on the right, ivy, lit windows.
> Keep exactly: picture size, position, size and outline of the subject, and the direction it faces.
> Walls, door and windows have the same place in all four keep pictures. No flag, the game adds it. The lower edge is level.
> Everything around it stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1024 x 1536.

## keep_2.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: a sturdy dwarf keep on a mountain top, seen straight from the front: square tower of blue-grey stone with battlements and round-arched door, a turret with a red roof on each side, red banners, ivy, lit windows.
> Keep exactly: picture size, position, size and outline of the subject, and the direction it faces.
> Walls, door and windows have the same place in all four keep pictures. No flag, the game adds it. The lower edge is level.
> Everything around it stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1024 x 1536.

## keep_3.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: a sturdy dwarf keep on a mountain top, seen straight from the front: square tower of blue-grey stone with battlements and round-arched door, a golden roof on the tower, red roofs on both turrets, red banners, golden trim, ivy.
> Keep exactly: picture size, position, size and outline of the subject, and the direction it faces.
> Walls, door and windows have the same place in all four keep pictures. No flag, the game adds it. The lower edge is level.
> Everything around it stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1024 x 1536.

## keep_4.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: a sturdy dwarf keep on a mountain top, seen straight from the front: square tower of blue-grey stone with battlements and round-arched door, golden roofs everywhere, red banners, golden trim, ivy, a big blue crystal above the door and small ones at the foot.
> Keep exactly: picture size, position, size and outline of the subject, and the direction it faces.
> Walls, door and windows have the same place in all four keep pictures. No flag, the game adds it. The lower edge is level.
> Everything around it stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1024 x 1536.


# Elves and humans

## scout_walk.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: the same figure eight times, walking: slim wood elf scout in a green coat and cape, small green hat with a red feather, long brown hair, light spear.
> They stand in 4 columns and 2 rows, the empty cells stay empty.
> Keep exactly: picture size, the grid, position, size and outline of every picture in its cell, and the direction it faces.
> All of them are the same person with the same clothes, colours and proportions, facing right; only the pose differs. Feet, hands and weapon keep their place. No ground and no shadow below them.
> Everything around them stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## scout_act.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: the same figure six times, the pictures of one blow in order: slim wood elf scout in a green coat and cape, small green hat with a red feather, long brown hair, light spear.
> They stand in 3 columns and 2 rows, the empty cells stay empty.
> Keep exactly: picture size, the grid, position, size and outline of every picture in its cell, and the direction it faces.
> All of them are the same person with the same clothes, colours and proportions, facing right; only the pose differs. Feet, hands and weapon keep their place. No ground and no shadow below them.
> Everything around them stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## scout_climb.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: the same figure four times, climbing up a wall, hands and feet in turn. The weapon is put away: slim wood elf scout in a green coat and cape, small green hat with a red feather, long brown hair, light spear.
> They stand in 2 columns and 2 rows, the empty cells stay empty.
> Keep exactly: picture size, the grid, position, size and outline of every picture in its cell, and the direction it faces.
> All of them are the same person with the same clothes, colours and proportions, facing right; only the pose differs. Feet, hands and weapon keep their place. No ground and no shadow below them.
> Everything around them stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## warrior_walk.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: the same figure eight times, walking: elf warrior in pale steel armour with an orange crest, green cape, spear and oval green shield with golden rim.
> They stand in 4 columns and 2 rows, the empty cells stay empty.
> Keep exactly: picture size, the grid, position, size and outline of every picture in its cell, and the direction it faces.
> All of them are the same person with the same clothes, colours and proportions, facing right; only the pose differs. Feet, hands and weapon keep their place. No ground and no shadow below them.
> Everything around them stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## warrior_act.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: the same figure six times, the pictures of one blow in order: elf warrior in pale steel armour with an orange crest, green cape, spear and oval green shield with golden rim.
> They stand in 3 columns and 2 rows, the empty cells stay empty.
> Keep exactly: picture size, the grid, position, size and outline of every picture in its cell, and the direction it faces.
> All of them are the same person with the same clothes, colours and proportions, facing right; only the pose differs. Feet, hands and weapon keep their place. No ground and no shadow below them.
> Everything around them stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## warrior_climb.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: the same figure four times, climbing up a wall, hands and feet in turn. The weapon is put away: elf warrior in pale steel armour with an orange crest, green cape, spear and oval green shield with golden rim.
> They stand in 2 columns and 2 rows, the empty cells stay empty.
> Keep exactly: picture size, the grid, position, size and outline of every picture in its cell, and the direction it faces.
> All of them are the same person with the same clothes, colours and proportions, facing right; only the pose differs. Feet, hands and weapon keep their place. No ground and no shadow below them.
> Everything around them stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## druid_walk.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: the same figure eight times, walking: elf druid in a long green hooded robe with small antlers, wooden staff with a glowing green ball.
> They stand in 4 columns and 2 rows, the empty cells stay empty.
> Keep exactly: picture size, the grid, position, size and outline of every picture in its cell, and the direction it faces.
> All of them are the same person with the same clothes, colours and proportions, facing right; only the pose differs. Feet, hands and weapon keep their place. No ground and no shadow below them.
> Everything around them stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## druid_act.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: the same figure six times, the pictures of one blow in order: elf druid in a long green hooded robe with small antlers, wooden staff with a glowing green ball.
> They stand in 3 columns and 2 rows, the empty cells stay empty.
> Keep exactly: picture size, the grid, position, size and outline of every picture in its cell, and the direction it faces.
> All of them are the same person with the same clothes, colours and proportions, facing right; only the pose differs. Feet, hands and weapon keep their place. No ground and no shadow below them.
> Everything around them stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## druid_climb.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: the same figure four times, climbing up a wall, hands and feet in turn. The weapon is put away: elf druid in a long green hooded robe with small antlers, wooden staff with a glowing green ball.
> They stand in 2 columns and 2 rows, the empty cells stay empty.
> Keep exactly: picture size, the grid, position, size and outline of every picture in its cell, and the direction it faces.
> All of them are the same person with the same clothes, colours and proportions, facing right; only the pose differs. Feet, hands and weapon keep their place. No ground and no shadow below them.
> Everything around them stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## dancer_walk.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: the same figure eight times, walking: nimble elf blade dancer in dark red, long black hair, yellow headband, a curved blade in each hand.
> They stand in 4 columns and 2 rows, the empty cells stay empty.
> Keep exactly: picture size, the grid, position, size and outline of every picture in its cell, and the direction it faces.
> All of them are the same person with the same clothes, colours and proportions, facing right; only the pose differs. Feet, hands and weapon keep their place. No ground and no shadow below them.
> Everything around them stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## dancer_act.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: the same figure six times, the pictures of one blow in order: nimble elf blade dancer in dark red, long black hair, yellow headband, a curved blade in each hand.
> They stand in 3 columns and 2 rows, the empty cells stay empty.
> Keep exactly: picture size, the grid, position, size and outline of every picture in its cell, and the direction it faces.
> All of them are the same person with the same clothes, colours and proportions, facing right; only the pose differs. Feet, hands and weapon keep their place. No ground and no shadow below them.
> Everything around them stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## dancer_climb.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: the same figure four times, climbing up a wall, hands and feet in turn. The weapon is put away: nimble elf blade dancer in dark red, long black hair, yellow headband, a curved blade in each hand.
> They stand in 2 columns and 2 rows, the empty cells stay empty.
> Keep exactly: picture size, the grid, position, size and outline of every picture in its cell, and the direction it faces.
> All of them are the same person with the same clothes, colours and proportions, facing right; only the pose differs. Feet, hands and weapon keep their place. No ground and no shadow below them.
> Everything around them stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## ironclad_walk.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: the same figure eight times, walking: heavily armoured elf in blue-grey steel with closed helmet and blue plume, spear and tall blue shield.
> They stand in 4 columns and 2 rows, the empty cells stay empty.
> Keep exactly: picture size, the grid, position, size and outline of every picture in its cell, and the direction it faces.
> All of them are the same person with the same clothes, colours and proportions, facing right; only the pose differs. Feet, hands and weapon keep their place. No ground and no shadow below them.
> Everything around them stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## ironclad_act.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: the same figure six times, the pictures of one blow in order: heavily armoured elf in blue-grey steel with closed helmet and blue plume, spear and tall blue shield.
> They stand in 3 columns and 2 rows, the empty cells stay empty.
> Keep exactly: picture size, the grid, position, size and outline of every picture in its cell, and the direction it faces.
> All of them are the same person with the same clothes, colours and proportions, facing right; only the pose differs. Feet, hands and weapon keep their place. No ground and no shadow below them.
> Everything around them stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## ironclad_climb.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: the same figure four times, climbing up a wall, hands and feet in turn. The weapon is put away: heavily armoured elf in blue-grey steel with closed helmet and blue plume, spear and tall blue shield.
> They stand in 2 columns and 2 rows, the empty cells stay empty.
> Keep exactly: picture size, the grid, position, size and outline of every picture in its cell, and the direction it faces.
> All of them are the same person with the same clothes, colours and proportions, facing right; only the pose differs. Feet, hands and weapon keep their place. No ground and no shadow below them.
> Everything around them stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## captain_walk.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: the same figure eight times, walking: elf captain in golden armour with closed helmet, red plume and red cloak, spear and tall red shield with golden rim.
> They stand in 4 columns and 2 rows, the empty cells stay empty.
> Keep exactly: picture size, the grid, position, size and outline of every picture in its cell, and the direction it faces.
> All of them are the same person with the same clothes, colours and proportions, facing right; only the pose differs. Feet, hands and weapon keep their place. No ground and no shadow below them.
> Everything around them stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## captain_act.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: the same figure six times, the pictures of one blow in order: elf captain in golden armour with closed helmet, red plume and red cloak, spear and tall red shield with golden rim.
> They stand in 3 columns and 2 rows, the empty cells stay empty.
> Keep exactly: picture size, the grid, position, size and outline of every picture in its cell, and the direction it faces.
> All of them are the same person with the same clothes, colours and proportions, facing right; only the pose differs. Feet, hands and weapon keep their place. No ground and no shadow below them.
> Everything around them stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## captain_climb.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: the same figure four times, climbing up a wall, hands and feet in turn. The weapon is put away: elf captain in golden armour with closed helmet, red plume and red cloak, spear and tall red shield with golden rim.
> They stand in 2 columns and 2 rows, the empty cells stay empty.
> Keep exactly: picture size, the grid, position, size and outline of every picture in its cell, and the direction it faces.
> All of them are the same person with the same clothes, colours and proportions, facing right; only the pose differs. Feet, hands and weapon keep their place. No ground and no shadow below them.
> Everything around them stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## guard_walk.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: the same figure eight times, walking: bearded human guard in a long red coat and boots, broad-brimmed iron hat, sword.
> They stand in 4 columns and 2 rows, the empty cells stay empty.
> Keep exactly: picture size, the grid, position, size and outline of every picture in its cell, and the direction it faces.
> All of them are the same person with the same clothes, colours and proportions, facing right; only the pose differs. Feet, hands and weapon keep their place. No ground and no shadow below them.
> Everything around them stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## guard_act.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: the same figure six times, the pictures of one blow in order: bearded human guard in a long red coat and boots, broad-brimmed iron hat, sword.
> They stand in 3 columns and 2 rows, the empty cells stay empty.
> Keep exactly: picture size, the grid, position, size and outline of every picture in its cell, and the direction it faces.
> All of them are the same person with the same clothes, colours and proportions, facing right; only the pose differs. Feet, hands and weapon keep their place. No ground and no shadow below them.
> Everything around them stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## archer.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: the same human archer of the keep five times, in a long red coat with brown beard and broad-brimmed iron hat, drawing a longbow, aiming from upwards to downwards.
> They stand in 3 columns and 2 rows, the empty cells stay empty.
> Keep exactly: picture size, the grid, position, size and outline of every picture in its cell, and the direction it faces.
> All of them are the same person with the same clothes, colours and proportions, facing right; only the pose differs. Feet, hands and weapon keep their place. No ground and no shadow below them.
> Everything around them stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.


# Traps and things

## traps.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: eight traps of the dwarves, each a small machine of wood, iron and brass.
> The 8 pictures in 4 columns and 2 rows, row by row: 1. tipping box full of boulders on a wooden stand; 2. big crossbow on a wooden stand, aiming left; 3. ramp with one huge round boulder held by a lever; 4. wooden winch with rope and gear in a frame; 5. iron kettle on a stand with a spout to the left, dripping black pitch; 6. riveted copper boiler with pressure gauge, a horn-shaped nozzle to the left; 7. iron funnel opening to the left, with red powder kegs behind it; 8. big blue crystal in a golden ring on a stone foot.
> Keep exactly: picture size, the grid, position, size and outline of every picture in its cell, and the direction it faces.
> All of them aim to the left.
> Everything around them stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## path.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: six things from the tunnels and the mountain path.
> The 6 pictures in 3 columns and 2 rows, row by row: 1. closed trapdoor of planks between two iron hinges, a flat strip; 2. the same trapdoor open: both halves hang down into a dark pit with iron spikes; 3. ring of rounded grey stones around a dark hole; 4. stack of wooden crates and a barrel; 5. one round grey boulder; 6. iron lantern with warm light.
> Keep exactly: picture size, the grid, position, size and outline of every picture in its cell, and the direction it faces.
> Everything around them stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## wood.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: six things of wood.
> The 6 pictures in 3 columns and 2 rows, row by row: 1. piece of a wooden ladder with rope bindings, seen from the front. Its rails run out at the top and at the bottom; 2. piece of a wooden floor of planks, with short supports below. It runs out on the left and on the right; 3. slanted wooden support from lower left to upper right; 4. one long plank with two nails; 5. heavy crossbow bolt with red feathers, pointing right; 6. light arrow with white feathers, pointing right.
> Keep exactly: picture size, the grid, position, size and outline of every picture in its cell, and the direction it faces.
> Ladder and floor are repeated by the game: their cut ends must match each other.
> Everything around them stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## signs.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: six small signs and things.
> The 6 pictures in 3 columns and 2 rows, row by row: 1. round cream-coloured speech bubble with a red exclamation mark, its tip pointing down; 2. cream-coloured thought bubble with an empty brown bowl; 3. old scroll with a blue drawing and red knobs; 4. red pennant with a golden border and a golden hammer, pole side on the left; 5. woven back basket; 6. small heap of rough lumps in **plain light grey**, no colour.
> Keep exactly: picture size, the grid, position, size and outline of every picture in its cell, and the direction it faces.
> Clear shapes, they are shown very small.
> Everything around them stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## mushrooms.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: three mushrooms, each standing upright.
> The 3 pictures in 3 columns and 1 rows, row by row: 1. red mushroom with white dots; 2. glowing blue mushroom; 3. very tall mushroom with an orange-brown cap and white dots, its stem is thick like a tree.
> Keep exactly: picture size, the grid, position, size and outline of every picture in its cell, and the direction it faces.
> Everything around them stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## effects.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: four pictures of the same small fire, one after the other, and a puff of smoke.
> The 5 pictures in 3 columns and 2 rows, row by row: 1. flame, picture 1 of 4; 2. flame, picture 2 of 4; 3. flame, picture 3 of 4; 4. flame, picture 4 of 4; 5. one puff of pale grey smoke.
> Keep exactly: picture size, the grid, position, size and outline of every picture in its cell, and the direction it faces.
> The four flames belong to one animation: same size, same foot, only the tips move.
> Everything around them stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.


# Rock and sky

## terrain_mantle.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: weathered outer crust of a mountain, grey rock with moss.
> Keep the picture size, the colours, the brightness and the size of the stones and strokes.
> It fills the whole picture edge to edge, seen straight from the front, evenly lit. No single striking spots, no objects, no border: the picture is repeated side by side many times.
> Format 1024 x 1024.

## terrain_soil.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: warm orange-brown earth with big cracked clods and a few small stones.
> Keep the picture size, the colours, the brightness and the size of the stones and strokes.
> It fills the whole picture edge to edge, seen straight from the front, evenly lit. No single striking spots, no objects, no border: the picture is repeated side by side many times.
> Format 1024 x 1024.

## terrain_limestone.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: warm cream-coloured limestone in flat layered stones.
> Keep the picture size, the colours, the brightness and the size of the stones and strokes.
> It fills the whole picture edge to edge, seen straight from the front, evenly lit. No single striking spots, no objects, no border: the picture is repeated side by side many times.
> Format 1024 x 1024.

## terrain_granite.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: mauve and rose-grey granite in big blocks with pale speckles.
> Keep the picture size, the colours, the brightness and the size of the stones and strokes.
> It fills the whole picture edge to edge, seen straight from the front, evenly lit. No single striking spots, no objects, no border: the picture is repeated side by side many times.
> Format 1024 x 1024.

## terrain_basalt.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: blue basalt in tall narrow columns.
> Keep the picture size, the colours, the brightness and the size of the stones and strokes.
> It fills the whole picture edge to edge, seen straight from the front, evenly lit. No single striking spots, no objects, no border: the picture is repeated side by side many times.
> Format 1024 x 1024.

## terrain_deep.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: deep purple rock with thin turquoise veins in the cracks.
> Keep the picture size, the colours, the brightness and the size of the stones and strokes.
> It fills the whole picture edge to edge, seen straight from the front, evenly lit. No single striking spots, no objects, no border: the picture is repeated side by side many times.
> Format 1024 x 1024.

## terrain_tunnel.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: back wall of a dug tunnel, dark red-brown rock with **low contrast**, dwarves stand in front of it.
> Keep the picture size, the colours, the brightness and the size of the stones and strokes.
> It fills the whole picture edge to edge, seen straight from the front, evenly lit. No single striking spots, no objects, no border: the picture is repeated side by side many times.
> Format 1024 x 1024.

## terrain_cave.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: back wall of an open cave, tall grey-violet rocks with **low contrast**.
> Keep the picture size, the colours, the brightness and the size of the stones and strokes.
> It fills the whole picture edge to edge, seen straight from the front, evenly lit. No single striking spots, no objects, no border: the picture is repeated side by side many times.
> Format 1024 x 1024.

## terrain_grass.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: alpine turf seen from above, dabs of fresh and dark green.
> Keep the picture size, the colours, the brightness and the size of the strokes.
> It fills the whole picture edge to edge, seen straight from the front, evenly lit. No single striking spots, no objects, no border: the picture is repeated side by side many times.
> Format 1024 x 1024.

## terrain_water.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: calm water in long level strokes of blue and teal.
> Keep the picture size, the colours, the brightness and the size of the strokes.
> It fills the whole picture edge to edge, seen straight from the front, evenly lit. No single striking spots, no objects, no border: the picture is repeated side by side many times.
> Format 1024 x 1024.

## terrain_ore.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: four groups of ore lumps that stick out of rock.
> The 4 pictures in 2 columns and 2 rows, row by row: 1. black coal lumps; 2. rusty iron ore lumps; 3. gold nuggets; 4. light blue crystals.
> Keep exactly: picture size, the grid, position, size and outline of every picture in its cell, and the direction it faces.
> Only the lumps, no rock around them.
> Everything around them stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1024 x 1024.

## sky.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: sky over mountains, from blue at the top over turquoise and pale yellow to warm orange and rose at the bottom, without clouds, sun or land.
> Keep the picture size, and the height of every shape.
> The left and the right edge must fit together, the picture is repeated sideways.
> Format 1024 x 1024.

## clouds.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: loose big clouds, lit warm from the upper left, violet below.
> Keep the picture size, and the height of every shape.
> The left and the right edge must fit together, the picture is repeated sideways.
> Everything around it stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## ridge_far.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: distant range of steep snowy peaks, blue-grey in the shadow, fading into pale haze below, only its silhouette with light and shadow. Below the crest the land fills the band completely.
> Keep the picture size, and the height of every shape.
> The left and the right edge must fit together, the picture is repeated sideways.
> Everything around it stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## ridge_mid.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: nearer range of steep snowy peaks, blue-grey in the shadow, fading into pale haze below, only its silhouette with light and shadow. Below the crest the land fills the band completely.
> Keep the picture size, and the height of every shape.
> The left and the right edge must fit together, the picture is repeated sideways.
> Everything around it stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## ridge_near.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: near range of dark blue-green slopes, fading into haze below, only its silhouette with light and shadow. Below the crest the land fills the band completely.
> Keep the picture size, and the height of every shape.
> The left and the right edge must fit together, the picture is repeated sideways.
> Everything around it stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.


# Menus

## icons.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: 24 icons for the goods of a dwarf colony.
> The 24 pictures in 6 columns and 4 rows, row by row: 1. grey stones; 2. black coal; 3. rust-red ore; 4. three lumps of green copper ore; 5. violet ore; 6. yellow-green sulphur; 7. gold nuggets; 8. light blue crystals; 9. logs; 10. sawn beams; 11. squared stone blocks; 12. one round boulder; 13. grey iron bars; 14. copper bars; 15. blue steel bars; 16. copper pipes; 17. brass gears; 18. crossbow bolts; 19. barrel of black pitch; 20. red powder keg; 21. red mushroom; 22. steaming bowl; 23. beer mug with foam; 24. red heart.
> Keep exactly: picture size, the grid, position, size and outline of every picture in its cell, and the direction it faces.
> They are shown only 30 pixels wide: few, big, clear shapes, strong colours, every one easy to tell from the others.
> Everything around them stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## icons_tools.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: five icons for buttons.
> The 5 pictures in 3 columns and 2 rows, row by row: 1. pickaxe; 2. hammer; 3. red cross; 4. three wooden bars; 5. ivory blowing horn with golden bands.
> Keep exactly: picture size, the grid, position, size and outline of every picture in its cell, and the direction it faces.
> They are shown only 30 pixels wide: few, big, clear shapes, strong colours, every one easy to tell from the others.
> Everything around them stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.

## boards.png

> Repaint the first picture as a finished game asset. Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines.
> Subject: a board and three buttons for the menu, empty.
> The 4 pictures in 2 columns and 2 rows, row by row: 1. light parchment board in a thin wooden frame; 2. light wooden button; 3. the same button, a little brighter; 4. the same button in glowing orange.
> Keep exactly: picture size, the grid, position, size and outline of every picture in its cell, and the direction it faces.
> Empty, without text. Even surfaces with little contrast, dark text is written on them. The game stretches the middle, so ornaments belong only into the corners.
> Everything around them stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines.
> Format 1536 x 1024.
