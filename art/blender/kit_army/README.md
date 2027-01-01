# kit_army

Whoever fights beside Taln on the four-kit run (P2-44): stones piled on each other, with light in the joints. The light
says whose they are: his Voidlight's teal rim for the army he raises, Honor's pale blue for the Well's guards, Stoneward
ochre for wardens, which are walls that got up.

| | |
| --- | --- |
| Build | `src/build_all.py` (`tools/blendini/blendini.sh build art/blender/kit_army`), with `common/helpers.py` and `common/figures.py` |
| Export | `game/art/models/kit_army.glb` |
| Facing | Godot −Z |
| Used by | `KitFigures` (`_read_army`), shown by `KitUnit` through a `FigureCard` |

![front](kit_army_front_preview.png)

| Node | Height | Triangles (budget 3,000) | Known by |
| --- | --- | --- | --- |
| `KitShield` | 1.6 m | 756 | behind a slab as wide as it is high |
| `KitHound` | 1.0 m | 664 | four legs, long |
| `KitSling` | 2.2 m | 702 | a spoon of stone over its shoulder, lit from inside |
| `KitBull` | 1.8 m | 696 | four legs, horns, 3.3 m long |
| `KitLantern` | 2.2 m | 682 | a tall light between three bars on its shoulders |
| `KitGiant` | 4.0 m | 648 | made of the others; its pixels are twice as wide |
| `KitGuard` | 1.6 m | 628 | narrow, a tall stone before one arm |
| `KitWarden` | 1.5 m | 636 | nearly as wide as it is high |

And the others of a sort (P2-156), on the same joints:

![others](kit_army_others_preview.png)

| Node | Known by |
| --- | --- |
| `KitShieldB`, `KitShieldC` | one tall slab with a point; a millstone on edge |
| `KitHoundB`, `KitHoundC` | ears and a tail that stands up; slabs along its back |
| `KitSlingB` | a fork over its left shoulder, the light between its ends |
| `KitGuardB`, `KitGuardC` | a stone on a pole; a flat stone for a hat, and hands like clubs |
| `KitWardenB` | the stone over a door across its shoulders |

Materials are shades of the same three roles, 42 to 60% for the stones and full for the light in the joints
(`Sig_VoidlightRim`, `Sig_Honor`, `Sig_StonewardLight`). `COLOR_0`'s alpha is the body part and the node's extras hold
the joints, as in [taln](../taln/README.md).

## What you learned

- **A silhouette does more than a face.** None of them has eyes. At 20 to 60 pixels tall the shape against the ground
  and the colour of the light are all anybody can tell them by, so each has one thing the others don't.
