# From 3D models to pixel art

Everything on screen that is not lettering or an effect comes from here. The game itself
does not need Blender: it reads the packed pictures in
`Packages/AfterblowKit/Sources/AfterblowArt/Renders`.

## Set up

Python 3.13 with Blender as a module, and a C compiler for the modelling clay:

```
python3.13 -m venv ~/afterblow-art && . ~/afterblow-art/bin/activate
pip install bpy==5.3.1 numpy scipy pillow OpenEXR scikit-image
```

`SAMPLES` sets the quality (fighters 20, faces 28, things and scenes 32 in the files that
ship), `THREADS` the cores for one process.

## Make the pictures

```
R=../../Packages/AfterblowKit/Sources/AfterblowArt/Renders
python sprites.py out/fighters all          # about 4 minutes a fighter on one core
python portraits.py out/faces all
python things.py out/things
python places.py out/scenes all             # add `quick` for a draft
python pack.py fighters out/fighters $R all
python pack.py portraits out/faces $R all
python pack.py things out/things $R
python pack.py stages out/scenes $R all
python cutins.py out/cuts all               # the large pictures for the cutscenes
python pack.py cutins out/cuts $R all
python goods.py out/goods                   # perks, and what the shop sells
python pack.py goods out/goods $R
python reach.py ../../Packages/AfterblowKit/Sources/AfterblowEngine/Reach.swift
python icon.py ../../Afterblow/Resources/Assets.xcassets/AppIcon.appiconset/icon.png
```

One fighter, or one move: `python sprites.py out/try juno heavy,sweep:4`. A folder of such
pieces can be given to `pack.py fighters` as the last word; it replaces those drawings.

`reach.py` measures how far every blow goes in its drawing, and the game takes its hit boxes from
that. Run it after every change to a pose of a blow.

## Where things are

| File | Holds |
|---|---|
| `cast.py` | The 20 fighters: build, clothes, hair, tools, colours |
| `body.py` | The body they share: joints, limbs, face, hair, cloth that hangs over legs |
| `moves.py` | Stances and a library of blows: jabs, kicks, throws, slashes |
| `gear.py` | What each fighter hits with in their signature blow: mailbag, rolling pin, oar |
| `acts.py` | Who uses which blow, specials, reactions, victories, and how many drawings each has |
| `sprites.py` | Light, camera, the trail a blow leaves, and the render loop |
| `pixels.py` | Render to pixel art: outlines, contrast, the second colour set |
| `places.py`, `cove.py`, `fair.py`, `garden.py`, `frost.py`, `clockwork.py` | The six stages |
| `scenery.py`, `crowd.py` | Trees, houses, water, people for the stages |
| `stages.py` | Layers, floor in perspective, lights, moving things, and rendering them |
| `things.py` | Projectiles, traps and power-up badges |
| `goods.py` | Perks, and what the shop sells |
| `cutins.py` | One large picture of every fighter, for the moment a surge gets through |
| `reach.py` | How far the drawings of the blows go, for the hit boxes |
| `kit.py`, `sculpt.c` | Clay (blended shapes turned into meshes), materials, scene set-up |
| `pack.py`, `packstage.py` | 176 to 254 colours a file, trimmed, compressed |

A change to the number of drawings in `acts.py` needs the same change in `PoseKey.parts`
in `Animation.swift`; the tests compare the two.
