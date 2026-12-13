# Mech Brawler

A side-scrolling mech brawler with depth lanes, built in Godot 4 for an Amazon
Fire tablet (touch) and playable on PC (keyboard).

The game now has a full loop:
- Pick a stage. There are 6 of them, and each ends with a boss.
- Earn gold, iron, titanium, XP and loot boxes.
- Buy and unlock new mechs in the Hangar.
- Open loot boxes for guns, and choose a primary and a secondary gun in the
  Armoury.
- Type secret codes, and claim a daily reward.

Progress is saved automatically.

## Run it on your PC

1. Start Godot (the standard version, not .NET), click **Import**, and pick
   `project.godot` in this folder. If it is already in the project list, just open it.
2. Press **F5**. The game starts on the main menu.

To play a stage straight away (skipping the menu), open `main.tscn` and press
**F6**. That plays stage 1 with your selected mech.

## Controls

| Action | Keyboard | Touch |
|---|---|---|
| Move (8 directions, in and out of the screen) | WASD or arrows | Drag on the left half of the screen |
| Jump (Sparrow-X and Specter Zero can jump again in the air) | Space or K | JUMP |
| Punch (tap 3 times for the combo) | J or X | HIT |
| Fire (hold) | L or C | FIRE |
| Special ability | I or V | SPECIAL (the ring fills as it charges) |
| Swap between primary and secondary gun | Q or Tab | SWAP (only shows if you have a secondary) |
| Pause | Esc or P | II (top right) |

## Saving

The game starts on a title screen with **3 save slots**:
- A filled slot shows its level, mech, gold and stages cleared. Tap **PLAY** to carry on.
- An empty slot has **NEW GAME**. A new game can only go into an empty slot, so it
  never overwrites anyone's progress.
- To free up a slot, tap the small **delete** under it, then **YES, DELETE IT**. This is
  the only way a save is ever wiped.

Everything is saved: gold, iron, titanium, XP and level, your mechs and which one is
selected, your guns and loadout, loot boxes, the stages you have cleared, the codes
you have used and the daily streak. The game saves by itself:
- when a stage starts
- after each fight zone
- just before the boss arrives
- as soon as the boss is beaten, and again on the stage-clear screen
- when you are knocked out, buy or unlock something, open a loot box, change guns,
  claim the daily reward or go back to the menu
- when the game is closed, or the tablet switches to another app

A small "GAME SAVED" note flashes at the top right. The save is written safely: a
temporary file is written first and then swapped in.

## The menu

- **PLAY:** choose a stage. You beat a stage's boss to unlock the next one, and a
  star marks the stages you have cleared.
- **HANGAR:** all 10 mechs. Tap one to see its stats and special, then BUY or SELECT it.
- **ARMOURY:** your gun collection (19 guns). Set your PRIMARY and SECONDARY.
  The ones you haven't found yet show as ???.
- **LOOT BOXES:** open them for a random gun. You keep the guns for ever, and a
  duplicate turns into iron.
- **CODES:** type a mech's name to unlock it.
- **Daily reward:** pops up once a day and builds a streak. Days 3 and 7 give
  titanium, and days 5 and 7 give a loot box.
- **TITLE SCREEN** (small button, bottom right) goes back to the save slots.

## Stages

| # | Stage | Boss |
|---|---|---|
| 1 | Neon Street | WRECKER-01 |
| 2 | Docklands (night) | VOLT HOUND |
| 3 | Scrap Factory | CRUSHER |
| 4 | Rainy Downtown | WRECKER MK2 |
| 5 | Desert Highway | VOLT KING |
| 6 | Robot HQ | THE OVERLORD |

Each stage has 3 fight zones and then the boss, and the robots get tougher on
later stages. Every stage hides a cracked wall with titanium behind it.

## Bosses

The boss's health bar is at the top of the screen. Every attack is telegraphed:
the boss flashes red first. Below half health it gets ANGRY, which makes it
faster and gives it more attacks.

| Attack | How it works | How to dodge |
|---|---|---|
| Punch | Walks into your lane and swings | Step to another lane |
| Charge | Lines up with your lane, kicks up dust, then rams across the screen | Change lane quickly |
| Missiles | Fires bolts into three lanes at once | Jump over them |
| Slam | Leaps at you and lands with a quake that hits everyone on the ground | Jump just before it lands |
| Summon | Calls in two Scrappers (only when it is hurt) | Fight them! |

## Rewards

- Everything you pick up is saved straight away, even if you get knocked out.
- You get XP for each robot (5 to 12), for each boss (60 x the stage number) and
  for clearing a stage (50). If you get knocked out, you keep half your XP.
- Clearing a stage gives a gold bonus (50 x the stage number) and a loot box.
- Bosses drop gold, iron, titanium and a loot box. Bruisers sometimes drop a
  loot box too.
- Levels: each level needs a bit more XP than the last (80, 120, 160...).
  Rare mechs need level 3, Legendary mechs level 6, and Titans level 10.

## Mechs

| Mech | Tier | Price | Special | Notes |
|---|---|---|---|---|
| Rustback | Common | Starter | SHOCKWAVE: a blast down your lane | Balanced |
| Sparrow-X | Common | 150 gold | AIR DASH: zoom forward through robots | Fast, double jump |
| Grunt MK1 | Common | 150 gold | GROUND SLAM: knocks down everything near you | Slow and tough |
| Stormcaller | Rare | 600 gold + 20 iron | CHAIN LIGHTNING: zaps 4 robots anywhere | |
| Viper Frame | Rare | 600 gold + 20 iron | FANG STRIKE: a huge hit in front | Quick, hits hard |
| Ironclad | Rare | 600 gold + 30 iron | IRON WALL: nothing can hurt you for 5 s | Heavy armour |
| Phoenix Prime | Legendary | 3000 gold + 50 iron | FIRE BURST: explosions that only hurt robots | Comes back to life once per stage |
| Specter Zero | Legendary | 3000 gold + 50 iron | CLOAK: robots can't see you for 5 s, double punch damage | Double jump |
| Colossus | Titan | 1500 gold + 60 iron + 12 titanium | GROUND POUND: a massive quake | Huge health |
| Leviathan | Titan | 1500 gold + 60 iron + 12 titanium | SHIELD DOME: blocks everything, pushes robots away | |

Specials use 50 energy (the blue bar). Energy fills when your punches land,
when robots are beaten, and from energy cells.

**Codes:** typing a mech's name (RUSTBACK, SPARROW, GRUNT, STORMCALLER, VIPER,
IRONCLAD) unlocks it, once. **PHOENIX** is the secret legendary code. Titans
can't be unlocked by code: they always need titanium.

## Guns

Your mech always has the **Arm Blaster**. Loot boxes add guns to your
collection. Collection guns never run out, but they heat up: let a gun fill its
heat bar and it overheats for a moment. Each gun has its own heat, so swapping
to your secondary lets the first one cool down.

| Gun | Rarity | Type | What it does |
|---|---|---|---|
| Arm Blaster | Starter | Energy | Steady bolts |
| Rapid Blaster | Common | Energy | Very fast bolts |
| Twin Blaster | Common | Energy | Two bolts at once |
| Machine Gun | Common | Projectile | A hail of bullets |
| Scrap Shotgun | Common | Projectile | Five pellets, short range |
| Flamethrower | Common | Particle | Short-range fire that goes through robots |
| Grenade Launcher | Common | Projectile | Lobs bombs over crates |
| Scatter Cannon | Rare | Energy | Five pellets in a wide fan across lanes |
| Plasma Lance | Rare | Energy | A big plasma ball that goes through robots |
| Laser Rifle | Rare | Energy | A beam that hits everything in the lane |
| Frost Sprayer | Rare | Particle | Icy spray that slows robots down |
| Acid Spitter | Rare | Particle | Sticky acid blobs |
| Saw Launcher | Rare | Projectile | Spinning blades that slice through robots |
| Sonic Boomer | Rare | Energy | A sound wave that hits the next lanes too |
| Rocket Pod | Legendary | Projectile | Endless rockets |
| Storm Coil | Legendary | Energy | Lightning bolts that go through robots |
| Rail Gun | Legendary | Projectile | One massive slug that smashes through everything |
| Swarm Missiles | Legendary | Projectile | Three mini-missiles that chase robots into their lanes |
| Inferno Cannon | Legendary | Particle | A roaring wall of fire |

**Stage pickups** (temporary, they glow on the street): Steel Pipe (punches
reach further and hit harder, 20 hits), Spread Blaster (30 shots) and Rockets
(6 shots). A pickup gun takes over until it runs out.

## How the fighting works

- **Lanes matter.** Punches and shots only hit robots in the same lane (the
  same height up or down the road). Stepping up or down the road dodges attacks.
- **The combo:** jab, jab, then a big uppercut that knocks the robot down.
- **Shots** wear robots down but don't knock them over, so punching still matters.
- **Getting hit:** your mech flashes red, gets pushed back, then blinks for a
  moment while nothing can hurt it.
- Every robot flashes red just before it attacks: that is your warning.

## Scenery and items

You can smash, jump on and stand on crates, barrels and cars. Landing on things
stomps them. Explosive barrels blow up, which hurts everyone (you too). A
broken fire hydrant sprays water that knocks robots over and launches your mech.

| Item | What it does |
|---|---|
| Gold coin | Money for mechs |
| Iron nut | For Rare and Titan mechs |
| Titanium crystal | Rare, needed for Titans |
| Repair kit (green box) | +30 health |
| Energy cell (blue battery) | +50 energy |
| Loot box (glowing chest) | Open it in the menu for a gun |

## What to look for when playtesting

- Are the bosses too easy or too hard? Can you see each attack coming?
- Is the reward pace right? How many stages does it take to buy a Rare mech?
  (The son wanted easy early progress.)
- Which guns are too strong or too weak?
- Are the SPECIAL and SWAP buttons easy to reach on the tablet?
- The FPS counter is top right. Note the lowest number in a big fight.

## Where things live

| File | What it does |
|---|---|
| `menu.tscn`, `scripts/menu.gd` | Main menu, stage select, Hangar, Armoury, loot boxes, codes, daily reward |
| `main.tscn`, `scripts/main.gd` | A stage: builds the scene, fight zones, the boss fight, rewards, pause/KO/clear panels |
| `scripts/profile.gd` | The save file (autoload "Profile"): resources, XP, mechs, guns, codes, daily reward |
| `scripts/mechs.gd` | All 10 mechs: stats, prices, specials, codes |
| `scripts/weapons.gd` | All guns: fire rate, heat, shots, rarity, loot-box odds |
| `scripts/stages.gd` | The 6 stages: waves, boss, toughness, colours, scenery |
| `scripts/boss.gd` | The bosses and their attacks |
| `scripts/player.gd` | Your mech: movement, combo, guns, specials |
| `scripts/player_shot.gd` | How each kind of shot flies and hits |
| `scripts/special_fx.gd` | Shockwave, ring, lightning and dash pictures |
| `scripts/enemy.gd` | The robots |
| `scripts/hud.gd` | Health, energy, gun and heat, boss health bar, banners |
| `scripts/touch_controls.gd` | Joystick and buttons |
| `scripts/ui.gd` | Shared menu style: buttons and pop-up panels |
| `scripts/prop.gd`, `scripts/pickup.gd` | Scenery and items |
| `scripts/stage_layer.gd` | Sky, skyline and street, coloured per stage |
| `tools/make_sprites.gd` | Paints all the sprite sheets in `art/` |

## Easy things to tweak

- **Mech stats and prices:** `MECHS` in `mechs.gd`. Special cost and recharge:
  `SPECIAL_COST`, `SPECIAL_COOLDOWN`.
- **Guns:** `GUNS` in `weapons.gd` (rate, heat), plus shot speed and damage in
  `KINDS` in `player_shot.gd`. Loot-box odds: `RARITY_WEIGHT`. Duplicate
  value: `DUPLICATE_IRON`.
- **Stages:** `STAGES` in `stages.gd` (waves, toughness `hp`/`dmg`, boss, colours).
- **Bosses:** `BOSSES` in `boss.gd` (health, speed, damage, attack order).
- **Rewards:** `XP_FOR`, `CLEAR_XP`, `BOSS_XP` and `CLEAR_GOLD` at the top of
  `main.gd`. Level curve: `xp_for_level` in `profile.gd`. Daily rewards: `DAILY`
  in `profile.gd`.
- **Save files:** `save_1.json`, `save_2.json` and `save_3.json` in
  `%APPDATA%\Godot\app_userdata\Mech Brawler\`. Pressing F6 on `main.tscn` plays the
  slot you played last.

## License

The code in this repository is licensed under the GNU General Public License v3.0 (GPL-3.0).
See the [LICENSE](LICENSE) file for the full text.
