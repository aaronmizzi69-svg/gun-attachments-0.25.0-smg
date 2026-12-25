# LiterallyAaron's Gun Overhaul (Gun Attachments)

A weapon mod for HOOD: 18 new guns, 45 attachments, 54 skins, a gunsmith, a shooting range and new first-person animations.
[Steam Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3857584570) · current version **0.40.0**

| Folder | What it is |
|---|---|
| `gun_attachments/` | The mod itself. Zip this folder to release it. |
| `workshop/` | Steam Workshop description and update notes |
| `promo_0.40.0/` | Promo pictures and the Discord announcement |
| `pictures/` | Sheets of every skin and set |
| `workspace/` | Tools and tests: `retarget/` makes the animations, `tools/` builds and paints the models, `smgtest/` is a stand-in for the game to test in |

## Working on it
- Godot 4.6. HOOD itself is not here, so tests run on stand-ins for its scripts.
- The scripts expect `/home/user/ga` to point at this folder and `/home/user/hood` at `workspace/`:

```bash
ln -s "$PWD" /home/user/ga && ln -s "$PWD/workspace" /home/user/hood
```

- Tests use a copy of the mod in `workspace/smgtest/mods/gun_attachments`. Copy `gun_attachments/` there first.
- Make first-person animations with `workspace/retarget/kit.gd`, `kit_game.gd` or `kit_inspect.gd`: they carry the hand fixes and refuse a clip that fails the hand checks.

## Not included
- HOOD's own arms, animations and scenes (`workspace/retarget/Base_Rifle.glb`, `Rifle_*.glb`, `game/`). They belong to the game. The animation tools and the first-person tests need them from your own unpacked copy.
- The original downloaded model packs (`workspace/retarget/src_*.glb`, `smg_src.glb`).

## Credits
Models and animations by many authors, with links, licences and changes in [CREDITS.txt](gun_attachments/CREDITS.txt). Two attachments (the Compensator and the Angled Grip) are licensed for non-commercial use only.
