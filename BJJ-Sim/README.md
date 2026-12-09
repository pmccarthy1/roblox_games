# Groundwork prototype

An original, colorful no-gi grappling RPG prototype for Roblox.

## Play

Start a Studio playtest. Create a fighter in three steps (number keys or D-pad
to pick, Enter / A to continue, Backspace / B to go back).

Step 1, background:

- **Wrestler**: strong takedowns, underhooks, and top pressure.
- **MMA fighter**: scrambles, escapes, Granby rolls, and back takes.
- **No experience**: faster recovery and one extra skill point.

Step 2, type (what your game is):

- **Guard player**: +10% success on contested moves while on the bottom, -4% on top.
- **Passer**: +10% success on contested moves while on top, -4% on the bottom.

Step 3, name and appearance:

- Enter a fighter name (2–24 characters) or roll a generated name. Custom names
  must pass Roblox text filtering.
- Choose a gender presentation, skin tone, hairstyle, hair color, and rashguard
  color. These choices do not affect combat. The preview uses the match rig;
  Willow Town uses a styled Roblox avatar.
- Roll **Look** for appearance only or **All** to roll appearance, name,
  background, and fighting type. On a controller, use the D-pad and A to
  navigate and select on the appearance screen.

Mateo is a guard player and likes to pull or sit to guard. During a match the
position banner shows **▲ YOUR GAME** or **▼ OUT OF YOUR GAME**.

Then explore Willow Town with WASD or the left stick. Approach the academy
door and press E / controller X, or use the training button / T shortcut.
Press N / controller Y (or the Notebook button) in town to review the
lessons you have discovered.

New fighters earn two beginner stripes before their first spar. Open **Go to
Class** or press P / controller L1: first practice standing in closed guard,
opening it, and entering headquarters. The closed-guard class awards no stripe.
Then join the sweep class and the toreando class for your two stripes. Mateo
coaches as you use the match controls to land the lesson move twice. Mateo calls
out a balance or outside-lane opening, and the highlighted move has better
odds, not a guaranteed success. Reset with your partner between exchanges and
retry as needed. Classes can be replayed; they do not grant match XP. Existing
fighters keep their earned stripes and sparring access and are not required to
complete the new closed-guard class. These are playful game concepts, not a
substitute for coached physical practice.

Open **Manual** / press M / controller R2 in town for a short, replayable
choice puzzle with Mateo about hand fighting and openings. Choose with 1–2,
click/tap, or D-pad + A; B or Escape closes it. Completing the lesson unlocks
Takedowns rank 1 without spending a skill point. Existing ranks and points are
preserved, and replaying the lesson does not grant another reward. You can
also unlock the takedown by spending a skill point as before. This is a playful
game concept, not a substitute for coached practice.
The lesson mentions sprawling as a shot defense; a sprawl move is not yet
implemented in matches.

Open **Skills** / press K in town to spend skill points. Skill branches unlock
techniques and ranks 2+ improve related moves. From the start, fighters can
sweep from open or half guard, use a toreando outside pass from open guard to
side control, or free the trapped leg from half guard to side control. Both
passes score three points. The hip bump and knee cut still require skill ranks.
From open guard, either fighter on top can also enter
headquarters without scoring, then work toward a pass. In matches, standing
and opening closed guard remain a single move. Finish matches to earn XP; wins,
draws, and losses all grant XP. Each level grants one skill point. White belt
covers levels 1–5, and beating Mateo in the promotion test at level 5 earns
Blue belt and two additional skill points. Higher belts raise the branch cap,
up to rank 5. The White-to-Blue promotion ends with a short, skippable training
montage, Mateo's lesson, and the next regional goal (B / Escape to skip).

Matches begin standing, face-to-face. Each fighter secretly commits a move
before the exchange resolves. The core counters:

- A takedown lands in closed guard. Pulling closed guard or sitting to open
  guard gives no points.
- In closed guard the top player must stand to open the guard. Posture beats
  posture breaks, but a hip bump sweeps a tall, kneeling opponent.
- From open guard, win the underhook before the knee cut. Without it, the
  bottom player can take the back. The Granby roll counters a knee cut that
  has no underhook.
- Mistakes create a one-exchange opening (★ orange button) with a bonus.
- A coach line explains each new concept and records it in the notebook.

Controls:

- Click a move or press its number (1-6).
- On a controller, choose with the D-pad and confirm with A.
- B or the Town button returns to exploration.
- Matches finish by submission or points after 16 exchanges.

This is a simplified prototype ruleset, not an official competition ruleset.
Fighters use a procedural jointed rig (`World.Rig`, `World.Step`): poses blend
smoothly, idle stance and breathing loop, and each exchange plays both chosen
moves as short animation beats before the new position and next choices
appear. In half guard the bottom fighter wraps one of the top fighter's legs.
In open or half guard, an underhook reaches under the opponent's arm and stays
in place as long as that fighter holds the underhook. The poses are still stylized.

Studio throttles playtests when its window is not focused (measured about
10 FPS); click into the viewport before judging smoothness.

## Current scope

The character creator, beginner practice drills, academy training match, first
manual lesson, skill tree, XP/level progression, and White-to-Blue promotion
test and skippable montage are playable. Home, the
gear shop, local competition venue, and bus stop are explorable landmarks with
informational prompts. Live servers use Roblox DataStores to save one fighter, career
progress, and the notebook per player. A fighter must load successfully before
play or creation, and creation does not replace an existing save. Version 1
fighter saves migrate to the progression format when updated. Progress updates
are retried on a timer and flushed on exit/shutdown. Studio uses temporary
storage and does not need access to live player data. Purple-and-higher
promotion requirements, competitions, travel, and purchases are not
implemented.

## Source and Studio

`src/` contains an exact source export from the Studio prototype, organized by
Roblox service. `.server.lua` files are Scripts, `.client.lua` files are
LocalScripts, and other `.lua` files are ModuleScripts.

These files are a local backup, not an automatic Studio synchronization setup.
The server calls `GroundworkWorld.Build()` to construct the environment if it
does not exist. The client creates its own training fighters so match poses
remain independent between players.

Save the Studio place separately through **File > Save to Roblox**. The first
save requires the Studio dialog; MCP can save subsequent versions. Saving does
not publish the experience.

## Validation

In Studio's server Command Bar, or through MCP Luau execution, run:

```lua
return require(game.ServerScriptService.GroundworkCombatTests)()
```

The checks cover standing openings, guard pulls and double-sit resets,
closed guard (stand-up, posture, hip bump), the underhook and knee cut, the
Granby and back take counters, back control, openings, background and type bonuses,
illegal/unaffordable moves, submission defense, and 150 seeded simulated
matches that must reach every position. Progression checks cover XP awards,
level-ups, skill spending and technique gating, White-to-Blue promotion, and
version 1 save migration, manual lesson rewards, beginner stripe ordering and
persistence, legacy sparring access, starter sweeps and passes, and the
closed-guard class and headquarters transitions.

The class flow was playtested, but the latest Studio captures showed a black
3D viewport. The closed-guard and headquarters poses still need visual
verification in Studio.
