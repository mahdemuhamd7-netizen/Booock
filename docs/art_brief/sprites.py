"""One file for an image tool: every sprite sheet of the game, numbered. Run: python3 sprites.py -> all_sprites_prompt.txt"""
from build import books, D
# per book: buildings and decoration | characters | effects and particles
X = {
1:("tall clock tower with blank face and no hands; two houses with round windows and pointed tiled roofs; narrow tower; brass street lamp; stopped fountain; hanging laundry line; frozen birds","three townspeople: a man reaching his hand toward water, a woman pointing up, a man winding a street clock; each 8 frames","time-stop shockwave ring 6 frames; falling sand stream 4 frames; water splash 6 frames; bell ring wave 5 frames; still golden dust motes"),
2:("clay house; domed house; wind tower; wooden lattice balcony; half-buried doorway; dry palm; clay jars; cloth awning","dust ghost of the hooded traveller, half transparent, walk 8 frames and idle 6 frames","dust gathering into a shape 8 frames; footstep dust puff 5 frames; tile crumbling 6 frames; wet ink stroke drying 5 frames; sunbeams"),
3:("half-built stone tower; scaffolding; crane; floor drawn only as construction lines; market flags; bucket and rope","six townspeople in work and market clothes; each idle 6 frames and walk 8 frames","sunrise portal swirl 8 frames; wind streaks 4 frames; rain drops and splashes 5 frames; sawdust; morning mist strip"),
4:("three thin needle-like black houses of different heights; leaning black tower; black thorns; iron railing; narrow bench","tall bent shadow figure, black with violet edge: walk 8 frames, idle 6, turn 4, receiving an object 8, fading away 8; also the traveller as a black shadow with violet edge, run 10 frames","lantern igniting 6 frames; lantern going out 5 frames; darkness swallowing 8 frames; shadow appearing 6 frames; violet low fog strip; lantern moths"),
5:("abandoned stone lighthouse; sea rocks; moored dark boat; wooden pier posts; ropes and fishing nets","old lighthouse keeper in a long sea coat with an unlit lamp: idle 8 frames, turn 4, talk 6, looking up at the light 10; stone guardian statue walk 8 frames","torch flame loop 8 frames; flame going out 5 frames; ice melting drips 6 frames; rope burning 6 frames; lighthouse beam; sea spray; sparks"),
6:("tall silver column; giant ornate mirror frame; mirror corridor arch; pile of black glass shards","reflected traveller in cold silver colours, idle 8 frames; stranger in a different cloak with hidden face, idle 8; a hand tearing a page 10 frames","mirror ripple 8 frames; glass shattering 8 frames; silver light beam; shards joining 8 frames; floating silver splinters"),
7:("pale stone house with blank door plate; records tower; bench; wall of name niches; window with curtain","eight townspeople: gatekeeper, seamstress, baker, fisherman, teacher, musician, courier, elder with cane; each once pale and featureless and once in full colour","ink writing itself 8 frames; colour returning wave 8 frames; white erasing edge 8 frames; paper snow"),
8:("house with pillow-soft roof; bed-like balcony; window like a closed eyelid; night lamp; curtains","six sleepers: street seller, mother with child, standing guard, reader, musician, cook; each sleeping breath 8 frames and waking 6 frames","dream bubble 6 frames; dream bridge forming 8 frames; sound wave rings 5 frames; drifting feathers; soft breathing glow"),
9:("folded paper house; post office front; wall of pigeonholes; mailbox; paper mountain; wax-sealed door","none","paper edge folding 6 frames; flying letters 8 frames; ink spreading 8 frames; wax seal breaking 6 frames; paper dust"),
10:("crystal palace tower; glass column; hanging glass bridge; large crystal cluster; empty glass royal gown on a stand","none","white light splitting into three colours; glass solidifying glow 6 frames; ringing vibration 5 frames; glass shattering 8 frames; sparkles; faint rainbow"),
11:("smoking chimney; riveted iron frame; wall of copper pipes and gauges; furnace; hanging chains; giant gear","simple working machines, not enemies: a mechanical arm 8 frames, a crate carrier walk 8 frames","steam puff 8 frames; sparks 6 frames; smoke loop 8 frames; power running along a cable 6 frames; furnace glow"),
12:("harbour hanging from chains; upside-down floating island; sailing ship; downward coral; mooring post","distant sailors as silhouettes 6 frames; fish swimming 8 frames; jellyfish 8 frames","water entry splash 8 frames; rising and sinking bubbles; glowing current streaks 6 frames; ink dash trail 6 frames; caustic light"),
13:("broken Victorian glasshouse; tree growing out of a staircase; flower arch; ivy wall; big leaves","none; butterflies 6 frames","growth burst 8 frames; cutting leaves 5 frames; flower opening 8 frames; drifting seeds; pollen glow; morning mist"),
14:("giant bed; giant bookshelf; blanket tent; giant window with moon; toy tower; stick-on stars","small child in pyjamas holding a blanket corner: sit 8 frames, walk 8, afraid 6, talk 6, receiving a book 8, sleeping 8; soft cloth doll walk 8 frames; a warm faceless adult silhouette","object changing puff 6 frames; path appearing 8 frames; calming stars twinkle 6 frames; glowing dust"),
15:("crossing staircases; stairs ending in mid-air; balcony; empty door frames; tall banister","none","door placed glow 6 frames; passing through a doorway 8 frames; wall cracking open 8 frames; light through a door gap; dust"),
16:("inkwell as tall as a tower; quill column; cliff of stacked paper; desk lamp; giant ruler bridge","unknown author, never showing a face: writing hand 10 frames, seated back view 8 frames, shadow on a curtain","word travelling as an ink line 8 frames; page writing itself 8 frames; ink dripping upward 6 frames; flying pages"),
17:("line-drawn house, tree, street lamp and stairs in a single black ink line on white; each also as a barely visible trace","outline-only white figures of six people, idle 4 frames","ink spreading on paper 12 frames; white creeping 12 frames; line drawing itself 8 frames; still rain; wind-blown papers"),
18:("giant tree of flowing ink; trunk wrapped in glowing unreadable script; hanging pages; floating fragments of a clock tower, a clay dome and a glass spire","traveller holding a golden seed idle 6 frames and planting 10 frames","planting colour wave 8 frames; ink tree growing 10 frames; glowing script pulse 6 frames; symbol erased 6 frames; rising ink drops; golden motes"),
}
M, B = "MAGENTA", "BLACK"
imgs = []
def add(sec, title, bg, text): imgs.append((sec, title, bg, text))
H = "HERO"
add(H, "Hero walk and run", M, "the attached hooded traveller. Row 1: run cycle 10 frames. Row 2: walk cycle 8 frames. Row 3: stop 3 frames, turn around 3 frames.")
add(H, "Hero air and idle", M, "same traveller. Row 1: idle breathing 8 frames. Row 2: jump 4 frames, falling 3 frames, landing 4 frames. Row 3: ink dash 5 frames, hurt 3 frames.")
add(H, "Hero ink-brush attacks", M, "same traveller swinging an ink brush, without the ink trail. Row 1: forward strike 6 frames. Row 2: second forward strike 6 frames. Row 3: upward strike 6 frames. Row 4: downward strike in the air 6 frames.")
add(H, "Hero actions", M, "same traveller. Row 1: touching an object 6 frames, looking down 6 frames. Row 2: pushing and pulling 8 frames. Row 3: climbing a ladder seen from behind 6 frames, reading a page 6 frames. Row 4: carrying an object while walking 8 frames.")
add(H, "Hero vanish and enter book", M, "same traveller. Row 1: dissolving into ink 10 frames. Row 2: stepping into a glowing book 10 frames.")
P = "LIBRARY PEOPLE"
for n, t in [("Index keeper","old bearded keeper in a heavy robe with keys and a huge ledger: idle 8 frames, talking 6, turning ledger pages 8, sad 6"),
 ("Memory scribe","woman in a wide-sleeved library robe in the same style as the keeper, scrolls on her shoulder, long quill: idle 8 frames, writing 10, talking 6"),
 ("Page merchant","hooded merchant under a towering backpack of pages: idle 8 frames, offering a page 8, talking 6"),
 ("Lantern bearer","tall thin faceless hooded figure with a lantern on a staff: idle 8 frames, walk 8, raising the lantern 6, talking 6")]: add(P, n, M, t + ".")
add(P, "Dialogue portraits", M, "head and shoulders of the keeper, the scribe, the merchant and the lantern bearer, each with 3 expressions: calm, worried, sad.")
S = "BOSS: THE SEVERED TALE"
add(S, "Boss idle and movement", M, "floating hooded giant made of torn pages, book spines and binding thread, books on its back, lower body fading to white pages. Row 1: idle 10 frames. Row 2: gliding 10 frames.")
add(S, "Boss attacks", M, "same boss. Row 1: horizontal thread slash 10 frames. Row 2: raising arms to rain pages 10 frames. Row 3: erasing gesture 10 frames.")
add(S, "Boss states", M, "same boss. Row 1: appearing 12 frames. Row 2: exposed and kneeling 8 frames, hurt 3 frames. Row 3: calming and dissolving into pages 14 frames. Row 4: three damage stages standing.")
add(S, "Boss effects", B, "glowing thread slash 6 frames; falling sharp pages 6 frames; page burst 8 frames; white erasing blast 8 frames; ground warning glow 4 frames.")
F = "SHARED EFFECTS AND PARTICLES"
add(F, "Ink effects", M, "black ink brush slash forward, up and down 5 frames each; ink splash 6 frames; ink dash trail 6 frames; ink drops in 8 shapes.")
add(F, "Dust and movement", B, "pale running dust 5 frames; jump puff 5 frames; landing dust ring 6 frames; wall slide dust 4 frames; impact spark 5 frames.")
add(F, "Magic and light", B, "puzzle solved golden burst 8 frames; page pickup sparkle 8 frames; book opening light swirl 10 frames; checkpoint glow 8 frames; ability gained burst 10 frames; soft round glow, light shaft, lantern halo.")
add(F, "Loose particles", B, "small separate particles in rows, 6 shapes each: dust motes, embers, sparkles, leaves, paper scraps, feathers, bubbles, snow, rain drops, ash.")
add(F, "Fog and weather strips", B, "long horizontal seamless strips: thin fog, thick low fog, light rays, rain, drifting smoke.")
add(F, "The Whiteness", M, "blank white paper eating the world: ragged white edge, horizontal, vertical and corner pieces, each in 4 growth stages; creeping forward 12 frames.")
U = "INTERFACE"
add(U, "Touch buttons", M, "round ink-and-brass buttons with simple symbols: left, right, jump, strike, touch, dash, ability, pause; each normal, pressed and disabled.")
add(U, "Panels and frames", M, "empty paper-and-ink dialogue box, portrait frame, menu panel, wide button normal, highlighted and pressed, slider bar and knob, tabs, small arrow, open journal book, map parchment.")
add(U, "Ability and wing icons", M, "square icons: stopped time, touch of yesterday, dawn arch, living shadow, ink dash; six wing seals: clock, eye in shadow, scroll, crystal gear, dream tree, torn blank page; health drop full and empty; boss bar empty frame.")
add(U, "Book covers 1 to 9", M, "nine standing old book covers without text, each with one big symbol: clock, footprint, rising sun, long shadow, lighthouse, black mirror, name plate, pillow moon, sealed letter.")
add(U, "Book covers 10 to 18", M, "nine standing old book covers without text, each with one big symbol: glass crown, gear, upside-down wave, flower, cloth doll, keyhole door, quill hand, blank page, golden seed.")
add(U, "Title and endings", "PAINTING", "four separate 20:9 paintings: the traveller before the giant library door; the traveller writing in a bright living library; a silent closed perfect library; the library dissolving into white with one page left.")
L = "THE LIBRARY"
add(L, "Library far background", "PAINTING", "endless shelves and stone pillars fading into golden haze, hazy, low contrast, no floor, no characters; edges repeat seamlessly left to right.")
add(L, "Library blocks", M, "old stone floor tops 3, corners, inner blocks 3, wooden floor, bookshelf wall blocks 3, floating stone steps, carved balcony, bridge pieces start, middle, end.")
add(L, "Library architecture", M, "root-like stone pillar, tall amber window, curved bookshelf, great door closed, opening and open, old cage lift, spiral stair, cracked floor whole and broken.")
add(L, "Library objects", M, "stone index desk, three separate golden rings, floating open book, reading table, hanging lamp, chains, book pedestal, armchair, fireplace, merchant counter, guide page, torn page, hidden page, side door, sealed door with page slots.")
for i, (n, a) in enumerate([("Time and Shadows","bronze clocks, hourglasses, round doors; then black columns, violet lamps, dark mirrors"),("Memory and Matter","pale blue tidy shelves, floating papers; then copper pipes, crystal, metal bridges"),("Dreams and Deleted","strange lilac trees, stairs in mid-air; then empty shelves, incomplete walls, white gaps")]):
    add(L, f"Wing sets: {n}", M, f"two groups, each with a tall arched door sealed and open, a round window, a wall block, a floor block and 4 decorations: {a}.")
for b in books:
    n, sec = b["n"], f'BOOK {b["n"]}: {b["en"].upper()}'
    pal = " Palette: " + ", ".join(b["لون"].split()) + "."
    deco, ppl, fx = X[n]
    items = [x.strip() for x in b["قطع"].split(",")]
    tiles = [x for x in items if "tile" in x]; props = [x for x in items if "tile" not in x]
    assert tiles and len(props) > 5, n
    add(sec, "Far background", "PAINTING", b["صورة"] + " Only the distant skyline and sky, hazy, low contrast, no ground, no foreground, no characters; edges repeat seamlessly left to right." + pal)
    add(sec, "Middle layer", M, f"skyline strip of the same world, a little closer and softer than the main objects, made of: {deco}." + pal)
    add(sec, "Blocks and platforms", M, "ground tops 3 with a bright clean top edge, left and right corner, inner blocks 3, wall blocks 3, underside, one stair step, thin platform start, middle and end. Materials: " + "; ".join(tiles) + "." + pal)
    add(sec, "Buildings and decoration", M, deco + ". Also 4 near-black foreground silhouettes of the same things." + pal)
    h = (len(props) + 1) // 2
    add(sec, "Objects 1", M, "; ".join(props[:h]) + ". Every state of an object drawn separately at the same size." + pal)
    add(sec, "Objects 2", M, "; ".join(props[h:]) + ". Every state of an object drawn separately at the same size." + pal)
    if ppl != "none": add(sec, "Characters", M, ppl.replace("none; ", "") + ". Facing right, one row per action." + pal)
    add(sec, "Effects and particles", "BLACK" if n != 17 else M, fx + "." + pal)
out = [f"""You are the artist of my original 2D side-view story platformer, THE FORGOTTEN LIBRARY. This file lists all {len(imgs)} images of the game. Make them ONE BY ONE, in order. Each number is its own separate image: never merge two numbers and never skip one.

HOW WE WORK
- Start at image 1. After each image write only its number and title. When I write "next", continue with the next number. When I write a number, make that image.
- The pictures I attached are the exact reference for the traveller, the line style and the painting style. Keep them the same in all images.

STYLE
Hand-painted 2D game art, inked silhouettes with tapered lines, layered painterly shading, light from the upper left, restrained palette, elegant and melancholic. Original designs only.

RULES FOR EVERY SPRITE SHEET
- Background MAGENTA means solid flat #FF00FF behind everything. BLACK means solid flat #000000 (used for glowing effects). PAINTING means a full 20:9 landscape painting.
- Every object and every frame is complete and separate, with wide empty gaps, never touching or cut off.
- Flat side view, no perspective. No shadow on the background.
- Animation frames: one action per row, left to right, same size in every frame, feet on the same line, facing right.
- The traveller always has a thin pale warm rim light around the whole silhouette.
- No text, letters, numbers, labels, logos or watermark.
- Highest resolution available."""]
last = None
for i, (sec, t, bg, text) in enumerate(imgs, 1):
    if sec != last: out.append(f"===== {sec} ====="); last = sec
    out.append(f"IMAGE {i} - {t} [{bg}]\n{text[0].upper() + text[1:]}")
(D / "all_sprites_prompt.txt").write_text("\n\n".join(out) + "\n")
print(len(imgs), "images; book 1 =", [i for i, x in enumerate(imgs, 1) if x[0].startswith("BOOK 1:")])
