# Forget-Me

A small monster-collecting game in a fog-bound harbour town. **Every monster is something you forgot.**

You wake up on the pier of Lull with nothing but your name, Wren, written in crayon on a paper boat. Strange little creatures drift through the fog. Each one is a memory of yours: a kite flown with Dad, a door slammed in anger, a promise made at the top of the lighthouse. Beat one in a rhythm battle, then choose. **Keep** it, and it fights for you, but you forget it for good and the fog grows thicker. **Remember** it, and it's gone, but the fog lifts, you get stronger, and you find out a little more about who you are, and why you're here.

**▶ Play in your browser: [goldenleo813.itch.io/forget-me](https://goldenleo813.itch.io/forget-me)**

![A rhythm battle on a rainy street](docs/images/battle.png)

## How it plays

- **Walk the town freely.** No stages. The pier is open from the start, and the high street lies behind a wall of fog that only clears when you remember enough.
- **Touch a glowing memory to fight it.** Fights are echo battles: the attacker plays a one-bar rhythm, and you press **Space** to echo it on the next bar. Every note is graded PERFECT, GOOD or MISS. Echo well to hit harder, or to take less damage. The thicker the fog, the fainter the guide dots, until only your ears can help you.
- **Keep or remember.** Your team holds four, the paper boat included. Each memory you remember raises every member of your team a level.
- **Go inside.** Your house, the neighbour's, three shops, the school, the hospital and the lighthouse. Look at things with **Space**: they remember more than you do, and some of what they tell you changes as you remember.
- **Talk to the three people still in town.** Their faces are fog until you remember the memory they belong to.
- **The album** (**Tab**) has a photo for every memory. Kept ones have lost their faces. You can let a kept memory go there, and remember it after all.
- **Five endings**, decided by what you kept. Once eight memories are settled, the ninth comes for you at the end of the pier.

![The pier, in the fog](docs/images/town.png)

## Controls

| | Keyboard | Gamepad |
|---|---|---|
| Walk / run | WASD or arrows / Shift | Left stick / X |
| Echo a rhythm, look, talk | Space | A |
| Go through a door | ↑ at the door | Up |
| Keep / remember | K / R | LB / RB |
| Album | Tab or Q | Y |

The game saves by itself. On the title screen, **Space** continues and **N** starts over.

![The album](docs/images/album.png)

## How it works

Built in **Godot 4.7** with GDScript. Every image, sound and piece of music is made in code at startup: there are no asset files.

- **Pixel art in code.** `PixelArt` and `CreatureArt` paint sprites on small canvases: shapes with rim shading and an outline, faces placed pixel by pixel. Town tiles, houses, furniture and the kid in the yellow raincoat are drawn the same way.
- **Fog as a field** (`FogField`). Each district has a fog level. Keeping a memory thickens its district and the ones it's tied to; remembering clears them. A screen shader thickens the fog around you as you walk into denser air, and the fog wall on the high street opens when it thins enough.
- **Echo rhythm** (`Rhythm`). Each move has two or three one-bar phrases. A press is matched to the nearest unjudged note, stray presses cost points, and the whole echo gets one grade. Phrases start on the beat of the battle music.
- **Pure rules, tested headless.** Memories, fog, battle damage, rhythm grading, rooms, endings, saving and story lines live in plain `RefCounted` classes. `tests/run_tests.gd` runs **429 checks** without a window:

  ```
  godot --headless --script res://tests/run_tests.gd
  ```

- **Capture flags** for screenshots and balance runs, for example `-- --encounter=kitecat --autobattle=0,1 --report` plays a whole fight with GOOD presses and prints who won.

![The hospital room](docs/images/ward.png)

## Running it

Open the folder in Godot 4.7 and press Play, or:

```
godot --path .
```
