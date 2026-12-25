# Gun Attachments mod (v0.40.0): attachments, eighteen guns, skins, a shooting range and headshots

v0.40.0 (25 Dec): skins reach every part of every gun.
- An attachment skin now goes on the gun's own attachments too: iron sights or scope, magazine, grips, stock and, where it has one,
  its muzzle device. So it shows on a gun with nothing fitted. With no attachment skin they wear the gun's skin.
- skin_parts.gd says which parts those are: by the mesh's name, or by their place on guns that are one piece.
- In first person the game's own hidden gun was measured along with a mod's gun, so patterns were the wrong size and in the wrong
  place there. They are the same as in the hand of another player now.
- Painted now, not before: the AR-15's own sight and scope, the DKS-501's scope, the game's Shotgun's pump. Left alone now: the
  Magnum's rounds and the belts of the LMG and Heavy MG, which stay brass.
- A skin that came back unpainted now and then (read before it was drawn) is checked and drawn again.
- Everyone in the game needs 0.40.0.

v0.39.0 (25 Dec): two guns, attachment skins, and every skin redrawn.
- Guns: AK-47 (38 damage, 30 rounds, full auto, HOOD, $31,000, after the Hunting Rifle; the AR-15 comes after it) and Magnum
  (92 damage, 6 rounds, MILITARY, $12,500, after the Shotgun; the Typewriter comes after it). The AK-47 has three reloads (one for
  an empty gun, with the bolt pulled) and takes every rifle part; the Magnum's cylinder swings out, the empties drop and six rounds
  go in at once. It takes small optics, lasers and grip tape.
- Skins are in two halves now: one for the gun, one for what is fitted on it (GUN / ATTACHMENTS in the SKINS tab). Without an
  attachment skin the attachments keep their own colours; "Match the gun" paints them like the gun.
- 22 attachment skins, each made to go with one or two gun skins. Wear both and it is a set: it has a name, and a light runs along
  the gun and its attachments together.
- All 32 gun skins redrawn (skin_shader.gd): raised and sunk detail, sharper patterns, worn edges kept, and glowing ones that move
  (magma breathes, lightning flickers, chrome and gold catch the light). The same height on every gun, so a sky or a drip falls on
  the receiver.
- Saved builds keep both skins. Old saves keep the skins they had.
- Everyone in the game needs 0.39.0.

v0.38.0 (24 Dec): five guns, a walkthrough, and what looked wrong in the 0.37.0 video.
- Guns: Navy Revolver (48 damage, 6 rounds, HOOD, $6,500), Crossbow (120 damage, silent, one bolt at a time, its own bolts, HOOD,
  $12,000), Hunting Rifle (95 damage, 5 rounds, bolt action, takes optics, HOOD, $27,000), Typewriter (23 damage, 40 rounds,
  MILITARY, $15,000), Heavy MG (47 damage, 75 rounds, its own belts, MILITARY, $70,000). Each with its own reload and inspect.
- guns/works.gd: the revolver's cylinder turns and its hammer falls, the crossbow's string is let go and drawn again by its lever,
  the Hunting Rifle's bolt is worked by hand after a shot from the hip.
- Walkthrough (walkthrough.gd): a card with your first gun, a short tour the first time the gunsmith opens, then the other keys.
  Once per player, not per save. "HOW IT WORKS" in the gunsmith plays it again.
- Inspect: its key is in the list with L and V for every gun, on the guns' hover text, and it works on the range.
- Aiming: the gun stays on the sight while you shoot. The SMG no longer swings about and the Pump Shotgun no longer drops to the hip.
- Pump Shotgun: the hands close round it, and on the range it reloads as fast as in the game.
- Hot Rod: the flames are only on the front of the gun.
- Ten more skins (32): Black Frost, Blood Frost, Dragon Scale, Storm, Oil Slick, Dazzle, Neon Nights, Barn Find, Toxic, Ghost Fire.
- Skins also go on the LMG's own Heavy Stock and the AR-15's own foregrip.
- Range: a reload straight after another one moves the arms again.
- Crossbow: optics, muzzles and magazines don't go on it; lasers go under the fore-end. Navy Revolver: only grip tape.
- Everyone in the game needs 0.38.0.

v0.37.0 (24 Dec): three guns, eight attachments, skins, builds, a range, inspect, and the upgrade path in the gunsmith.
- Guns: Battle Rifle (56 damage, 20 rounds, MILITARY, $28,000), Duty Pistol (36 damage, 15 rounds, MILITARY, $7,000), Pump
  Shotgun (9 pellets, 7 shells, HOOD, $14,000). Each with its own reloads (guns/battle_rifle, duty_pistol, pump_shotgun).
- Attachments: Flashlight, Light and Laser, Bipod, Stubby Grip, Home-made Grip (crafted), Micro Dot, Prism Sight, Marksman Scope.
- Skins (skins.gd, skins_page.gd): 22, painted onto the gun's own texture. Some free, some by kills with that gun, some by kills
  with any gun, some by a medal on the range. Other players with this version see them.
- Builds (extras.gd): save what is on a gun and put it back in one click with the parts in your bag.
- Skins, builds, kills and medals are yours, not the save's: user://gun_attachments_player.json (player_file.gd).
- Range (gun_range.gd, range_hands.gd): full screen and first person, from the gunsmith's RANGE tab, with a copy of the gun in
  your hands, its parts, skin, recoil, spread and reloads. Pop-ups, Bullseye, Movers and Free Shooting. No real ammo is used.
- Inspect (guns/inspect.gd): a different one for each gun, on N (or the next free key; the key hint says which). Only you see it.
- Reloads: an empty magazine gets its own reload (bolt or slide worked), a part-full one skips that.
- UPGRADES tab: the mod's whole upgrade path in the gunsmith, whatever another mod does to the planner's (upgrades_page.gd).
  path_guard.gd puts the unlocks back when another mod takes them off.
- Crafting ingredients show the game's own pictures. U does nothing with a Reshape Arms gun in hand.
- Menus: a new look (ui_look.gd).
- Everyone in the game needs 0.37.0.

v0.36.0 (24 Dec): lasers, and Crafting over other mods' inventory screens.
- Lasers: a faint light in front of the lens that is gone after about a metre, then nothing until the dot (guns/laser_look.gd).
  The dot is sharp with a glow, lies on the surface it hits, and is never too small to see. The lens flares when it points at you.
- The dot goes with the gun: the kick of a shot, reloading, drawing, running. Held still it is on the crosshair. Shots still go
  where you aim.
- Home-made Laser: really cuts out now, several short stutters every few seconds, besides the second it is out every 6 to 14 s
  (only that one takes its bonus away). Its lens goes dark with it. It no longer makes the next gun's laser go out.
- IR: its dot is a ring. Rangefinder: a clearer number by the dot, and on its own little screen.
- Through a scope your own dot still shows.
- Crafting: where another mod draws its own inventory screen over the game's (Reshape UI), a Crafting button is added to it and
  the page opens above everything (crafting_over.gd). Not when HOOD Mod Bridge already has its button there.
- Gunsmith (U), new layout (attach_window.gd, ui_look.gd): slots on the left, a bigger gun with a marker on it for each slot
  (click one to choose it; drag turns, wheel zooms), stats with numbers under it, and cards on the right that say what each part
  does to the gun. Bigger on big screens. Markers come from fitting one part of each kind to a second copy of the gun out of sight.
- Crafting page, new look: cards with each ingredient's picture and have/need, a lit edge on what you can make, a progress bar.
- Holding a Reshape Arms gun and pressing U now points to Reshape's workbench (its parts went there in Reshape Arms 5.0.0).
- Stats are the same. Everyone in the game needs 0.36.0.

v0.35.0 (24 Dec): new sights, new aiming view, and the guns drawn sharper.
- All six optics are new models: round tubes, ribbed caps, screws, rail clamps, coated glass (tools: build_optics.py).
- Through a scope: a proper lens edge and tube, finer marks. ACOG: a lit chevron with range marks. Sniper Scope and the DKS-501's
  own scope: a fine cross with numbered marks and a lit dot. Home-made Scope: scratched plastic and crooked wires.
- Reflex, Red Dot and Holographic: clear glass (it was milky) and a sharp, glowing dot or ring (guns/scope_look.gd).
- LMG: the Reflex stands on a riser, so its cover no longer hides half of the window.
- AR-15: its own sight has a lit red ring and dot (it had none).
- Iron sights: new ones on the LMG, SMG, Machine Pistol and Home-made Pistol, lit dots on those and the Desert Eagle, a
  brass bead on the Sawn-Off. Same sight line as before.
- The mod's eight guns: textures up to four times as detailed, rounder barrels, clean worn edges, brass rounds in the LMG's belt
  (tools: build_guns.py, paint_model.py).
- Stats and zooms are the same. Everyone in the game needs 0.35.0.

v0.34.0 (24 Dec): the rest of the attachments that didn't sit right.
- LMG: an optic no longer takes a piece of the barrel off with the front sight. Machine Pistol: no dark patch with an optic.
- Shotgun: the Extended Mag's tube is under the barrel, in front of the fore-end.
- AR-15: its own foregrip comes off when another grip is fitted.
- Hand Stop: under the front of the frame on every pistol (it was inside three of them).
- Jungle Mag: the second magazine hangs below the grip on pistols (beside the first on the Machine Pistol and SMG).
- SMG: its own slim versions of all six magazines (tools: build_fits.py).
- Rifle: a fitted stock takes the place of all of its own. Precision Stock: the cheek rest sits on its stock.
- Lasers sit on the gun's real surface.
- Stats are the same. Everyone in the game needs 0.34.0.

v0.33.0 (24 Dec): aiming goes straight to the sights, and attachments that didn't sit right.
- Aiming: the sight goes from the hip to the middle of the screen in one movement and stays there. Before, the gun came
  up too high and dropped after a moment; with an optic on this mod's own guns it could stay too high. All guns of this mod, and
  any optic on the game's guns (guns/sight_line.gd). The game's own iron sights are left to the game.
- AR-15: a fitted stock takes the place of all of its own stock.
- Shotgun: its wooden stock is sawn off behind the hand and the new one goes on the end.
- Pistols: stocks and braces sit on the back of the frame. Rifle: optics sit on the rail.
- Game's Pistol and Shotgun: muzzle devices sit on the end of the barrel.
- Stats are the same. Everyone in the game needs 0.33.0.

v0.32.0 (23 Dec): every gun and attachment painted again, in the game's own style.
- One painted texture per model, like the game's guns: light and shadow from its real shape, worn edges, grime, grain.
- Most attachments drew as flat shapes, because their models had no surface directions. They have them now.
- Compensator, muzzle brakes and Skeleton Grip: their scrambled textures are gone. Sawn-Off muzzle parts and the Vertical
  Grip no longer draw inside out.
- Sawn-Off: gunmetal and walnut, like the game's shotgun. Steel, rust and tin are toned down to the game's.
- Shapes, sizes, sights, fittings, animations and stats are the same. Everyone in the game needs 0.32.0.

v0.31.0 (22 Dec): a new Desert Eagle model.
- Made again from the full original: straight edges, whole slide grooves, rails, lettering, its own textures and shading.
  It gets the game's gun shading on every part (the old one had it on almost none).
- The slide and hammer are the model's own pieces, with the bolt inside the slide.
- Same size, sights, stats, reloads and attachments. Everyone in the game needs 0.31.0.

v0.30.2 (22 Dec): switching to another gun partway through a reload.
- A fitted magazine goes back into the gun at once (it hung beside it while the gun was put away), and so do the AR-15's
  and DKS-501's own. A Jungle Mag is no longer still turning over, nor a shell holder half empty, if you switch straight back.
- Other players' guns: their parts go home when they switch guns halfway through a reload.
- Other players' Sawn-Off with a Shell Holder: the shells leave the holder in time with the reload (they were late).
- Everyone in the game needs 0.30.2.

v0.30.1 (22 Dec): a smoother Sawn-Off reload.
- The spent shells slide out, then fall away to the right, clear of the loading hand. They no longer jump over to become the new ones.
- The new shells go from the hand (or the Shell Holder) into the barrels in one movement. Other players see the same.
- Reload times haven't changed. Everyone in the game needs 0.30.1.

v0.30.0 (22 Dec): the shotguns' shell holders and drum in the reload.
- Shotgun with a Shell Holder: the hand takes two shells off it, one after the other, and pushes them in, then pumps.
- Shotgun with a Drum Mag: the hand takes the drum out, brings a new one up and pumps.
- Sawn-Off with its Shell Holder: the two new shells come off the card (two versions). Other players see it on your gun too.
- Without one of those, and with the Extended Mag (a longer tube, nothing to swap), the reloads are as they were.
- The Shotgun's drum sits a little lower: its top came out through the gun. The Sawn-Off's card is bigger: its shells are
  as big as the ones that go in.
- Reload times haven't changed. Everyone in the game needs 0.30.0.

v0.29.0 (22 Dec): fitted magazines in every reload, and moving parts on other players' guns.
- A fitted magazine takes the place of the gun's own one in all of its reloads: Rifle, SMG, AR-15, Desert Eagle, Machine
  Pistol, Home-made Pistol, and the game's Pistol (it used to be held over the slide the whole time).
- AR-15: the reload with two magazines in the hand shows two of the fitted kind. It isn't used with a drum on.
- Jungle Mag: its quick flip is now done in the hand. Desert Eagle: its own magazine no longer shows inside the fitted one.
- When another player reloads, their gun's magazine, the LMG's cover, the SMG's bolt and the Sawn-Off's barrels and
  shells move. When they shoot, so do the slide or bolt of the Desert Eagle, Machine Pistol, Home-made Pistol and DKS-501.
  Their arms still do the game's own animation, and the reload you see may be another version than the one they see.
- The game's own Rifle, Pistol and Shotgun have no moving parts in other players' hands: those models are one piece.
- Everyone in the game needs 0.29.0.

v0.28.0 (22 Dec): reloads vary, and the pistols and the Sawn-Off have their own.
- Every gun picks one of its reloads at random, never the same one twice running: LMG 3, AR-15 3, SMG 2, DKS-501 2,
  Rifle 2, Desert Eagle 2, Machine Pistol 2, Home-made Pistol 2, Sawn-Off 2. The LMG, AR-15, SMG, DKS-501 and Rifle also
  have two ways of being taken out. All of a gun's reloads take the same time, and reload times haven't changed.
- Desert Eagle, Machine Pistol, Home-made Pistol: the left hand changes their own magazine and pulls the slide, bolt or
  striker, or lets the slide go. Those parts also move with each shot.
- Sawn-Off: the barrels break open, the shells come out, the hand puts two new ones in and shuts it (or it is flicked
  shut). What is fitted on the barrels goes along. Fixed: the game's pump still showed on it.
- Only you see your own, in first person. The game's Pistol and Shotgun keep the game's reloads.
- The log says "first person: the LMG has 2 draws and 3 reloads to choose from". To drop a version, delete the last
  of a gun's numbered files (guns\lmg\lmg_clips_3.json).
- Everyone in the game needs 0.28.0.

v0.27.2 (22 Dec): the LMG reloads in 5.25 seconds (2.5x the rifle's), and its reload animation is that long too.
- Everyone in the game needs 0.27.2.

v0.27.1 (22 Dec): the LMG reloads in about 8 seconds (it was about 25: 12x the rifle's, now 3.81x).
- Its reload animation is 8 seconds long too, so the hands finish when the reload does. Before, they were done
  after about 5 seconds and the gun sat there for the rest.
- To change it, set both: "reload" under "lmg" in main.gd (x the rifle's) and "length" under "reload" in
  guns\lmg\lmg_clips.json (seconds).
- Everyone in the game needs 0.27.1.

v0.27.0 (22 Dec): the SMG's and the DKS-501's bolts move.
- SMG: reloading and taking it out, the left hand pulls the handle under the rear sight, and the handle and
  the bolt in the side opening go back with it. Both take as long as before.
- DKS-501: after each shot from the hip the gun tips left, the right hand leaves the grip, pulls the bolt
  handle back along its slot and pushes it home. It is done 1.3 s after the shot, just before the next one can
  be fired (1.35 s, as before). Its two clicks now come with it for the shooter.
- Aimed through the scope nothing changes: the gun is hidden there. Let go of aim early and you see the rest.
- Only you see the bolts move, in first person. With the bolts home both guns look the same as before.
- The log says "first person: the bolt is worked by hand after a shot"; if it can't be, it says so and the
  gun rolls as it did before.
- Everyone in the game needs 0.27.0.

v0.26.1 (22 Dec): the LMG's feed cover opens when you reload.
- The left hand flips the cover up, changes the box, lays the new belt in the tray and shuts the cover.
- The rear sight sits on the cover, so it goes up with it, and so does a fitted optic.
- Only you see it, in first person. The gun looks the same as before while the cover is shut.
- lmg.glb is a third smaller (points nothing used are gone).
- Everyone in the game needs 0.26.1.

v0.26.0 (22 Dec): every gun held like the rifle has its own first-person reload and draw: the LMG, the
DKS-501, the AR-15 and the game's own Rifle join the SMG.
- LMG: the left hand works the top of the gun, changes the box and belt, and settles the belt again. (The
  cover opens from 0.26.1.) Taking it out: 0.8 s (was 0.53 s).
- DKS-501 and Rifle: the left hand takes the magazine out, drops out of view and brings a new one up.
- AR-15: the hand brings the new magazine up first, pulls the old one with the same hand and swaps them.
- The AR-15's and DKS-501's magazines used to stay in the gun while reloading; now they move.
- Reloads take as long as before on every gun, and attachments still make them quicker or slower.
- A fitted magazine follows the animation's magazine on these guns. On the AR-15 only one is shown, so
  it changes from the old to the new one as they swap.
- Idle, aiming, firing (and the DKS-501's bolt) and putting a gun away are as before. The Machine Pistol,
  Desert Eagle, Home-made Pistol, Sawn-Off and the game's pistol and shotgun keep the game's animations.
- The log says "first person: the AR-15's own animations: ..." for each gun; if a clip can't be used it
  says why, and the game's plays. The clips: guns\<gun>\*_clips.json, put in by guns\own_clips.gd.
- Everyone in the game needs 0.26.0.

v0.25.0 (22 Dec): the SMG has its own first-person animations (before, it used the rifle's).
- Reload: the left hand takes the magazine out of the grip, brings a new one up and works the bolt. It
  takes as long as before, and attachments still make it quicker or slower.
- Taking it out: the gun swings up and the bolt is pulled. 0.8 s (the rifle's is 0.53 s).
- A fitted magazine follows the magazine in this reload, so it is back in the gun before the bolt is
  pulled (on the other guns it still stays in the hand the whole reload).
- Idle, aiming, firing and putting it away are the game's, as before. No other gun changes.
- The clips are in guns\smg\smg_clips.json ("length" is the seconds each one takes; 0 = as long as the
  game's). The log says "first person: its own animations: ..."; if one can't be used it says why, and
  the game's plays.
- Everyone in the game needs 0.25.0.

v0.24.2 (21 Dec):
- The testing keys are gone (F2, F7, F11, F12 and Shift+U).
- Lighter models: the AR-15, DKS-501, LMG, SMG, their rounds, the muzzle brake, compensator and
  skeleton grip have about half to a quarter of the triangles and smaller textures. They look the same;
  the first draw of a gun no longer stutters as long (it measures the gun's shape once).
- The key hints look for the game's Shoot hint less often while it is hidden (less work each frame).
- The log says the right version; the Workshop id is in mod.json.
- Everyone in the game needs 0.24.2.

v0.24.1 (20 Dec): every bullet in the game (players', gangs', police's, SWAT's, mod guns') flies 5x as
fast, on every player's screen, and lives a fifth as long so its reach is the same. "HEADSHOT" shows on
the shooter's own screen in multiplayer, not only the host's.

v0.24.0 (jo):
- Attachments are kept on each gun, not per gun type. Two LMGs each have their own parts; a new or
  found gun starts bare; a gun you drop, store or hand over takes its parts with it; and each save keeps
  its own (they are saved with the game, on the gun). Your fittings from before move onto the first
  matching gun you hold. A new game in a save slot no longer picks up old fittings.
- Selling a gun to a dealer: its parts go back to your bag first (a used one that wears out, like a
  bottle suppressor, goes in the bin, the same as when you take it off).
- LMG reloads take 12x as long as the rifle's (was 4x).
- Magazine reloads (first person): the magazine leaves the gun when the reload starts and stays in your
  left hand the whole time, then goes back on the gun at the end; the gun's own magazine stays hidden.
  (Without a left-hand bone in the arms, the old ways are used.)

v0.23.0 (jo): Reshape Arms' guns are left alone (the Reshape Arms creator's request).
- Its guns, parts and T menu are its own again: T is Reshape Arms' key, and U on one of its guns
  just says "fit its parts with T". Nothing of this mod fits its guns, and this mod's spread and
  aimed-from-the-barrel changes don't apply to them (Reshape Arms has its own).
- Its suppressor, duty red dot, scout light and vertical grip no longer go on this mod's guns (they
  used its models). Any still fitted in a save come off and go back to your bag as the Reshape Arms
  items you bought, ready for its own guns.
- This mod's parts left on a Reshape gun from 0.19-0.22 go back to your bag.
- "Press U to fit attachments." is on the hover text of every gun the gunsmith works on, and an
  "[U] Attachments" key hint shows while you hold one (not on Reshape Arms' guns).
- UPGRADES, GUN PATHS: "Reset gun paths" can always be bought (even before a path is picked), and
  action cards like it, or HOOD Mod Bridge's "Reshape gear locks" switch (which goes above it), never
  need the card above them (shared add-ons v4 / v5).
- The crafting list can also be shown by another mod (HOOD Mod Bridge puts it on a Crafting tab in
  Reshape UI's inventory, which has no Crafting tab of its own).

v0.22.0 (jo):
- The First Job: "Go to the black market" and "Buy a gun from the arms dealer" are now one step,
  "Craft a Home-made Pistol" (bag, Crafting tab). Tino hands over what it takes (4 Metal Scrap, 2
  Screw Bags, a Gear) and 18 pistol rounds with his $500 and lockpicks, and his lines say to build
  a pistol. A gun you already have still counts. (This patches the game's dialogue file when the
  game starts: patches.json.)
- Prices: the Desert Eagle unlocks for $4,000 ($280 at the black market), the Pistol for $4,000
  ($280).
- "Reset gun paths" now covers every gun path (Reshape Link 1.3 adds a third, RESHAPE).

v0.21.0 (jo):
- New gun: the Desert Eagle, first on the MILITARY path ($8,000; $560 at the black market). 70
  damage (two body hits drop a cop), 7 rounds, slow and it kicks hard. Pistol rounds.
- The game's Pistol moved from MILITARY to HOOD (after the Home-made Kit, still $2,000).
- A home-made start: the Home-made Pistol and every home-made part (Bottle Suppressor, Home-made
  Mag, Laser, Stock and Scope) are unlocked from the start. A new goal, the Home-made Kit (a hammer
  under the Home-made Pistol in HOOD), opens once you have crafted every one of them; until then the
  first gun on both paths (Pistol, Desert Eagle) stays locked. It can't be bought. Taking the Home-made
  Pistol picks no path. (A save that already owns home-made items gets them counted when it loads.)
- Spread: every gun but shotguns has half the spread it had. Aimed in with an optic (one of ours,
  one of Reshape Arms', the AR-15's EOTech or the DKS-501's scope) it is cut to 35% of that again.
  Reshape Arms' guns included.
- Aimed in, shots now leave the barrel you see (the end of a fitted muzzle device, else the gun's
  muzzle), not a point under the camera.
- Reshape Arms 3.1: its PEQ laser has its own tile in the gunsmith (PEQ Laser, on the AR-15 pistol and
  the M&P15 SBR), and the gunsmith picture shows the PEQ and the drum magazine.
- Reshape Arms' guns with nowhere to put a muzzle device (the AR-15 pistol) are no longer offered
  this mod's muzzles (the F7 test kit no longer tries either).
- A Reshape part whose unlock (Reshape Link) isn't bought shows LOCKED in the gunsmith.
- Shared unlock add-ons: unlocks_heists.gd v3 ("craft" goal rows), unlocks_tree.gd v4 (draws them).
  An older copy from another mod (Plate Carriers ships v2 / v3) is upgraded in place.


v0.20.0:
- With Reshape Arms on, its suppressor and its AR-15 pistol's Duty red dot, Scout light and
  vertical foregrip go on this mod's guns and the game's guns too (they are models of their own;
  its pistol red dots, lights and lasers are part of the pistols' slides and frames, so they stay
  on its pistols). They use Reshape Arms' own items, bought at its dealer, so one part fits either
  kind of gun. Their models are read from Reshape Arms' installed files while the game runs. The
  Scout light lights up what you point at. On Reshape's own guns they stay Reshape's.
- On Reshape's guns the gunsmith picture now shows its parts (built from its own model pieces) and
  the bars count them.
- Fixed: since v0.17.3's smooth aiming, the sights of this mod's guns were no longer lined up with
  the middle of the screen when aiming without an optic (the SMG sat too low). They are again.
- Home-made Pistol: held 7 cm further out and a little lower when aimed; its chunky rear block
  filled the view. Any gun's model can set this ("ads_push", "ads_drop" in its "sight").
- The attachment list is now a variable (ATTACHMENTS, built from BASE_ATTACHMENTS) so Reshape's
  parts can be added; Reshape Link 1.0.2 reads it.

v0.19.0: one gunsmith screen for this mod and Reshape Arms (reshape_parts.gd). With Reshape Arms on:
- On Reshape's guns (Glocks, Rugers, S&W SD9, MP9, AR-15 pistol), T or U opens this mod's gunsmith
  screen; Reshape's own T menu stays shut. Each slot lists Reshape's parts and this mod's together,
  and holds one of them: fitting one takes the other off (back to your bag).
- Reshape's slots go into this screen's: muzzle, rail -> Laser, optic, grip, magazine, and a new
  Switch slot (the Glock auto switch; the tile only shows on guns that have one).
- Reshape Arms still fits and saves its own parts (on the gun itself) and gives them their stats;
  the bars show this mod's parts, and a Reshape part's own effect is written under it.
- On Reshape's guns the Magazine slot lists only Reshape's magazines (Reshape Arms sets their size);
  a magazine of this mod's left on one goes back to your bag.
- A Reshape part put on another way (dragged onto the gun in Reshape's inventory) wins its slot:
  this mod's part in that slot goes back to your bag.
- The 3D picture shows this mod's parts; Reshape's show on the gun in your hands.
- Without Reshape Arms nothing changes.
: more climb per shot. Pistols 2.2 degrees (was 1.1), Machine Pistol 1.3, SMG
1.15 (it shared the automatic rifles' 0.6 before), automatic rifles (rifle, AR-15, LMG) 0.7, other
rifles 1.0, shotguns 2.6, slow heavy guns 2.2.

v0.18.0: real recoil, like Reshape Arms' guns, on this mod's guns and the game's guns
(guns/recoil.gd):
- Every shot pushes your aim up (and a little to one side). Aiming takes 25% off. When you stop
  shooting, the aim settles 60% of the way back over a third of a second. The attachments' recoil
  stat scales it, so a brace, a grip or grip tape now really keeps the gun down.
- Every shot adds spread that cools off at 2.5 degrees a second (up to 3 degrees, 5 on automatic
  guns). Aiming takes 40% of it off. This replaces v0.17's sustained-fire curve on automatic guns.
- Crouching tightens the spread by a quarter; walking, running or jumping widens it (less when
  aiming). Shotguns keep their own pellet spread.
- Reshape Arms' own guns keep Reshape's recoil (they already have this), so nothing is doubled.
- A mod gun's profile can set "kick" (degrees of climb per shot) and "heat" (spread per shot).

v0.17.4: with Reshape Arms on, the silencer did nothing (and no attachment changed a shot): Reshape
puts its own script on each player's Combat node, which replaced this mod's. Now this mod's combat
code is rebuilt on top of Reshape's (only its extends line changes), so both work: the log says
"combat: attachments work on top of another mod's combat script (...)".

v0.17.3: F7 (test kit) gives the attachments of one slot that fit the gun in your hand, only into free
bag space; each press moves to the next slot (it used to hand out 39 things and fill the bag). The
Jungle, Extended and Home-made rifle mags are dark like the game's (they were pale grey). With
Reshape Arms: the gunsmith (U) opens after Reshape's T menu, a magazine no longer pokes up into the
gun, Reshape's own magazine stays hidden under ours, and aiming in is spring-smoothed (guns/ads_smooth.gd).

v0.17.2: the Crafting tab no longer makes the inventory sheet too wide (it pushed every inventory
page off to the left); long lines wrap and a locked row's button says "LOCKED $price". "Reset gun
paths" in UPGRADES now shows a reset arrow instead of the "?" box (shared unlocks_tree.gd v3: a row
with "glyph": "reset").

v0.17.1 fixes v0.17.0 not starting at all ("Identifier "def" not declared", main.gd line 6479, in
the new on-glass reticle code). From v0.17.1 every script is checked with Godot 4.7.2 itself against
the game's own scripts before release, not only for syntax.

v0.17.0 is jo's list: two gun paths in UPGRADES, new prices, a Crafting tab in the inventory, own
ammo for the DKS-501 and LMG, flush sights with the reticle on the glass, and more. See "v0.17
(jo's list)" below, which also has every price.

v0.16.1 puts one muzzle device on each of the Sawn-Off's barrels, takes optics off shotguns (any
already fitted are given back), lines grips up with a shotgun's sloping forend, and fixes which tree
the UPGRADES add-on goes on (see "Fixes (v0.16.1)").

v0.16.0 adds the **Headshot Damage** mod, which used to be separate (see "Headshots (v0.16)" below).
Delete the old `HOOD\mods\headshots\` folder when you install this.

v0.14 adds five new guns: the **Machine Pistol**, **Sawn-Off**, **SMG**, **LMG** and the crafted
**Home-made Pistol** (see "New guns (v0.14)" below). From v0.15 each has its own model (see "Gun
models (v0.15)"). v0.15.2 lines their iron sights up over the dot when you aim, moves their
magazines with the reload, and fixes the mod columns missing from the UPGRADES tree (see "Fixes
(v0.15.2)").

From v0.13 this one mod also adds the **AR-15** and the **DKS-501 sniper rifle**, which used to be
separate mods. Your guns, ammo, unlocks and fitted attachments carry over (same item and perk ids).

## Installing (and removing the old gun mods)
1. **Delete these old folders** from `HOOD\mods\` if you have them:
   - `HOOD\mods\ar15\`
   - `HOOD\mods\sniper_rifle\`
   - `HOOD\mods\headshots\` (v0.16.0: Headshot Damage is part of this mod now)
   (If any is left in, its own copy is used instead and the log says "the old stand-alone ... mod
   is still installed": delete it then. The gun paths need the new copies.)
2. Delete the old `HOOD\mods\gun_attachments\` folder too, then unzip gun_attachments.zip into
   `HOOD\mods\`, so you get:
```
HOOD\mods\gun_attachments\main.gd             the mod (starts the two guns too)
HOOD\mods\gun_attachments\mod.json
HOOD\mods\gun_attachments\combat_ext.gd       shots: stats, recoil, fire delay, sound, flash
HOOD\mods\gun_attachments\quiet_flash.gd      smaller or no muzzle flash
HOOD\mods\gun_attachments\attach_window.gd    the gunsmith screen (U)
HOOD\mods\gun_attachments\ui_look.gd          the look of the gunsmith and the Crafting page
HOOD\mods\gun_attachments\crafting_over.gd    Crafting over other mods' inventory screens
HOOD\mods\gun_attachments\guns\laser_look.gd  how lasers look
HOOD\mods\gun_attachments\shop_ext.gd         the dealer's Attachments tab
HOOD\mods\gun_attachments\crafting_tab.gd     v0.17: the inventory's Crafting tab (and crafting_glyph.png, its tile)
HOOD\mods\gun_attachments\key_hints.gd        v0.17: the laser and zoom key hints
HOOD\mods\gun_attachments\unlocks_heists.gd   shared add-on: mod unlocks in UPGRADES
HOOD\mods\gun_attachments\unlocks_tree.gd     shared add-on: the planner's UPGRADES tree
HOOD\mods\gun_attachments\unlocks_dealer.gd   shared add-on: the black market dealer's stock
HOOD\mods\gun_attachments\models\...           every attachment model (muzzle, grip, magazine, laser, stock, optic)
HOOD\mods\gun_attachments\mag_anims.json     the magazines' reload and jam animations
HOOD\mods\gun_attachments\guns\ar15\          the AR-15 (main.gd, ar15.glb, ammo_556.glb, ar15_view.gd, ar15_held.gd)
HOOD\mods\gun_attachments\guns\sniper_rifle\  the DKS-501 (main.gd, sniper_rifle.glb, ammo_338.glb, sniper_view.gd, sniper_held.gd)
HOOD\mods\gun_attachments\guns\mod_gun.gd      v0.14: shared by the five new guns (and mod_gun_view_pistol/rifle/shotgun.gd, mod_gun_held.gd)
HOOD\mods\gun_attachments\guns\icon_style.gd   v0.17: draws the icons in the game's style
HOOD\mods\gun_attachments\guns\lmg\ammo_box_m60.glb   v0.17: the LMG's 7.62 belted rounds (the ammo box)
HOOD\mods\gun_attachments\guns\machine_pistol\, sawn_off\, smg\, lmg\, homemade_pistol\   main.gd (its numbers) and its model (.glb)
HOOD\mods\gun_attachments\headshots\      v0.16: Headshot Damage (main.gd with its settings, headshot_shot.gd)
HOOD\mods\gun_attachments\CREDITS.txt
```
3. Start the game. The log should say "started: Machine Pistol 1.3.0, Sawn-Off 1.3.0, SMG 1.3.0,
   DKS-501 Sniper Rifle 1.2.0, AR-15 1.10.0, LMG 1.3.0, Home-made Pistol 1.3.0, Headshot Damage 1.1.0",
   "Headshot Damage 1.1.0 ready ..." and "Gun Attachments 0.17.4 ready".

## v0.17 (jo's list)
Everything below this section that disagrees with it is older: v0.17 wins.

**Guns and upgrades**
- **Two gun paths** in UPGRADES take the place of WEAPONS and MODDED GUNS. Once you unlock a gun on
  one path, the other path is locked. **GUN PATHS** has "Reset gun paths" ($3,000): it takes back every
  gun unlocked on either path, so you can pick again (nothing else is reset). The game's Pistol,
  Shotgun and Rifle keep their perk ids, so a save keeps what was bought (the Pistol is no longer free).
- **Black market prices follow the unlock price:** a gun costs 7% of its unlock, an attachment 5%
  (rounded to $10). The game's own guns too.

| HOOD path | Unlock | Black market | | MILITARY path | Unlock | Black market |
|---|---:|---:|---|---|---:|---:|
| Home-made Pistol | $500 | crafted (4 metal scrap, 2 screw bag, 1 gear) | | Pistol (game) | $2,000 | $140 |
| Machine Pistol | $9,000 | $630 | | Shotgun (game) | $10,000 | $700 |
| Sawn-Off | $20,000 | $1,400 | | SMG | $20,000 | $1,400 |
| AR-15 | $35,000 | $2,450 | | Rifle (game) | $35,000 | $2,450 |
| LMG | $60,000 | $4,200 | | DKS-501 | $45,000 | $3,150 |

Rounds: the game's pistol rounds and shells as before; 5.56 (AR-15) $3 a round; **.338 Lapua Magnum**
(DKS-501) $8 a round; **7.62 Belted Rounds** (LMG) 1.5x the dealer's rifle-round price (about $4).

**Attachments** (unlock in UPGRADES, then buy at the black market's Attachments tab, or craft):

**MUZZLES** (top to bottom)

| Attachment | Unlock | Black market |
|---|---:|---:|
| Bottle Suppressor | $200 | crafted (1 water bottle, 2 plastic shard) |
| Flash Hider | $2,000 | $100 |
| Muzzle Booster | $5,000 | $250 |
| Shotgun Choke | $3,000 | $150 |
| Compensator | $7,000 | $350 |
| Muzzle Brake | $9,000 | $450 |
| Silencer | $150,000 | $7,500 |

**GRIPS** (top to bottom)

| Attachment | Unlock | Black market |
|---|---:|---:|
| Grip Tape | $3,000 | $150 |
| Hand Stop | $3,000 | $150 |
| Angled Grip | $4,000 | $200 |
| Vertical Grip | $7,000 | $350 |
| Skeleton Grip | $12,000 | $600 |

**MAGAZINES** (top to bottom)

| Attachment | Unlock | Black market |
|---|---:|---:|
| Home-made Mag | $1,500 | crafted (3 metal scrap, 2 circuit wire) |
| Shell Holder | $3,000 | $150 |
| Jungle Mag | $6,000 | $300 |
| Fast Mag | $9,000 | $450 |
| Extended Mag | $14,000 | $700 |
| Drum Mag | $20,000 | $1,000 |
| Twin Drum | $30,000 | $1,500 |

**LASERS** (top to bottom)

| Attachment | Unlock | Black market |
|---|---:|---:|
| Home-made Laser | $400 | crafted (2 metal scrap, 2 electrical component) |
| Laser Pointer | $2,500 | $130 |
| IR Laser | $4,000 | $200 |
| Green Laser | $7,000 | $350 |
| Rangefinder Laser | $2,000 | $100 |

**STOCKS** (top to bottom)

| Attachment | Unlock | Black market |
|---|---:|---:|
| Home-made Stock | $300 | crafted (3 metal scrap, 2 screw bag) |
| Pistol Brace | $2,000 | $100 |
| Folding Stock | $4,000 | $200 |
| Skeleton Stock | $6,000 | $300 |
| Recoil Pad | $6,000 | $300 |
| Heavy Stock | $9,000 | $450 |
| Precision Stock | $13,500 | $680 |

**OPTICS** (top to bottom)

| Attachment | Unlock | Black market |
|---|---:|---:|
| Home-made Scope | $1,000 | crafted (2 metal scrap, 2 plastic shard) |
| Reflex | $5,000 | $250 |
| Red Dot | $7,500 | $380 |
| Holographic | $9,000 | $450 |
| ACOG | $12,000 | $600 |
| Sniper Scope | $16,000 | $800 |

**Crafting tab** (in the inventory, next to the game's tabs; a hammer-and-wrench tile)
- Crafted things (the bottle suppressor, home-made mag, laser, stock and scope, and the Home-made
  Pistol) are made here once unlocked, not at a crafting bench any more. Each row shows what it
  needs (red when you are short) and how long it takes; CRAFT starts it, the button counts down, and
  the item goes in your bag (or at your feet if the bag is full). Locked rows say "LOCKED - UPGRADES $X".
- In co-op the host checks the unlock and the items and takes them, so it can't be cheated.

**LMG**
- Heavy stock only: fitted and locked from the start (the skeleton stock no longer fits).
- Reloads 4x slower; aims in 20% slower than before; the angled grip now sits flush under it.
- **Own ammo, "7.62 Belted Rounds"** (item `ammo_762_belt`, stack 200), unlocked with the LMG and sold
  right after it. Its model is ONLY the 100-round ammo box from the low-poly M60 model (box, rounds
  and links, with new textures; none of the gun's meshes or textures). Rifle rounds no longer fit it:
  rounds already in its magazine stay.

**Other guns**
- **AR-15:** only the ACOG fits (2x or 4x: press V while aiming); its EOTech and magnifier are taken
  off while the ACOG is on. Tooltip: "with a toggleable holo sight".
- **DKS-501:** fires the **.338 Lapua Magnum** (new round model; same item id `ammo_308`, so rounds
  you have carry over). Tooltip: "with a toggleable scope".
- **Sawn-Off:** its shell holder is a two-shell card and reloads 40% quicker.
- **SMG:** no grips; sights sit on its top rail over the iron sights (which are taken off); stocks
  line up with its own stock (same place and length, and its own stock is hidden).
- **Home-made Pistol:** the reflex no longer sits too high (it sits on the slide).

**Sights**
- When a sight is fitted the gun's iron sights are taken off and the sight sits flush on the rail
  (no gap, nothing poking through), on every gun.
- The reflex, red dot and holographic draw their reticle on the sight's glass, not on your screen.
  Scopes still fill the screen.

**Shooting**
- **Hip fire:** the DKS-501 is close to useless from the hip; the LMG is bad too, but less so.
- **Sustained fire:** holding the trigger widens the spread, quickly at first and then levelling off,
  up to 2.5x. Not on the pistol, the DKS-501 or either shotgun.

**Key hints**
- A laser shows "[L] Laser off" / "Laser on" above the game's Shoot hint, and an ACOG "[V] Zoom in" /
  "Zoom out", in the game's own style.

**Death**
- When you die and lose a gun, its fitted attachments are lost with it (a message says so), except on
  Easy, where you lose nothing.

**Look**
- Every shop and bag icon this mod draws now looks like the game's: guns and attachments face left,
  muzzle a little down, with small chunky pixels and muted colours; ammo is bright with a black outline.

## What this mod declares (v0.15.1 to v0.37.0)
v0.37.0: writes user://gun_attachments_player.json (yours, for every save); see declares in mod.json for the rest.
v0.24.0: patches.json changes two more game scripts (both optional): inventory.gd, adding "ga_fit" to the
per-item fields the game saves and carries (Inventory.INSTANCE_KEYS), and npc.gd, where selling starts by
calling this mod's before_sell (parts back to the bag). user://gun_attachments.json is still read for
fittings from before 0.24 and written with what hasn't moved onto a gun yet.
v0.23.0: no new files, patches or built code. Reshape Arms' files are no longer loaded (see v0.20.0 below),
its T key is no longer turned off (v0.19.0 below), and only has_attachments / _base_of are asked of its gun
manager. main.gd new_craft_page() hands another mod a new copy of this mod's own crafting page.
v0.22.0: patches.json patches res://scripts/quests/quest_dialogue.gd when the game starts (Tino's First Job
talk: what he hands over, his toast and two lines; four find/replace patches, all optional), and main.gd
changes the First Job quest in the game's QuestCatalog.QUESTS while the game runs (one step instead of two).
Declared under hidden_code.
v0.21.0: reads its own guns\deagle\ folder; with Reshape Arms on, reads whether its guns' held scenes
have a Muzzle node (the scene's node list, nothing made). The Home-made Kit marks ("hmu_made:<item>") are
kept in the game's own unlock list, saved in the game's save. No new code is built at run time.

mod.json now lists, under "permissions" and "declares", everything the mod does outside the game's
own data folder and any code it builds while running, so Mod Guard's questions match what it says.

**Files ("files")**
- Reads its own folder `HOOD\mods\gun_attachments\` (scripts, .glb models, from v0.16.1 also
  `models\muzzle\sawn_off\`, mag_anims.json, the unlock add-ons and `headshots\`), found through the
  folder the mod loader gives it.
- The bundled AR-15 and DKS-501 also look in `HOOD\mods\ar15\` or `HOOD\mods\sniper_rifle\`
  beside the game's .exe (OS.get_executable_path) as a fallback when loading their own scripts.
- Writes only `user://gun_attachments.json` (your fitted attachments, and from v0.16.1 any taken off
  because they no longer fit, until they are back in your bag), which is inside the game's own data
  folder. Nothing else is written, deleted or sent anywhere. v0.17: when a gun is lost on death (not
  on Easy) its attachments are taken out of that same file.
- v0.17 reads only more files from its own folder: `crafting_glyph.png` (the Crafting tab's tile
  picture), `crafting_tab.gd`, `key_hints.gd`, `guns\icon_style.gd` and the new models
  (`guns\lmg\ammo_box_m60.glb`, `guns\sniper_rifle\ammo_338.glb`,
  `models\magazine\mag_shell_holder_2.glb`). Nothing outside the mod folder is read.
- v0.17.3 reads one more file from its own folder: `guns\ads_smooth.gd` (smooth aiming), loaded by
  the gun views. It reads no other mod's files or nodes; no new code is built while running.

**Code built while running ("hidden_code")**
- `main.gd` `_shop_ext_for`: when another mod has already put its own script on the shop window,
  it builds a copy of `shop_ext.gd` at run time (GDScript.new and .source_code) with only the
  `extends` line changed to point at that mod's script, so both mods keep working.
- `main.gd` `_ext_for` (v0.15.2, v0.16.1): when the planner's own UPGRADES tree (the one its window
  keeps in `_perk_view`) has a script built on the game's PerkTreeView (rather than PerkTreeView
  itself), it builds a copy of `unlocks_tree.gd` at run time (GDScript.new and .source_code) with
  only the `extends` line changed to point at that script, so the mod columns show there. A store's
  upgrade tree (ShopPerkTreeView) is left alone.
- Shipped .gd files are put onto game nodes with set_script (combat_ext.gd, the unlock add-ons,
  the gun views, and from v0.16.0 `headshots\headshot_shot.gd` on the host's bullets). All of that
  code is in this folder as plain text. Headshots builds no code while running.
- `main.gd` `_check_combat` (v0.17.4): when another mod (e.g. Reshape Arms) has put its own script,
  built on the game's CombatController, on a player's Combat node, it builds a copy of
  `combat_ext.gd` at run time (GDScript.new and .source_code) with only the `extends` line changed to
  point at that script, so both mods' combat code runs.
- Visual shaders are built from text in the shipped scripts (Shader.new and .code): `main.gd`
  RETICLE_SHADER (the scope picture; from v0.35.0 these are all in guns/scope_look.gd: GLASS, RETICLE and SCOPE), from v0.17 GLASS_RETICLE_SHADER (the reticle on a reflex, red
  dot or holographic sight's glass), and the DKS-501's scope shader. They only draw pixels; each is
  marked `# DECLARED` where it is built.
- v0.17 Crafting tab: adds a page and a tile to the game's inventory window. The tile is made from
  the game's own tile script, so no code is built. Crafting is checked and done by the host.

- v0.18.0 (files): reads one more file from its own folder, `guns/recoil.gd` (real recoil), preloaded by
  `main.gd`. It changes the local player's look angles (`set_look_angles`) after each shot; nothing is
  written or sent.

- v0.19.0 (reads another mod's nodes; v0.23.0 cut this back to has_attachments and _base_of only): with Reshape Arms on, `reshape_parts.gd` finds Reshape Arms'
  gun manager through the player's Combat node and calls the functions its own T menu uses
  (`att_get`, `att_set`, `att_owned`, `slot_opts`, `has_attachments`, `_base_of`, its kits'
  `part_name` and its menu's `_caption`), reads its `ATT_SLOTS` and `SLOT_OPTS` constants and the
  `gk_` items' names and icons, and turns its T menu's key handling off while this mod runs (back on
  when this mod stops). Reshape Arms' files are not read or changed; nothing is written or sent.

- v0.20.0-0.22.0 only, removed in v0.23.0 (read another mod's files): with Reshape Arms on, `reshape_parts.gd` loads these files of
  Reshape Arms' installed folder (`res://mods/reshape_arms/`) to show its parts: its model scripts
  (`glock19_supp_lib.gd`, `ar15p_lib.gd`, and for the gunsmith picture the variant scripts its own
  `_lib()` names), which read its .glb files, and `gun_stats.gd` (its part stats, for the bars). It
  uses Reshape Arms' `gk_supp`, `gk_duty`, `gk_scout` and `gk_vfg` items. Nothing of Reshape Arms is
  copied into this mod, changed or written.

## Headshots (v0.16)
Bullets that go through a person's head do extra damage. This was the Headshot Damage 1.0 mod; it
now ships in `headshots\` and Gun Attachments starts it. Only shots fired by players count (police
and NPC headshots on you stay off), and "HEADSHOT" flashes under the crosshair.

| Gun | Head multiplier | Base damage, body -> head | Hits on a 90 hp cop, body -> head |
|---|---|---|---|
| Pistol (game) | x1.5 | 42 -> 63 | 3 -> 2 |
| Rifle (game) | x1.5 | 24 -> 36 | 4 -> 3 |
| AR-15 | x1.5 | 32 -> 48 | 3 -> 2 |
| Shotgun (game) | x1.0 (per pellet, no bonus) | 25 x7 | no change |
| DKS-501 | x1.5 | 130 -> 195 | 1 -> 1 (one head shot drops 180 hp SWAT) |
| Machine Pistol | x1.5 | 20 -> 30 | 5 -> 3 |
| SMG | x1.5 | 19 -> 28.5 | 5 -> 4 |
| LMG | x1.25 | 36 -> 45 | 3 -> 2 |
| Home-made Pistol | x1.5 | 30 -> 45 | 3 -> 2 |
| Sawn-Off | x1.0 (per pellet, like the shotgun) | 24 x9 | no change |

The LMG gets a smaller bonus because it already fires heavy rounds fast; x1.25 still takes a cop
from 3 hits to 2. Attachments that change damage (the silencer's x0.95, for example) apply first,
then the head multiplier.

**Settings** are at the top of `headshots\main.gd` (save and restart the game): `GUN_MULT` per gun
id (the table above), `TYPE_MULT` for any other gun by type (pistol, rifle = automatic, shotgun),
`NPC_SHOTS`, `HITS_ON_PLAYERS`, `HEAD_HITBOX` (the top of the head can be hit: the game's body
hitbox stops at 1.72 m while heads reach 1.86 m), `HEAD_SIZE`, `SHOW_TEXT`, `LOG_HEADSHOTS` and
`ENABLED`. About 6 s after loading, the log lists every gun's multiplier ("headshot multipliers:
..."). In co-op only the host needs it (the host decides all damage).

If the old `HOOD\mods\headshots\` folder is still installed, its copy runs instead (with the old
numbers, so the new guns just follow their type) and the log says "the old stand-alone Headshot
Damage mod is still installed": delete that folder.

## New guns (v0.14)
All five fire the game's own rounds. Each uses the game gun it is built on for its arms and
animations in first person, with its own model (v0.15). Prices: see "v0.17 (jo's list)" (from v0.17
the LMG has its own rounds). Their numbers are at the top of each `guns/<gun>/main.gd`.

| | Pistol (game) | Home-made Pistol | Machine Pistol | SMG | Rifle (game) | LMG | Shotgun (game) | Sawn-Off |
|---|---|---|---|---|---|---|---|---|
| Built on | | pistol | pistol | rifle | | rifle | | shotgun |
| Rounds | pistol | pistol | pistol | pistol | rifle | 7.62 belted (v0.17) | shells | shells |
| Damage | 42 | 30 | 20 | 19 | 24 | 36 | 25 x7 | 24 x9 |
| Shots/s | 6.7 (semi) | 3.1 (semi) | 16.7 (auto) | 15.4 (auto) | 11.1 (auto) | 10 (auto) | 1.05 | 4.5 (2 barrels) |
| Magazine | 12 | 6 | 20 | 32 | 30 | 100 | 6 | 2 |
| Range | 42 m | 26 m | 30 m | 38 m | 60 m | 70 m | 35 m | 16 m |
| Spread | 1.6 deg | 3.2 deg | 3.4 deg | 2.6 deg | 2.2 deg | 2.8 deg | 1.06 deg | 2.6 deg |
| Handling | | jams 1 shot in 8, recoil +15% | recoil +60% | recoil -15%, aims in 10% faster | | recoil +25%, aims in 35% slower, walk 15% slower with it out | | recoil +30% |
| Hits to drop a cop (90) | 3 | 3 | 5 | 5 | 4 | 3 | | |
| Get it (v0.17) | unlock $2,000, dealer $140 | unlock $500, then crafted | unlock $9,000, dealer $630 | unlock $20,000, dealer $1,400 | unlock $35,000, dealer $2,450 | unlock $60,000, dealer $4,200 | unlock $10,000, dealer $700 | unlock $20,000, dealer $1,400 |

- **Home-made Pistol:** v0.17: unlocked first on the HOOD path ($500), then made in the inventory's
  Crafting tab: 4 Metal Scrap + 2 Just Screws + 1 Gear, 4 seconds. Not sold. A jam works like the home-made
  magazine's: nothing fires and the gun stops for 0.9 s ("Jammed!"), no round lost. With a home-made
  magazine on too, the jams add up (1 in 8 + 1 in 10).
- **Sawn-Off:** both barrels go off back to back (0.22 s apart), then it needs reloading. Shotgun
  pellets, so no headshot bonus.
- **SMG:** its item id is `ga_smg` (and its unlock `weapon_ga_smg`): the game keeps "SMG" (coming soon)
  in WEAPONS for its own.
- **Handling** is the gun's own and stacks with attachments (a grip's -20% recoil on the Machine
  Pistol's +60% gives +28%). The gunsmith's bars include it; its lines say "The gun itself: ...".
- **Attachments:** every slot as for its kind (pistol, rifle, shotgun), except: Sawn-Off: no stock
  (it was sawn off) and only the shell holder as a magazine (two barrels). SMG: optics reflex, red
  dot, holographic, home-made scope; stocks folding, recoil pad, skeleton, home-made. LMG: no
  magazine (its own 100-round box); optics reflex, red dot, holographic, ACOG, home-made scope.
- **Dealer:** Machine Pistol and SMG after the pistol rounds, Sawn-Off after the shells, LMG after
  the AR-15 and DKS-501 at the end of the rifle rows.
- **Sounds:** the game picks a gun's shot sound by type: the Machine Pistol and SMG (full-auto)
  sound like the rifle, the Sawn-Off like the shotgun, the Home-made Pistol like the pistol.

## Fixes (v0.16.2)
- **UPGRADES, again:** jo's v0.16.1 logs never showed the planner's UPGRADES tree at all. The
  mod now also watches the planner window itself from when it appears, and adds the mod columns to
  its UPGRADES tree as soon as that exists, even if it was made in a way the checks below missed.
  When you open the planner the log says "UPGRADES: planner window found (...)", then one of:
  - "UPGRADES tree (family perks): shared unlocks add-on installed" (added it), or
  - "UPGRADES tree (family perks): has the shared unlocks add-on (installed by this or another mod)".
  If neither line shows up after you open UPGRADES, please send `godot.log` (copy it after you
  close the game, so it has the whole session).

## Fixes (v0.16.1)
- **Sawn-Off muzzles:** the muzzle brake, silencer and shotgun choke were one device on a single
  centre line, so on the side-by-side barrels they sat between the two bores. Each now has its own
  Sawn-Off build (`models\muzzle\sawn_off\`): one device on each barrel, sized to the barrel (its
  collar 0.4 mm over the barrel's outside) and cut where the pair meets in the middle, so nothing
  overlaps or floats. The flash comes out of the front of the pair. The **bottle suppressor no longer
  fits the Sawn-Off**: two bottles side by side won't go on barrels 27 mm apart. One already fitted is
  given back (below).
- **No optics on shotguns:** the Red Dot, Holographic and Home-made Scope no longer fit shotguns (the
  game's shotgun and the Sawn-Off); no optic fits a shotgun now. An optic that was already on one is
  taken off when your save loads and given back to you a second later (it goes in your bag, or drops at
  your feet if the bag is full): "+Taken off (no longer fits that gun) and given back: Red Dot". Until it
  is back it is kept in `user://gun_attachments.json`, so quitting first doesn't lose it.
- **Grips on shotguns:** a shotgun's forend slopes up a little towards the muzzle (the Sawn-Off's by
  3.3 degrees), and grips used to follow the barrel line, leaving a wedge-shaped gap of 3 to 5 mm at
  the front. On shotguns a grip now follows the forend's underside, flush along its whole top (log:
  "sawn_off: angled_grip follows the underside's slope, 3.3 deg (held)"). Where the underside isn't
  straight enough to follow (a step or a trigger guard), or slopes more than 12 degrees, the grip stays
  on the barrel line as before. GRIP_TILT_SHOTGUN false at the top of main.gd turns this off.
- **UPGRADES tree:** the tree jo's log named (`shop_perk_tree_view.gd`) is a store's upgrade tree,
  built when the game starts, not the family perks; the family tree is built when you open UPGRADES.
  The mod now finds that tree through the planner window itself (the tree it keeps as its perk view),
  whatever its script, and adds the MODDED GUNS and attachment columns there. Store upgrade trees are
  left as they are. After opening UPGRADES the log says one of these:
  - "UPGRADES tree (family perks): shared unlocks add-on installed" (this mod added it), or
  - "UPGRADES tree (family perks): already has the shared unlocks add-on (installed by another mod)", or
  - "... could not be extended ..." (please send the log).
  "a perk tree that isn't the planner's (...) was left as it is" is the store tree and is expected.

## Fixes (v0.15.2)
- **Sights over the dot:** aiming now lines each new gun's own iron sights up over the middle of the
  screen, like the AR-15's EOTech: once you have been aimed in and still for a moment the line from
  its rear sight to its front sight is measured and the aim pose moved and turned onto it (log, for
  example: "sight: lined up the LMG's sights (turned ... deg, moved ... m)"). The dot sits on the tip of
  the front post: Machine Pistol and Home-made Pistol on their notch sights, SMG and LMG through
  their rear peeps, the Sawn-Off along the top of its barrels from the notch on its top lever. With
  an optic fitted, the optic lines itself up instead (as before). SIGHT_RAISE at the top of
  `guns/mod_gun.gd` moves the sights up or down in your view; ALIGN_SIGHT false turns it off.
- **Magazines in the reload:** each model's own magazine now moves with the first-person reload: on
  the gun's magazine bone where the game's gun has one (the rifle: SMG and LMG), otherwise in the left
  hand from when it takes the magazine until it puts it back (the pistols). Log: "first person: the
  magazine follows the reload ...". The Sawn-Off loads shells, so it has no magazine to move. A
  magazine attachment still replaces the model's own and follows the reload by itself.
- **Home-made Pistol:** its front sight is now a filed blade on a welded foot on the hose clamp, tall
  enough to be level with the rear notch, and the rear notch ears are 2 mm lower. Before, the front
  tab was so much lower than the rear that the gun would have tipped up about 5 degrees when aimed.
- **UPGRADES tree:** in HOOD 0.14.38 the tree on the UPGRADES screen wasn't getting the shared
  unlocks add-on, so it showed only the game's own columns: no MODDED GUNS and no attachment columns.
  The add-on now goes onto any tree built on the game's PerkTreeView (the store's upgrade trees are
  left alone). Log: "planner's UPGRADES tree: shared unlocks add-on installed". If the tree still
  has no mod columns, the log has a line starting "UPGRADES:" that names the tree's script: please
  send it.

## Gun models (v0.15)
| Gun | Model | Size |
|---|---|---|
| Machine Pistol | "CZ Sa. 361 Skorpion" by Tuuttipingu (CC-BY-4.0); its wire stock is left off, since it's held one-handed like a pistol (the pistol brace is its stock) | 27 cm |
| SMG | "TPM SMG" by TORI106 (CC-BY-4.0), stock out | 53 cm |
| Sawn-Off | "Old Sawed-Off Double Barrel Shotgun" by Evan Petrov (CC-BY-4.0) | 56 cm |
| LMG | "LMG" by DJMaesen (CC-BY-4.0), with its box and belt | 1.01 m |
| Home-made Pistol | made for this mod: a rusty welded-scrap receiver, a steel water-pipe barrel in a hex pipe coupling with a hose clamp, a filed blade front sight and a notch rear sight, a bent-rod trigger guard, a cocking knob, a wooden grip wrapped in duct tape, a tin box magazine, "DIY" scratched on the side | 22 cm |

- **The game's look:** the four downloaded models keep only their colour pictures, cut to 256 px and
  16 colours; the home-made pistol uses 64 px, 16-colour textures like the mod's other home-made
  parts. All are drawn with the game's own gun shading.
- **Real size:** each is in metres at its real size. In your hands it sits with its grip where the
  game's guns have theirs and its barrel on their line. In first person the game gun it's built on
  is measured on the arms and hidden, and the model goes on in its place, grip to grip, on the same
  barrel line (log: "first person: fitted to the game's pistol (...)"). The arms are the game's own,
  so the left hand stays where it holds the game's gun (on the shorter SMG and Sawn-Off it can be in
  front of the gun's own grip).
- **Icons:** the shop and bag icons are drawn from the models when the game starts ("icon: rendered
  the ...").
- **Attachments** go on the models: muzzles at their muzzles, a magazine in place of the model's own
  "Magazine" part, grips and stocks from the models' shapes.
- **Nudging:** if one sits wrong in first person, FP_OFFSET and FP_SCALE_MULT at the top of
  `guns/mod_gun.gd` move or size all five; HELD_OFFSET does the same in the hand.

## UPGRADES tab: gun paths (v0.17)
- **HOOD** (where WEAPONS was): Home-made Pistol, Machine Pistol, Sawn-Off, AR-15, LMG.
- **MILITARY**: Pistol, Shotgun, SMG, Rifle, DKS-501.
- **GUN PATHS**: Reset gun paths. Unlocking a gun on one path locks the other until you reset.
- The attachment columns (MUZZLES, GRIPS, ...) follow. Prices: see "v0.17 (jo's list)".

## How to get and fit them
1. Unlock each attachment in the planner's UPGRADES tab, in the **MUZZLES**, **GRIPS**,
   **MAGAZINES**, **LASERS**, **STOCKS** and **OPTICS** columns (after the gun paths), with money from
   the family bank. Each one needs the one above it first. v0.17: the home-made attachments (bottle
   suppressor, home-made mag, laser, stock and scope) are unlocked too, then made in the inventory's
   **Crafting tab**; they aren't sold.
2. Buy it from the black market dealer, on the new **Attachments** tab (next to Guns). A row of
   buttons on that page picks the kind: All, Muzzles, Grips, Magazines, Lasers. Until it is
   unlocked it shows LOCKED, like the game's guns.
3. With a gun in hand, press **U** to open the gunsmith screen:
   - the gun in the middle (drag it to turn it), a box for each slot around it;
   - click a slot, then click an attachment to fit it. It leaves your bag and goes on the gun.
   - click the fitted one, pick None, or right-click the slot to take it off: it goes back to your
     bag (or on the ground if the bag is full);
   - the bars at the bottom left show the gun's stats: white is the bare gun, green is better and
     red is worse with what is fitted. Hover an attachment to see what it would do.
   - **Grip Tape** has its own box (left side). The **Grip** box only opens once grip tape is on
     ("Fit grip tape first"): grips go on over the tape. With a grip on, the grip's stats count
     and the tape's -10% recoil doesn't. Taking the tape off takes the grip off too.
   - **Laser**: with a laser fitted that everyone can see, a row of colours appears under the
     list (red, green, blue, purple, yellow, white); click one to change it, free.
   - The bars now include **Aimed** (accuracy while aiming with right mouse) next to Accuracy
     (from the hip).
   - Optic and Stock show "Coming soon".
4. Fitted attachments show on the gun everywhere: first person, in your hands (third person and
   to other players), on your back or hip when the gun is put away, and in the gunsmith.
   Attachments are 25% bigger than in v0.4 (SIZE_MULT 1.25); the part that slides over the barrel
   stays the same length, so they don't reach further back onto the gun.
5. Attachments stay on that gun (yours, for that kind of gun) and are saved when the game saves.
   If you quit without saving, the fitting is undone along with your bag.

**Holding guns by their grip (third person, experimental):** each gun is moved in the hand so the
right hand sits on its pistol grip, found from the gun's shape (only the position changes, never
the gun's angle or size). HOLD_BY_GRIP at the top of main.gd switches it on or off. Guns whose maker already set a hand
position (tp_hold_offset / hand_offset), long guns with no pistol grip, and anything the grip finder
isn't sure about are left as the game holds them; the log says "<gun>: held by its grip" for each.
The left hand isn't moved: the game's animations have no hand-placement (IK) to plug into.

## Muzzle attachments
| | Silencer | Muzzle brake | Flash hider | Compensator |
|---|---|---|---|---|
| Fits | pistol, shotgun, rifle | pistol, shotgun, rifle | rifle | rifle |
| On the Sawn-Off (v0.16.1) | one on each barrel | one on each barrel | - | - |
| Shot volume | 25% | 125% | 105% | 115% |
| People (NPCs) hear it | never | 25% further | 5% further | 15% further |
| Police hear it | never | 25% further | 5% further | 15% further |
| Range | -5% | - | - | -10% |
| Bullet spread | +8% | -25% | - | -20% |
| Recoil (camera kick) | - | +5% on automatic guns (rifle, AR-15...) | -15% | -20% |
| Damage | -5% | +5% | - | - |
| Fire delay | - | +0.05 s (+0.02 s on automatic guns) | - | - |
| Muzzle flash | 15% (small) | normal | none | normal |

| | Shotgun choke | Muzzle booster | Bottle suppressor |
|---|---|---|---|
| Fits | shotgun (Sawn-Off: one on each barrel) | pistol, rifle | pistol, shotgun, rifle (not the Sawn-Off, v0.16.1) |
| Shot volume | - | 110% | 50% |
| People (NPCs) hear it | - | 10% further | within half the usual range |
| Police hear it | - | 10% further | within half the usual range |
| Range | +10% | - | -5% |
| Spread | -30% (pellets) | -5% | +10% |
| Damage | -5% per pellet | - | - |
| Fire rate | - | pistol +15%, rifle +7% | - |
| Recoil | - | pistol +15%, rifle +10% | - |
| Muzzle flash | normal | normal | 50% |
| Wears out | - | - | after 30 shots |

**Bottle suppressor:** v0.17: unlocked ($200), then made in the inventory's Crafting tab: 1 water
bottle + 2 plastic shards, 2 seconds. It falls apart after 30 shots (the gunsmith shows the shots left). Taken
off before its first shot it goes back in your bag as new; taken off after that it goes in the bin.
(From v0.17 it is no longer made at a crafting bench.)

## Grips
| | Hand stop | Vertical | Angled | Skeleton | Grip tape |
|---|---|---|---|---|---|
| Fits | pistol, shotgun | rifle (AR-15 too) | rifle, shotgun | rifle, shotgun | every gun (grips need it first) |
| Recoil | -8% | -20% | -10% | +5% | -10% |
| Bullet spread | -5% | +5% | -10% | +5% | - |
| Reload time | - | - | -5% | -5% | - |
| Fire rate | - | - | -10% | +10% (rifle 0.09 -> 0.082 s) | - |

Grips go under the barrel, 30% of the gun's length back from the muzzle (GRIP_AT), found from the
gun's own shape, and are moved along the barrel if a magazine, trigger guard or pump would be in
the way; the AR-15 has its spot set in its profile. Grip tape has its own **Grip Tape** slot and
fits every gun (v0.8); a grip can only go on over it, and then the grip's stats replace the tape's.
Grip tape has no model (it's tape on the gun's grip). A grip fitted before v0.8 without tape stays
on until you take it off. A quicker reload also plays the reload animation faster.

Unlock order and prices: see "v0.17 (jo's list)". They are constants at the top of main.gd
(ATTACHMENTS, UNLOCK_ORDER).

**AR-15:** its own weapon here. Its built-in suppressor always counts as a silencer (free): 25%
volume, neither people nor police hear it, -5% range, +8% spread, small
flash. Its Muzzle box shows "Silencer (built in)" and can't be changed.

Notes:
- Game guns for reference: pistol 42 damage / 42 m / 1.6 deg spread, rifle 24 / 60 m / 2.2 deg,
  shotgun 25 x7 pellets / 35 m / 1.06 deg. Spread never goes under 0.51 deg on a single-bullet gun,
  because the game makes anything under 0.5 deg perfectly accurate.
- Silenced shots (silencer, and the AR-15's built-in one): no NPC or officer hears them and they never
  count as gunfire for the police chase. People can still react to what they see, like being hit.
- Louder shots: people and police further away also hear them (muzzle brake 25%, compensator 15%,
  flash hider and muzzle booster 10%). Police from shotguns with a brake are capped at 34 m (the
  game's own shotgun hearing range).

## Look (v0.7)
All models are low-poly and use the game's own pixel shading (RetroStyle) and 64 px textures, like
the game's guns. The home-made ones (muzzle booster, shotgun choke, hand stop, bottle suppressor)
pick up the game's metal, plastic and cloth textures; the downloaded ones keep their own pictures,
cut to 64 px and 16 colours. The muzzle booster was rebuilt here after andwary's model (vents, latch
and buttons). GAME_LOOK = false at the top of main.gd shows the models' own colours instead.

## Look (v0.12)
Every model made for this mod (muzzle booster, shotgun choke, hand stop, bottle suppressor, all
magazines, lasers, stocks and optics) was rebuilt with its own 64 px, 16-colour textures in the
game's style: brushed and anodised metal, stippled plastic, ribbed rubber, knurling, rust, tin and
duct tape. They also gained detail: chamfered edges, screws and bolts, knurled turrets with caps,
sling points, lightening cuts, butt pads with moulded ribs, and small printed markings (LASER, IR,
2X, 4X, 8X, ...). Shapes, sizes, mounting points, laser emitters and optic eye lines are the same as
before, so everything fits where it did. The magazines from notcplkerry keep their shape and got the
same textures. The downloaded muzzles and grips are unchanged.

## Balance pass (v0.12.1)
Muzzle brake: spread -25% (was -40%), damage +5% (was +10%). Flash hider: recoil -15% (was -10%),
shots 5% louder (was 10%). Angled grip: reload -5% (was -15%), fire rate -10% (was -7%). Skeleton
grip: recoil +5% (was +15%). Jungle mag: the flip takes 40% of a reload (was 25%). Twin drum: reload
+40% (was +50%), no extra recoil. Green laser: aiming spread -15% (was -25%), noticed 15% sooner
(was 10%). Rangefinder: range +20% (was +10%), aiming spread -10% (was -5%). Precision stock: now 15%
slower aiming in. Heavy stock: recoil -30% (was -20%), spread -10% (was -5%). Sniper scope: aiming
spread -20% (was -25%). Red dot: aiming spread -10% (was -5%). The tables below show the new values.

v0.12.2: the reflex is the quick sight (aiming in 10% faster, aiming spread -5%) and the holographic
the accurate close-range one (aiming spread -15%, hip spread -5%, aiming in 5% slower).

v0.12.3: the fast mags' pull loops lie flat along the bottom of the magazine (flush with it) and
come out at the back; the jungle mag's tape bands stick out the same amount on every outer side.
v0.12.4: the rifle fast mag's base pad and pull loop follow the tilt of the PMAG's floorplate (14.5 deg).
v0.12.5: both fast mags' pull loops have their hook back: past the back edge the loop turns down and in.

v0.12.6: muzzle brake adds 0.02 s between shots on automatic guns (0.05 s on others). ACOG: range +10%
(was +5%), aiming in 10% slower (was 15%). Laser pointer: police and gang members notice you 5% sooner.

## Magazines (v0.8)
| | Extended | Drum | Twin drum | Fast mag | Jungle mag | Shell holder | Home-made |
|---|---|---|---|---|---|---|---|
| Fits | pistol, rifle, shotgun | rifle, shotgun | rifle | pistol, rifle | pistol, rifle | shotgun | pistol, rifle |
| Rounds (pistol 12 / rifle 30 / shotgun 6) | +40%: 17 / 42 / 9 | x2: - / 60 / 12 | 100 (rifle) | same | same | same | +25%: 15 / 38 |
| Reload time | +10% | +30% | +40% | -30% | every 2nd reload 40% of the time | -20% | - |
| Recoil | - | - | - | +5% | +5% | +5% | - |
| Spread | - | +5% | +10% | - | - | +5% | - |
| Other | | | | | | | 1 shot in 10 jams |

- Rounds are rounded up. A mod gun with a different magazine gets the same share more.
- **Home-made mag:** v0.17: unlocked ($1,500), then made in the inventory's Crafting tab: 3 metal
  scrap + 2 wire, 3 seconds. When a shot jams, nothing fires, the gun stops for 0.9 s while you clear it ("Jammed!"),
  and no round is lost.
- **Jungle mag:** two magazines taped together. Reloads alternate: a normal one (a fresh pair), then
  a quick flip to the other magazine that takes 40% of the time.
- **Taking a magazine off** (or fitting a smaller one): rounds over the new size go back in your bag.
- **Models:** the extended (quad stack) and drum (D60) rifle magazines are from your upload; the
  fast, jungle and home-made rifle magazines are built on its PMAG and STANAG bodies; everything
  else is made for this mod. The shotgun's extended mag is a tube extension at the front of its
  tube, the shell holder sits on the side of the receiver, and its drum goes under the receiver.
- **Where they go:** the mod looks for the gun's own magazine (a part named "mag..." or, in first
  person, the vertices of a "mag" bone), puts the new one in its place at the same size and hides
  the gun's own. If the gun has no such part, it is placed from the gun's shape: on a rifle, the
  deepest part hanging under the gun in front of the pistol grip is its magazine; the new one is
  sized to it, and the gun's own magazine is cut out of the gun's model (v0.8.1), on the gun in
  your hands, on your back and in the gunsmith. A pistol's magazine goes at the grip's bottom (the
  grip itself is never cut). The log says which: "magazine fitted over the gun's own" or "placed
  from the gun's shape", and once per gun lists its parts ("rifle (held) parts: ...") and, in first
  person, its bones, so a gun it gets wrong can be looked at.
- **v0.8.1:** the magazine's size was worked out once per gun and shared by the gunsmith and the
  gun in your hands, which are drawn at different sizes, so one of them got it too small. Each
  copy now sizes it for itself.
- **Animations:** each magazine plays its own reload (drop out, new one in; drums rock in; the
  jungle mag flips; the shell holder empties one shell at a time and refills; the home-made one
  rattles in, and has a jam-clearing animation). They are in mag_anims.json (times 0..1 of the
  reload, positions in metres, angles in degrees) if you want to tweak them. Other players see your
  reloads too.

## Lasers (v0.9)
| Laser | Fits | What it does (only while it's on) | Unlock / buy (v0.17) |
|---|---|---|---|
| Laser Pointer | all | 25% less spread from the hip. Everyone sees the beam and dot; police and gang members notice you 5% sooner | $2,500 / $130 |
| Green Laser | all | 15% less spread when aiming. Brighter, wider beam; police and gang members notice you 15% sooner | $7,000 / $350 |
| Rangefinder Laser | rifles | 20% more range, 10% less spread when aiming. Shows the distance to your dot (only you see the number) | $2,000 / $100 |
| IR Laser | all | 10% less spread from the hip, 5% less when aiming. Only you see its (faint) beam, so nobody notices you sooner | $4,000 / $200 |
| Home-made Laser | all | 10% less spread when aiming. Flickers, and every 6 to 14 s drops out for a second (no bonus while it's out) | $400 / crafted |

- **L** switches the laser on and off (only with a laser on the gun in your hand, not while typing).
  Off: no bonus, no beam, and nobody notices you sooner. It stays as you left it.
- **Hip or aiming:** "aiming" is holding right mouse (the game's aim). The bonus that counts is the
  one for how you're holding the gun when the shot goes off.
- **The dot** is where the gun points (up to 70 m): on your crosshair while you hold still, and off it with the kick of a
  shot, a reload, drawing or running (0.36.0). Shots go where you aim. In front of the lens there is a faint light for about
  a metre; nothing is drawn between that and the dot. Other players see your light and dot (not
  the IR one) in its colour.
- **Noticed sooner** (green laser): police and gang members within 45 m of you see 10% further and
  take 10% less time to notice. It's done on them, so a friend standing next to you gets noticed
  sooner too while your laser is on. Ordinary people aren't changed (the game fixes how far they see).
- **v0.9.1:** the beam and dot were too faint to see (thin, and added on top of the light, which
  vanishes in daylight). Now the beam is thicker and solid-coloured, the dot is bigger with a glow
  round it, and it lights up what it's on. The log says what your laser is doing when that changes
  ("laser: rifle: beam on (laser_pointer, ..., dot at 12 m)", or why there's no beam).
- **v0.10.0:** the real reason no beam showed: it was drawn in a 3D world the game doesn't show (the
  game draws its world inside its own viewport). The beams and dots now go into the game's world,
  next to the player. The log says where once: "laser: beams drawn in /root/.../World".
- **Where it goes:** on the left side of a rifle's or shotgun's handguard, at the barrel's height
  (the side you see in first person), or under a pistol's barrel, in front of the trigger guard.
- **"Electronic scrap"** is the game's **Electrical Component** (there is no item called electronic
  scrap in HOOD 0.14.38).
- **Models:** all five are made for this mod, in the game's look (the lens glows in the laser's
  colour).

## Stocks (v0.10)
| Stock | Fits | What it does | Unlock / buy (v0.17) |
|---|---|---|---|
| Folding Stock | rifles, shotguns | 5% less recoil, 10% faster aiming in | $4,000 / $200 |
| Recoil Pad | rifles, shotguns | 20% less recoil, 5% less spread, 5% less range | $6,000 / $300 |
| Pistol Brace | pistols | 20% less recoil, 10% less spread from the hip, 10% slower aiming in | $2,000 / $100 |
| Skeleton Stock | rifles, shotguns | 25% faster aiming in, 5% faster walking with it out, 10% more recoil | $6,000 / $300 |
| Heavy Stock | rifles, shotguns | 30% less recoil, 10% less spread, 15% slower aiming in, 5% slower walking with it out | $9,000 / $450 |
| Precision Stock | rifles | 20% less spread, 10% more range, 15% slower aiming in | $13,500 / $680 |
| Home-made Stock | all | 10% less recoil, 10% slower aiming in | $300 / crafted |

- **Replacing the gun's stock:** every stock except the recoil pad takes the place of the gun's own
  stock: the gun's stock is cut out of its model (everything behind the receiver, keeping the pistol
  grip) and the new one goes on at the back of the receiver, as long as the old one was. On a
  pistol (pistol brace, home-made) it goes on the back of the grip frame.
- **Recoil pad:** goes onto the gun's own stock, over its butt, sized to the butt's height.
- **Aiming in faster or slower:** the game's zoom in and out (right mouse) is that much faster or
  slower. In first person the arms' aim-in animation is also sped up for a faster stock; it can't be
  slowed down, so with a slower stock the zoom is slower but the arms move at the game's speed.
- **Walking with it out:** your walking, running and crouching speed while that gun is in your
  hand (not when it's holstered or you hold something else).
- **"Just Screws"** is the game's item for screws.

## Optics (v0.11)
| Optic | Fits | Zoom when aiming | What it does | Unlock / buy (v0.17) |
|---|---|---|---|---|
| Reflex | pistols, rifles | the game's | 10% faster aiming in, 5% less spread aiming | $5,000 / $250 |
| Red Dot | pistols, rifles (no shotguns from v0.16.1) | 2x | 10% less spread aiming, 5% slower aiming in | $7,500 / $380 |
| Holographic | rifles (no shotguns from v0.16.1) | a little less than the game's (wider view) | 15% less spread aiming, 5% less from the hip, 5% slower aiming in | $9,000 / $450 |
| ACOG | rifles | 4x | 15% less spread aiming, 10% more range, 10% slower aiming in | $12,000 / $600 |
| Sniper Scope | rifles | 8x | 20% less spread aiming, 15% more range, 25% slower aiming in. Its lens glints: police and gangs notice you 10% sooner while you aim | $16,000 / $800 |
| Home-made Scope | pistols, rifles (no shotguns from v0.16.1) | 1.5x | 5% less spread aiming | $1,000 / crafted |

- **Where it goes:** on top of the gun. A rifle's own raised sight (carry handle, red dot, ...) is cut
  out of its model and the optic goes where it was; a gun without one gets it on the receiver. On a
  pistol it's on the back of the slide. (From v0.16.1 no optic fits a shotgun.)
- **Looking through it (first person):** the first time you aim with an optic on a gun, the mod
  measures where the optic is and lowers the gun so you look straight through it (the log says
  "optic lined up with your eye"). The reticle is drawn in the middle: a red dot (reflex, red dot), a
  ring (holographic), a lit chevron (ACOG), a cross with dots (sniper) or two crooked wires (home-made).
- **Scopes** (ACOG, sniper, home-made): once you're aimed in, the scope's round picture fills the
  screen (black round it) and the gun is hidden behind it, like most games.
- **Zoom:** "2x" means things look twice as big as from the hip (the game's own aiming is about 1.2x).
  While zoomed in more than that, turning is slowed by as much, so the reticle doesn't fly about.
  Your mouse setting isn't touched.
- **Glint:** only while you're aimed in (the host knows from your game, like the lasers).
- **v0.11.1:** the scope picture and reticle flickered (drawn right at the camera's near plane, so
  it was cut off some frames); it's now further out. The game rifle's iron sights (their own part in
  first person, "Sights_Mesh") are hidden while an optic is on (log: "optic: the gun's own sight
  hidden").
- **Frame time:** every 10 s, if the mod took 2 ms or more in a frame or the game had a frame over
  50 ms, the log says how long the mod took and in which part, next to the game's slow frames:
  "perf: the mod took 0.30 ms a frame on average, 12.0 ms at worst (in fitting attachments) | 3 slow
  game frames (worst 90 ms) at 58 fps | ...". If the game's slow frames don't line up with the
  mod's worst, the drops aren't the mod.
- **AR-15:** keeps its own EOTech and flip magnifier, so no optic fits it (the Optic box says
  nothing fits).
- **Home-made scope:** its lenses are plastic shards (Glass Pane would fit, but the game doesn't give
  players any yet: nothing drops it and there is no recycler).
- **v0.14.1, see-through again:** the v0.12 rework had made the red dot's rear focus ring and the
  sniper scope's zoom ring solid, and the ACOG and sniper bodies were solid too, so looking along the
  sight you saw the inside of the optic. Every optic is now an open tube or window along its eye
  line (checked by casting a line through each model: only glass is in the way), the scope lenses
  are lighter (22% tint, was 55%), and while you look through a scope the optic model is hidden as
  well as the gun.
- **Old gun folders:** if `HOOD\mods\ar15\` or `HOOD\mods\sniper_rifle\` is still there, this mod
  now always notices it and leaves that gun to the old copy (log: "the old stand-alone ... mod is
  still installed"). Delete the old folder so the gun moves to its gun path.

## Reloads that follow your hand (v0.9)
In first person the new magazine now moves with the game's own reload: if the gun's first-person
skeleton has a magazine bone, the new magazine rides on it exactly; otherwise it follows your left
hand from the moment the hand reaches it until the hand brings it back, then eases into place. The
log says which, once per gun ("reload magazine follows the gun's magazine bone" / "the left
hand"). The jungle mag's flip, the shell holder, the shotgun tube, the jam and other players'
reloads still use the animations in mag_anims.json.

## Quicker reloads in first person (v0.10)
A reload that takes less time (fast mag, the jungle mag's flip, ...) now plays the arms' reload
animation fast enough to finish with it, on mod guns too (AR-15, M4: before, only the game's own
rifle, pistol and shotgun views were sped up, so the flip still showed the whole slow reload). If the
animation is still going when the reload is done, it's faded out. The log says it once per gun:
"reload: ar15: first-person reload animation x4.00 (...)" or why it couldn't.

## Mod guns
Any gun item that copies the game's pistol, rifle or shotgun works with no setup: it counts as that
kind of gun and the attachment goes on its "Muzzle" marker. Other mods can add a profile:
```
var ga = Engine.get_meta(&"gun_attachments_mod") if Engine.has_meta(&"gun_attachments_mod") else null
if ga: ga.register_gun(&"my_gun", {"kind": "rifle", "allowed": {"muzzle": ["silencer"]}, "builtin": {}, "fp_model": "...", "held_model": "...", "muzzle_point": Vector3(...), "muzzle_axis": Vector3(...)})
```

**DKS-501 sniper (comes with this mod):** has a profile built in. It keeps its own 8x scope,
5-round magazine and bipod, so only these fit: **Silencer** or **Bottle suppressor** (screwed onto
its muzzle brake), **any laser**, **Grip tape** and the **Recoil pad**. No optic, magazine, grip or
other stock fits it. None of these drops its damage enough to break its one-shot kills: with the
silencer (-5%) a body shot does 123.5 (a cop has 90) and a head shot 185 (SWAT has 180).

## Co-op
Every player needs this mod, the same version. Fitting is done by the host (it checks the gun and the
attachment are in your bag), and the host saves everyone's fitted attachments (and how worn each
bottle suppressor is) with its game. Save files from v0.3 still load.

## Settings (top of main.gd)
MENU_KEY, TEST_KEY, LASER_KEY (L), SIZE_MULT (attachment size), GAME_LOOK (game's pixel shading on attachments),
each attachment's "fits", "length" per gun kind and "insert" (how far it sits over the barrel).
Gunsmith layout: SLOT_ORDER, LEFT, RIGHT, TOP, FOOT and STATS in attach_window.gd; colours and boxes in ui_look.gd.

## Log lines
`[gun_attachments]` lines say what hooked in: "Gun Attachments 0.16.2 ready ... | 37/37 models | combat ok
| unlocks ok | shop tab ok", "dealer: Attachments tab added to the shop window" (if instead you see "the shop window has a script
that isn't the game's shop window", another mod has replaced the shop and attachments stay on Tools),
"UPGRADES: shared unlocks add-on installed" (or nothing, if another mod installed it first), and
after opening UPGRADES, "UPGRADES tree (family perks): ..." (see "Fixes (v0.16.1)").

# The guns (from the AR-15 1.9 and DKS-501 1.1 mods)
All their numbers are constants at the top of guns/ar15/main.gd and guns/sniper_rifle/main.gd.

### AR-15 (item "ar15", a copy of the game's rifle)
| Stat | Rifle | AR-15 |
|---|---|---|
| damage | 24 | 32 |
| attack_cooldown | 0.09 s (11.1 shots/s) | 0.0818 s (12.2 shots/s, x1.1) |
| ammo | rifle_ammo | ammo_556 (5.56x45 NATO) |
| magazine_size, range, spread, bullet speed, knockback, dismember | 30, 60 m, 2.2, 70, 2.5, 0.35 | same |
| black market price (v0.17) | $2,450 | $2,450 |

### 5.56x45 NATO (item "ammo_556", a copy of the rifle rounds)
Rifle rounds' dealer price x1.3, rounded to **$3 a round** (prices are whole dollars).
Stack 90, like rifle rounds. Shown as the 5.56 round when dropped.

### AR-15 unlock
"AR-15" is 4th on the HOOD gun path (after the Sawn-Off), $35,000 from the family bank (v0.17).
Until it is unlocked the dealer shows the AR-15 and its rounds as LOCKED. The unlock is saved with the
other perks.

All numbers are constants at the top of main.gd.

### Icon
The shop and bag icons (AR-15, and three 5.56 rounds for the ammo) are drawn from the models when the game starts (ICON_* constants
in main.gd), and from v0.17 in the game's style (guns/icon_style.gd). If it fails, the log says so and the game's rifle icons are kept.

### Aiming
The magnifier in front of the holo sight is hidden while you aim, the sight glass is not drawn at all
(fully clear, no tint), and the gun is lined up once (the first time you aim) so you look through the EOTech window.
Aiming zooms 1.5x. Press V with the AR-15 in hand to switch between 1.5x and 2.5x (a toast shows which).
It starts at 1.5x each session.
While the AR-15 is in hand, a key hint "[V] Zoom in" ("Zoom out" when at 2.5x) sits just above the game's
Shoot hint, in the game's own style. If the Shoot hint can't be found, it is drawn at the bottom left on its own
and the log says so (ZOOM_HINT turns it off; SHOOT_HINT_WORDS / ZOOM_HINT_FALLBACK_POS tune it).
Settings: SEE_THROUGH_GLASS, AIM_ZOOMS, ZOOM_KEY, ZOOM_HINT, HIDE_MAGNIFIER_WHEN_AIMING, ALIGN_SIGHT, SIGHT_RAISE in main.gd.

### Testing
The `[ar15]` log lines say whether each part hooked in:
"UPGRADES: AR-15 unlock added", "black market dealer stocks...", "first person: fitted...".


### DKS-501 (item "sniper_rifle", a bolt-action copy of the game's rifle)
| Stat | Rifle | AR-15 | DKS-501 |
|---|---|---|---|
| damage | 24 | 32 | **130** |
| fire | full-auto, 0.09 s | full-auto, 0.082 s | **one shot per click, 1.35 s** (bolt) |
| magazine | 30 | 30 | **5** |
| range / bullet speed | 60 m / 70 | same | **300 m / 320** (about 12 cm drop at 100 m) |
| spread | 2.2 deg | 2.2 deg | **0** (dead straight) |
| knockback / dismember | 2.5 / 0.35 | same | 6 / 0.8 |
| black market price (v0.17) | $2,450 | $2,450 | **$3,150** |

### The one-shot numbers you asked for
- Police officer: 90 health. A body shot does 130, so **one body shot drops a cop**.
- SWAT officer (SWAT Team mod): 2x a cop = 180 health. The Headshot Damage mod gives x1.5 to every gun
  that isn't full-auto, so a head shot does 195: **one head shot drops a SWAT officer**. A body shot
  (130) does not.
- Margin: with a Gun Attachments silencer (-5% damage) it's still 185 to the head, so still one shot.

### .338 Lapua Magnum (item "ammo_308", v1.2)
$8 a round (3x the rifle rounds), sells for $6. Stacks to 40. Until v1.1 this was the .308 Winchester;
the item id is kept so rounds you have carry over. The round is "Lapua Magnum Ammo cal. .338" by
Yevhen Avramenko (CC-BY-4.0), colour texture only.

### DKS-501 unlock
"DKS-501" is last on the MILITARY gun path (after the Rifle), $45,000 from the family bank (v0.17).
Until it is unlocked the dealer shows the DKS-501 and its rounds as LOCKED. The game's own greyed-out
"Sniper (coming soon)" entry is not used; the DKS-501 is a separate gun. Same perk id as before
(weapon_dks501), so a DKS-501 already unlocked stays unlocked.

### Shooting it
- Click once per shot. After each shot the right hand works the bolt (two clicks).
- Aim (right mouse): once aimed in, the scope picture fills the screen (cross-hair with mil dots), 4x.
  Press **V** to switch 4x / 8x (the key hint "[V] Zoom in" shows above Shoot, like the AR-15's).
  Turning is slowed while scoped so the cross-hair doesn't fly about.
- Sound: the game plays its pistol shot for guns that aren't full-auto, so the mod adds a deep boom on
  top (everyone hears it) and the bolt clicks.

All numbers are constants at the top of main.gd (DAMAGE, BOLT_TIME, MAG_SIZE, AIM_ZOOMS, prices, ...).

### Testing
The `[sniper_rifle]` log lines say whether each
part hooked in: "DKS-501 ready", "first person: fitted to the rifle ...", "sight: lined up the scope ...",
"UPGRADES: DKS-501 unlock listed ...", "icon: rendered ...".

