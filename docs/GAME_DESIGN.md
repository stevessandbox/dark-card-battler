# Game Design Document

**Working title:** *Game Title* (placeholder, matches the current main menu)
**Genre:** Single-player roguelike army-building auto-battler
**Engine:** Godot 4 / GDScript
**Target platform:** Steam (PC)
**Status:** Living document. Early design stage.

---

## How to read this document

Not everything here has been decided. Every mechanic carries a status tag so the team can tell facts from ideas.

| Tag | Meaning |
|-----|---------|
| **[ESTABLISHED]** | A design decision that has been made. Treat it as the source of truth. |
| **[PROPOSAL]** | A suggested detail or number that has **not** been finalised. It exists to make the design concrete and can be changed or dropped. |
| **[LAUNCH]** | Required for the initial commercial release. |
| **[POST-LAUNCH]** | Optional. Not required for release. Do not build before launch-critical work is done. |

Numbers in this document (capacity costs, prices, node counts, and so on) are **[PROPOSAL]** unless explicitly marked otherwise. They are starting points for prototyping and tuning.

### Established decisions at a glance

1. **[ESTABLISHED]** Single-player roguelike auto-battler.
2. **[ESTABLISHED]** Individual visible soldiers, not squad representations.
3. **[ESTABLISHED]** Three initial active unit slots, eventually expandable to eight.
4. **[ESTABLISHED]** Each unit slot has a capacity (initially proposed at 40 points). More advanced units consume more capacity.
5. **[ESTABLISHED]** Players keep reserves and can swap unit families between battles.
6. **[ESTABLISHED]** Units have branching evolution paths.
7. **[ESTABLISHED]** Bulk selection and mass evolution are important to avoid tedious management.
8. **[ESTABLISHED]** A small number of special cross-family combinations.
9. **[ESTABLISHED]** Unit-specific upgrades, equipment, and global relics.
10. **[ESTABLISHED]** Rare divine summons that sacrifice entire unit populations.
11. **[ESTABLISHED]** A slot-machine-inspired recruitment mechanic that provides randomness and excitement.
12. **[ESTABLISHED]** Mid-battle objectives can unlock evolution opportunities.
13. **[ESTABLISHED]** A branching campaign map with meaningful encounters and rewards.
14. **[ESTABLISHED]** The protagonist is an ancient, weakened entity seeking revenge after being imprisoned. Its identity, original form, and the true reason for its imprisonment remain mysteries.
15. **[ESTABLISHED]** An early branching storyline involves a princess whose fate can unlock different unit families.
16. **[ESTABLISHED]** Tone: grimdark fantasy, cosmic horror, dark humour, and spectacular battles.

---

## 1. Game concept and identity

### 1.1 Elevator pitch **[ESTABLISHED]**

You are an ancient, weakened entity freed from imprisonment and hungry for revenge. You rebuild your power by raising an army, spinning a slot machine to conjure recruits, evolving them down branching paths, and sending them to fight spectacular automatic battles across a branching campaign map. Every run is different. Every army is a gamble.

### 1.2 Genre and structure **[ESTABLISHED]**

- **Single-player roguelike.** A run is a self-contained campaign attempt with escalating risk and permanent loss on failure.
- **Auto-battler.** The player builds and prepares the army. Once a battle starts, the soldiers fight on their own.
- **Army-building focus.** The heart of the game is deciding *what army to bring* and *how to grow it*, not controlling units during combat.

### 1.3 Design pillars

| Pillar | Description | Status |
|--------|-------------|--------|
| **Gamble and payoff** | Recruitment is a slot machine. Randomness should feel exciting, not punishing. | **[ESTABLISHED]** mechanic; pillar wording is **[PROPOSAL]** |
| **Visible armies** | Every soldier is an individual on the battlefield. Armies of dozens of units should look and feel like an army. | **[ESTABLISHED]** |
| **Growth through branching** | Units evolve along branching paths. Choices matter and builds diverge. | **[ESTABLISHED]** |
| **Management without tedium** | Bulk selection and mass evolution keep large armies manageable. | **[ESTABLISHED]** |
| **Dark spectacle** | Grim, cosmic, and darkly funny, with battles that are fun to watch. | **[ESTABLISHED]** |
| **Mystery over exposition** | The protagonist's past is a mystery that is never fully spelled out. | **[ESTABLISHED]** |

### 1.4 Unique selling points

- Slot-machine recruitment gives the genre a distinctive, high-energy identity.
- Individual visible soldiers produce large, readable, spectacular battles.
- Sacrificing entire unit populations for divine summons creates dramatic, memorable decisions.
- A weakened, mysterious ancient protagonist is an unusual and flavourful player role.

### 1.5 Target audience **[PROPOSAL]**

Players of roguelikes and auto-battlers who enjoy build-crafting, short-to-medium run lengths, and dark-humoured fantasy.

### 1.6 Out of scope for the identity **[PROPOSAL]**

- No real-time unit control during battles.
- No multiplayer or PvP at launch.
- No real-money gambling or paid randomised purchases. The slot machine uses only in-game currency (see Section 3.7).

---

## 2. Core gameplay loop

### 2.1 The run loop **[ESTABLISHED structure; details PROPOSAL]**

A run is a trip through a branching campaign map. At each map node the player faces an encounter. The central loop repeats:

```
 Choose map node -> Prepare army -> Battle -> Rewards -> Grow army -> (repeat)
```

1. **Choose a node** on the branching map. Branches differ in risk and reward. **[ESTABLISHED]**
2. **Prepare the army.** Spin the slot machine to recruit and swap families from reserves into active slots. **[ESTABLISHED]** (recruiting and swapping); sequencing is **[PROPOSAL]**
3. **Battle.** Soldiers fight automatically. Objectives may appear mid-battle. **[ESTABLISHED]**
4. **Collect rewards.** Currency, equipment, relics, or story outcomes depending on the encounter. **[ESTABLISHED]** (meaningful rewards); specifics are **[PROPOSAL]**
5. **Grow the army.** Evolve units (in bulk), apply upgrades and equipment, and consider rare divine sacrifices. **[ESTABLISHED]**

### 2.2 The three time scales **[PROPOSAL]**

| Scale | What the player does | Target length |
|-------|----------------------|---------------|
| **Moment-to-moment** | Watch the battle, react to objectives, enjoy spectacle | 1 to 3 minutes per battle |
| **Node-to-node** | Recruit, rearrange, evolve, choose the next path | 2 to 5 minutes of preparation |
| **Run-to-run** | Learn families and synergies, attempt new builds | 30 to 45 minutes per run |

### 2.3 Win and loss **[PROPOSAL]**

- **Win a run:** Defeat the final boss at the end of the campaign map.
- **Lose a run:** The army is wiped out in a battle, or another defeat condition is met. Exact rules (for example, whether a lost battle ends the run or first costs a resource) are decided during prototyping.
- **Run-ending feel:** Failure should be quick to restart and should leave the player with an idea for the next build.

### 2.4 Meta-progression **[PROPOSAL, kept minimal]**

The established design does not include a meta-progression system. For launch, the main carry-over between runs is **player knowledge** and, optionally, **unlocked content** (for example, unit families unlocked by story outcomes). A larger permanent upgrade tree is **[POST-LAUNCH]**.

---

## 3. Slot machine recruitment mechanics

### 3.1 Purpose **[ESTABLISHED]**

Recruitment is inspired by slot machines. It exists to inject **randomness and excitement** into army-building. It takes the place of a conventional shop or draft screen.

### 3.2 Design goals **[PROPOSAL]**

- Every spin should feel like an event: anticipation, a reveal, and a payoff.
- Randomness should create *interesting decisions*, not only luck. The player should have tools to influence outcomes.
- Bad spins must not feel like wasted turns. Even weak results should be usable.
- The machine should be fast. A spin should take seconds, not minutes.
- The player must be able to speed up or skip animations for repeated spins.

### 3.3 Basic structure **[PROPOSAL]**

- The machine has **three reels** (tunable). Each reel shows a symbol.
- Symbols represent **unit families**, and possibly special results such as bonus or relic symbols.
- The combination of symbols determines **which units are recruited and how many**.

| Result | Example outcome |
|--------|-----------------|
| Three matching family symbols | Large batch of that family's units (best result) |
| Two matching symbols | Medium batch of the matching family, plus a smaller bonus |
| No match | Small mixed batch, one per symbol |
| Special symbol | A bonus effect such as a relic choice, an evolution token, or a free spin |

### 3.4 Player influence over randomness **[PROPOSAL]**

| Mechanic | Description | Release |
|----------|-------------|---------|
| **Hold or lock a reel** | Keep one reel's symbol and re-spin the others | **[LAUNCH]** (recommended core tool) |
| **Spin cost scaling** | Each additional spin at a node costs more | **[LAUNCH]** |
| **Weighted reels** | Relics or story outcomes bias reels toward certain families | **[LAUNCH]** (simple version) |
| **Jackpot events** | Rare results with dramatic presentation | **[LAUNCH]** (one or two) |
| **Nudge** | Shift a reel by one symbol | **[POST-LAUNCH]** |
| **Reel upgrades** | Add, remove, or replace symbols on a reel | **[POST-LAUNCH]** |

### 3.5 Interaction with capacity **[PROPOSAL]**

Recruited units go into the reserve or into an active slot, subject to that slot's capacity (see Section 4). If the target slot is full, extra recruits go to the reserve, so a spin never produces units that cannot be placed.

### 3.6 Presentation **[PROPOSAL]**

- Placeholder visuals first: coloured symbols and a simple spin animation.
- The final feel matters. Reel stop timing, sound, and screen effects carry much of the excitement.
- Dark-humoured flavour text and an eldritch or cursed machine fit the tone in Section 11.

### 3.7 Responsible design constraints **[PROPOSAL, recommended as firm rules]**

- Use only **in-game currency** earned through play. No real-money purchases tied to spins.
- Avoid framing that presents the game as real gambling.
- Check Steam content rules and age-rating implications before release, since slot-machine imagery can affect store and rating categorisation.

### 3.8 Open questions

- Number of reels and symbols? **[PROPOSAL]**: three reels, one symbol per core family.
- Does a result give a family only, or a specific tier? **[PROPOSAL]**: family and quantity, always at the base tier.
- Does each map node grant a free spin, or is spinning always paid? **[PROPOSAL]**: a small number of free spins per node plus paid extra spins.
- How are results balanced so three-of-a-kind is exciting but not game-breaking? To be tuned in prototype.

---

## 4. Army composition, slots, capacity and reserves

### 4.1 Active unit slots **[ESTABLISHED]**

- The army fields units through **active unit slots**.
- The player starts with **three** active slots.
- The number of slots can **eventually expand to eight**.

How and when slots expand (map rewards, story events, relics, or a mix) is **[PROPOSAL]**. A launch-friendly option: slots 4 and 5 unlock during a run through specific rewards, and slots 6 to 8 are **[POST-LAUNCH]**.

### 4.2 Slot capacity **[ESTABLISHED concept; value PROPOSAL]**

- Each slot has a **capacity**, initially proposed at **40 points**.
- Each unit consumes capacity according to its advancement. **More advanced units consume more capacity.** **[ESTABLISHED]**
- A slot cannot hold more units than its capacity allows.

**Example cost curve [PROPOSAL]:**

| Unit tier | Capacity cost | Max in one 40-point slot |
|-----------|---------------|--------------------------|
| Tier 1 (base recruit) | 1 | 40 |
| Tier 2 (first evolution) | 3 | 13 |
| Tier 3 (second evolution) | 8 | 5 |
| Tier 4 (apex / special) | 20 | 2 |

Design intent **[PROPOSAL]**:

- Evolution trades **quantity for quality**. A slot of many weak units and a slot of a few powerful units should both be viable.
- Per-point power should increase modestly with tier so evolving is rewarding, but swarms stay competitive.
- Capacity is the main limiter of army size, which keeps decisions meaningful.

### 4.3 Visual army size **[ESTABLISHED principle; budget PROPOSAL]**

Because soldiers are individually visible, the maximum on-screen count is a technical and readability constraint.

- Three slots at 40 capacity could mean up to 120 tier-1 soldiers, plus enemies.
- Eight slots multiply this, so a **performance and readability budget** must be set during prototyping. **[PROPOSAL]**
- Possible mitigations: simple sprites and cheap animations, capped enemy counts, capacity costs that keep body count in check as slots grow, and a per-battle unit cap.

### 4.4 One family per slot **[PROPOSAL]**

Each slot holds a single unit family, though units within it may sit at different evolution stages. This keeps bulk selection and mass evolution simple (Section 5.4) and makes army composition readable. Mixed-family slots are not planned.

### 4.5 Reserves **[ESTABLISHED]**

- The player maintains **reserves**: unit populations not currently in an active slot.
- Between battles, the player can **swap unit families** between reserves and active slots.
- Swapping lets the player adapt the army to the next encounter, which rewards scouting and map knowledge.

**Reserve rules [PROPOSAL]:**

| Question | Proposed answer |
|----------|-----------------|
| Is the reserve limited? | Yes, by a generous total cap, so it cannot be used to hoard indefinitely |
| Can reserve units evolve? | Yes. Evolution is not tied to being in an active slot, so bulk evolution is convenient |
| Do reserves gain anything while idle? | No. Keep it simple |
| Can swaps be made mid-battle? | No. Only between battles |
| What if a swapped-in family exceeds slot capacity? | The player picks which units to bring; extras stay in reserve |

### 4.6 Management without tedium **[ESTABLISHED]**

Bulk selection and mass evolution are essential. A large army must never mean clicking units one by one. See Section 5.4.

### 4.7 Army screen requirements **[PROPOSAL]**

- Shows each active slot, its family, its used and total capacity, and its units grouped by type and tier.
- Shows the reserve grouped by family.
- Supports drag-and-drop or one-click swapping of families between reserve and slots.
- Shows a power preview for each slot (total health, damage, key traits) so decisions are informed.

---

## 5. Unit families, branching evolution and merging

### 5.1 Unit families **[ESTABLISHED concept; roster PROPOSAL]**

A **unit family** is a group of related units that share a base recruit and an evolution tree. Families give armies identity and are the unit of swapping between reserves and slots.

Families are data-driven (see the architecture in `README.md`): a family is defined by content data, not hard-coded logic.

**Launch roster [PROPOSAL]:** three to four families. Possible archetypes, to be finalised:

| Archetype | Role | Notes |
|-----------|------|-------|
| Frontline melee | Durable, holds the line | Likely the starting family |
| Ranged | Damage from distance | Fragile, strong in numbers |
| Fast or flanking | Reaches back lines | Good against ranged |
| Strange or cursed | Thematically cosmic or eldritch | Strong fit with tone; may come from story outcomes |

Families unlocked by the princess storyline are covered in Section 10.

### 5.2 Branching evolution **[ESTABLISHED]**

- Units evolve from a base form into more advanced forms.
- Evolution **branches**. A unit can evolve into one of several options, so two armies of the same family can end up very different.
- More advanced forms cost more slot capacity (Section 4.2).

**Evolution tree shape [PROPOSAL]:**

```
Tier 1 (recruit) -> Tier 2 (2 branches) -> Tier 3 (1 to 2 per branch) -> Tier 4 (rare, special)
```

**Current prototype data.** The proposal above is still the long-term shape. The resources loaded today are narrower:

- Footman → Archer (2 Footmen, 4 Provisions) or Footman → Knight (3 Footmen, 4 Provisions).
- Knight → Warden (2 Knights, 6 Provisions). Knight → Justiciar is a roster direction only; there is no Justiciar resource or recipe yet.
- Ravager remains a unit resource for a future darker-aligned Human faction. No active Solace recipe produces it.
- The recruitable Goblin unit id is `slimebug` (display name Slimebug). Scumbucket is a Goblin ranged combat unit and Hobgoblin is a Goblin melee combat unit. Both use provisional stats. Slimebug → Scumbucket and Slimebug → Hobgoblin are the intended branches. Neither recipe, nor a Provisions cost, is in data. The implemented Goblin caster is the Goblin Shaman (`shaman`). The future legendary step, 10 Hobgoblins → Goblin Chieftain, is not in data yet.

For launch **[PROPOSAL]**: each family has a tier 1 unit, two tier 2 branches, and one tier 3 unit per branch (about 6 units per family). Tier 4 is reserved for special cases such as divine summons or rare cross-family results.

**Evolution requirements [PROPOSAL]:**

| Requirement | Options (to decide) |
|-------------|---------------------|
| Resource cost | Currency, evolution tokens, or both |
| Unit-count threshold | Evolve N lower-tier units at once, or evolve units individually |
| Battle-based triggers | Mid-battle objectives can grant evolution opportunities (Section 6.5) |

### 5.3 Merging **[PROPOSAL]**

The established design includes branching evolution and a small number of special cross-family combinations. **Merging** is proposed as the mechanism that combines units:

- **Same-family merging:** Several lower-tier units merge into one higher-tier unit (for example, N tier-1 become one tier-2). This is one way to implement evolution and consumes capacity predictably.
- **Cross-family merging (special combos):** see 5.5.

Whether evolution is "pay to upgrade each unit" or "merge several units into one" is **not finalised**. The merge model reduces visible unit count while raising per-unit power, which helps the performance budget. Both could be offered. Decide in prototyping.

### 5.4 Bulk selection and mass evolution **[ESTABLISHED as important]**

To avoid tedious management, the interface must support:

| Feature | Description | Release |
|---------|-------------|---------|
| **Select all of a type** | One action selects every unit of a given family, tier, or branch | **[LAUNCH]** |
| **Select by criteria** | Filter by family, tier, slot, reserve, or evolution eligibility | **[LAUNCH]** |
| **Mass evolve** | Evolve every eligible selected unit to a chosen branch in one action | **[LAUNCH]** |
| **Quantity selection** | "Evolve 10" or "Evolve max affordable" | **[LAUNCH]** |
| **Preview and confirm** | Shows resulting capacity use and cost before applying | **[LAUNCH]** |
| **Auto-evolve suggestions** | A "recommended" button for newer players | **[POST-LAUNCH]** |
| **Saved presets** | Save and apply army or evolution presets | **[POST-LAUNCH]** |

Rule of thumb **[PROPOSAL]**: no common management task should need more than a few clicks, regardless of army size.

### 5.5 Special cross-family combinations **[ESTABLISHED: small number]**

- A **small number** of special combinations merge units from different families into unique, powerful results.
- They are **deliberately rare and special**, not a general crafting system.

**Guidelines [PROPOSAL]:**

- Each combination has a clear recipe, such as "Family A tier 3 plus Family B tier 3".
- Results are visually and mechanically distinctive and fit the tone.
- Limit to two or three at launch.
- Because slots hold single families, a cross-family result needs a rule: it might occupy its own slot, or replace a unit in a slot. Not finalised.

---

## 6. Combat mechanics and battlefield objectives

### 6.1 Combat model **[ESTABLISHED principles]**

- **Automatic combat.** The player does not directly control units during battle.
- **Individual soldiers.** Every unit is a separate, visible entity with its own position, health, and behaviour.
- Battles should be **spectacular** and readable.

### 6.2 Simulation approach **[PROPOSAL]**

Aligned with the project architecture (gameplay logic separate from presentation):

- A **logic layer** simulates the battle: positions, targeting, attacks, health, deaths.
- A **presentation layer** renders what the logic reports: sprites, animations, effects.
- Battles should be able to run without any visuals, which makes balance testing and automated testing possible.
- Use a **fixed time step** (tick-based) simulation for determinism. `GameSession` already holds a seeded RNG, which enables reproducible bug reports and replays.

### 6.3 Unit behaviour **[PROPOSAL]**

| Aspect | Proposed approach |
|--------|-------------------|
| Movement | Units advance toward the nearest enemy or objective |
| Targeting | Default: nearest enemy. Unit types may have preferences (for example, ranged prefer weak targets) |
| Attacks | Melee and ranged, with cooldowns defined by unit data |
| Abilities | Defined as data (`AbilityData`) and resolved by logic code |
| Stats | Health, attack, defense, and speed (matching the current `UnitData` schema), extended as needed |
| Death | Units are removed on death. Persistence of casualties between battles is **not decided** |

**Casualties between battles [PROPOSAL, open question]:** Do units that die stay dead? Permanent loss raises tension and makes recruitment meaningful. Full restoration is simpler and less frustrating. A middle path restores a percentage of losses. Decide before economy tuning.

### 6.4 Battlefield layout **[PROPOSAL]**

- A single-screen battlefield, with the player's army on one side and the enemy on the other.
- Deployment positions follow slot order (slot 1 at the front, and so on), so the player has influence without micromanagement.
- Terrain or hazards are **[POST-LAUNCH]**.

### 6.5 Battlefield objectives **[ESTABLISHED]**

- Battles can contain **mid-battle objectives**.
- Completing an objective can **unlock evolution opportunities** during the fight.

**What this means in practice [PROPOSAL]:**

| Element | Proposal |
|---------|----------|
| Objective examples | Capture a point, destroy a totem, defeat an elite enemy, survive a timer, protect a unit |
| Reward | A temporary or permanent **evolution opportunity**: selected units may evolve, either immediately in battle or at the end of the battle |
| Interaction | Mostly automatic. Units head toward objectives by AI, and the player influences results through army composition |
| Failure | No hard penalty for failing an objective, only the missed opportunity |
| Frequency | Not every battle. Reserved for notable encounters |

**Open question:** Do units evolve live on the battlefield (spectacular, harder to build and balance) or does the objective grant an evolution reward after the battle (simpler)? **[PROPOSAL]** for launch: reward applied at the end of the battle, with a visible "evolution unlocked" effect during the fight. Live mid-battle transformation is **[POST-LAUNCH]**.

### 6.6 Spectacle **[ESTABLISHED as goal]**

- Large clashes, impactful hits, readable death effects, and dramatic ability moments.
- **[PROPOSAL] [LAUNCH]**: a **battle speed control** (1x, 2x, 4x) and a **skip** option, strongly recommended for repeat runs.

### 6.7 Enemies and bosses **[ESTABLISHED concept; details PROPOSAL]**

- Enemies are data-driven (matching the existing `EnemyData` schema, which reuses unit stats).
- Launch needs a small set of enemy types, a handful of elites, and a final boss. **[PROPOSAL]**

---

## 7. Unit upgrades, equipment and relics

### 7.1 Three layers of power **[ESTABLISHED]**

| Layer | Scope | Examples |
|-------|-------|----------|
| **Unit-specific upgrades** | A particular unit type or family | Improve a unit's health, attacks, or behaviour |
| **Equipment** | Attached to units | Weapons, armour, banners, charms |
| **Global relics** | Affect the whole army or the run | Passive bonuses, rule changes, reel modifiers |

Together these provide build variety on top of evolution.

### 7.2 Unit-specific upgrades **[ESTABLISHED concept; details PROPOSAL]**

- Upgrades target a specific unit type, so investing in a family keeps its value as units swap in and out.
- **[PROPOSAL]**: upgrades attach to the *unit type* (or family), not to individual soldiers. This keeps management tractable for large populations and works with bulk selection.
- Examples: "Spearmen deal bonus damage to cavalry", "Archers fire an additional arrow".
- **[PROPOSAL, open question]:** Do upgrades persist across an evolution or reset? Carry-over feels better but needs careful balance.

### 7.3 Equipment **[ESTABLISHED concept; details PROPOSAL]**

The core question is granularity: equipment on *each soldier* or on *a unit type or slot*? With dozens of visible soldiers, per-soldier equipment would be unmanageable.

| Option | Description | Status |
|--------|-------------|--------|
| **Slot-level equipment** | Equipment is attached to an army slot or unit type and applies to all its soldiers | **[PROPOSAL]**, recommended for launch |
| Per-soldier equipment | Individual items on individual soldiers | **[POST-LAUNCH]** at most, only for rare or champion units |

**[PROPOSAL]**: a small number of equipment slots per unit type (for example, weapon and armour). Visual representation on soldiers is optional. At launch, equipment is shown through icons and stat changes, with simple palette or sprite tweaks if time allows.

### 7.4 Global relics **[ESTABLISHED]**

- Relics are run-wide passive items, in the vein of other roguelikes.
- They affect the whole army or game rules, not specific units.
- They are the main source of **build-defining synergies**.

**Relic categories [PROPOSAL]:**

| Category | Example effects |
|----------|-----------------|
| Combat | Army-wide damage or defense bonuses, start-of-battle effects |
| Recruitment | Reel weighting, extra free spins, bonus recruits on matches |
| Economy | Extra currency, cheaper evolutions |
| Capacity | Small capacity bonuses, or reduced cost for certain tiers |
| Narrative | Relics tied to story choices and the ancient entity's nature |

**Launch target [PROPOSAL]:** about 15 to 20 relics, 10 to 15 equipment items, and a short list of upgrades per family. Counts are deliberately small; quality matters more than quantity.

### 7.5 Data-driven delivery **[ESTABLISHED architecture]**

Items and relics are **content data**, extending the existing `ItemData` and `GameDefinition` approach. Effects should be expressed through reusable effect definitions rather than one-off scripts, so new content is mostly data entry.

---

## 8. Divine sacrifices and legendary summons

### 8.1 Concept **[ESTABLISHED]**

- Rare **divine summons** exist in the game.
- Performing one requires **sacrificing entire unit populations**, not just a few soldiers.
- The result is a powerful, **legendary** being.
- These are rare, dramatic moments in a run.

### 8.2 Design intent **[PROPOSAL]**

- Create a high-stakes decision: give up a large part of the army for something extraordinary.
- Fit the protagonist's identity as an ancient entity: the cost of power is paid in followers.
- Reinforce the dark humour and cosmic horror tone (ritual solemnity mixed with deadpan callousness).
- Be spectacular on screen. Watching a population consumed and a legend appear is a showpiece moment.

### 8.3 How a sacrifice might work **[PROPOSAL]**

| Aspect | Proposal |
|--------|----------|
| Availability | Unlocked at specific map nodes (shrines, altars), via relics, or through story events. Not available on demand |
| Cost | An entire unit population (for example, all units of a family, or a defined number of capacity points) |
| Result | A single legendary unit that occupies a slot (or part of one) and uses significant capacity |
| Choice | Different sacrificed families lead to different legends, linking summons to the family system |
| Reversibility | None. Sacrifices are permanent for the run |
| Warning | Clear confirmation showing exactly what is lost |

### 8.4 Legendary units **[PROPOSAL]**

- Each legend is a single, distinctive, visually large unit with unique abilities.
- Legends should feel different from evolved units: a distinct mechanic, not just bigger stats.
- **Launch target:** one to three legendary summons. More are **[POST-LAUNCH]**.

### 8.5 Open questions

- Is the sacrifice amount fixed, or does it scale the result? (Scaling is more flexible but harder to balance.)
- How does a legend interact with slot capacity? (For example, it consumes the whole slot, or a flat large cost.)
- Is there a limit on legends per run? A limit of one or two helps keep them rare.
- Can a legend be lost in battle, and does it come back? Decide alongside the casualty rules in Section 6.3.

---

## 9. Campaign map, encounters and progression

### 9.1 Branching campaign map **[ESTABLISHED]**

- The campaign is played on a **branching map**.
- The player chooses a path, and different nodes offer different **encounters and rewards**.
- Encounters should be **meaningful**: choosing a route is a real strategic decision.

### 9.2 Map structure **[PROPOSAL]**

- A node-based, forward-only map with branching and rejoining paths.
- Run length is about 12 to 18 nodes ending in a boss, for a 30 to 45 minute run.
- **Launch target:** a single campaign map or act with a boss. Multiple acts are **[POST-LAUNCH]**.
- Maps can be generated from templates (hand-authored layouts with randomised node contents) to reduce risk and improve quality control.

### 9.3 Encounter types **[PROPOSAL]**

| Encounter | Description | Release |
|-----------|-------------|---------|
| **Standard battle** | A fight with a basic reward | **[LAUNCH]** |
| **Elite battle** | A harder fight with better rewards, possibly with an objective | **[LAUNCH]** |
| **Boss battle** | End-of-act fight | **[LAUNCH]** |
| **Recruitment node** | Extra or improved slot-machine access | **[LAUNCH]** |
| **Evolution or upgrade node** | Discounted or special evolution, or unit upgrades | **[LAUNCH]** |
| **Shrine or altar** | Divine sacrifice opportunity | **[LAUNCH]** (at least one) |
| **Story event** | Narrative choice with consequences, including the princess storyline | **[LAUNCH]** |
| **Relic or equipment reward** | A choice of items | **[LAUNCH]** |
| **Shop** | Spend currency on items | **[POST-LAUNCH]** or merged into other nodes |
| **Rest or recovery** | Recover casualties, if casualties persist | Depends on Section 6.3 |

### 9.4 Rewards and economy **[PROPOSAL]**

- Keep currencies few: one general currency for spins, evolutions, and purchases, plus special tokens for rare things.
- Elite and risky routes offer better rewards, so path choice is a trade-off between safety and power.
- Economy tuning depends on open decisions (casualties, evolution model, spin costs). Plan a dedicated tuning pass.

### 9.5 Progression within a run **[PROPOSAL]**

- Enemies scale in strength and composition as the map progresses.
- The player's power scales through recruitment, evolution, equipment, relics, and legendary summons.
- Slot expansion (from three toward eight) is a major progression beat. A launch run might expand from three to five slots.

### 9.6 Difficulty and replayability **[PROPOSAL]**

- Randomised map contents, slot machine results, and reward choices drive variety.
- Different story outcomes unlock different families, adding variety between runs.
- Selectable difficulty levels and endless modes are **[POST-LAUNCH]**.

---

## 10. Narrative premise, ancient entity and princess storyline

### 10.1 The protagonist **[ESTABLISHED]**

- The player character is an **ancient, weakened entity**.
- It was **imprisoned** and now seeks **revenge**.
- Being weakened explains why it must rebuild its power through an army and grow stronger over the campaign.

### 10.2 The central mysteries **[ESTABLISHED]**

The following are **deliberately unrevealed** and must remain mysterious:

- The entity's **identity**.
- Its **original form**.
- The **true reason** for its imprisonment.

**Storytelling guidance [PROPOSAL]:**

- Treat the mystery as a feature. Offer hints, contradictory accounts, and unreliable narrators, but no definitive explanation.
- The entity's own voice can be cryptic, imperious, or darkly comic. It may not fully remember itself.
- Even at the end of the campaign, the full truth stays withheld. Players should come away with theories, not a lore dump.
- Keep the writing volume small. A few strong lines beat a lot of text.

### 10.3 The princess storyline **[ESTABLISHED]**

- There is an **early branching storyline** involving a **princess**.
- The princess's **fate can unlock different unit families**. Her outcome matters mechanically as well as narratively.

**Possible shape of the branch [PROPOSAL, not finalised]:** these outcomes illustrate the idea only.

| Outcome | Narrative idea | Unlock idea |
|---------|----------------|-------------|
| **Spare or free her** | She becomes an unlikely, reluctant ally or a thorn in the entity's side | A family with a loyal or noble flavour |
| **Sacrifice or corrupt her** | The entity uses her as a cost or conduit | A family with a cursed or eldritch flavour |
| **Ignore or abandon her** | Her kingdom's fate unfolds without the player | A third result, or a family tied to her kingdom's collapse |

**Launch scope [PROPOSAL]:** two branches of the princess story, each unlocking one distinct family, with a third optional if time allows. The branch should occur **early in the run** so it shapes the rest of it.

The princess's identity, her relationship to the entity, and any connection to the imprisonment are **open**. Any tie to the central mystery should deepen it rather than solve it.

### 10.4 Narrative delivery **[PROPOSAL]**

Keep delivery cheap and effective for a small team:

- Text-based story events at map nodes, with static stylised placeholder panels.
- Short narrator or entity lines before and after battles.
- No voice acting, cutscenes, or branching dialogue trees at launch.
- Story choices are **data-driven** events (consistent with the project's data-driven architecture), so writers can add events without code.

### 10.5 Story and mechanics tie-in **[PROPOSAL]**

- Story outcomes unlock unit families and relics.
- Divine sacrifices are framed as the entity consuming its followers.
- The slot machine can be framed as a cursed or eldritch device, a quirk of the entity's weakened state.

---

## 11. Tone, atmosphere and visual direction

### 11.1 Tone **[ESTABLISHED]**

| Element | Role |
|---------|------|
| **Grimdark fantasy** | A harsh, morally compromised world of war and decay |
| **Cosmic horror** | Vast, incomprehensible, ancient forces. The protagonist is part of this |
| **Dark humour** | Deadpan, irreverent commentary that undercuts the grimness |
| **Spectacular battles** | Big, satisfying, visually exciting clashes |

### 11.2 Balancing the tone **[PROPOSAL]**

- Humour comes from the protagonist's imperious attitude, the cheapness of life in its army, and the juxtaposition of a slot machine with ancient horror.
- Avoid constant jokes that dilute the horror, and avoid constant doom that makes the humour feel out of place. Alternate.
- Cosmic horror works best through suggestion. Lean on the unrevealed identity and form of the entity.
- Battles are where the spectacle lives, so they may be loud and fun even in a grim setting.

### 11.3 Visual direction **[PROPOSAL]**

The project currently uses placeholder graphics only. This direction is a proposal to guide future asset work.

| Aspect | Proposal |
|--------|----------|
| Style | 2D, stylised and readable. Simple silhouettes work well for large armies |
| Palette | Dark, muted base with strong accent colours for factions, abilities, and the slot machine |
| Units | Distinct silhouettes per family so armies read at a glance. Colour or shape coding by tier |
| Effects | Punchy hit effects, screen shake, and blood or ichor kept stylised |
| UI | Clean, dark, readable, with ritualistic or occult flavour in framing |
| The entity | Rarely shown directly. Suggested through shadows, voice, and effects (supports the mystery) |
| Slot machine | A visual highlight. Make it feel cursed, tactile, and thrilling |

**Production principle:** make the game look good with a small number of reusable assets. Prioritise readability and effects over detailed animation.

### 11.4 Audio direction **[PROPOSAL]**

- Ominous, atmospheric music, with percussion-driven intensity in battle.
- Strong, satisfying slot machine sound (reel spin, stops, wins). It is a core part of the excitement.
- Weighty combat sounds, layered so large battles stay clear and not noisy.
- Voice acting is not planned.

### 11.5 Readability and accessibility **[PROPOSAL]**

- Large battles must stay legible: clear team colours, distinct unit shapes, limited visual noise.
- Basic accessibility: scalable text, colour-blind-friendly team indicators, and options to reduce screen shake and flashing.

---

## 12. Initial commercial release scope

### 12.1 Scope philosophy **[PROPOSAL]**

The target is an **ambitious eight-week** schedule for a **small team**. That is very tight for a commercial Steam release, so scope discipline is the primary risk control.

> **Honest assessment:** Eight weeks for a polished, content-complete commercial release of this design is a stretch. The plan below is the *minimum shippable* version of the design. If the schedule slips, cut content (families, relics, encounters) before cutting the quality of the core loop.

Guiding rules:

1. **Prove the core loop first.** The slot machine, army screen, auto-battles, and map must be fun before adding content.
2. **Content is data.** Build the pipelines once, then add content cheaply.
3. **Cut content, not identity.** The slot machine, individual soldiers, branching evolution, bulk management, and divine sacrifice are what make the game distinct.
4. **Placeholder first, polish last.** Replace placeholder visuals only in the final stretch.

### 12.2 Launch-critical features **[LAUNCH]**

All numbers are **[PROPOSAL]**.

| Area | Launch scope |
|------|--------------|
| **Core flow** | Main menu, new run, run end, restart (main menu and game transition already exist) |
| **Battle** | Automatic simulation with individual visible soldiers, speed controls, victory and defeat |
| **Slot machine** | One machine, three reels, hold or lock, a few free and paid spins, one or two jackpot results |
| **Army** | Three starting slots, expansion to five during a run, capacity per slot, reserves, swapping between battles |
| **Families** | 3 or 4 families (including those unlocked by the princess story), about 6 units each |
| **Evolution** | Branching evolution, bulk select, mass evolve with preview and confirmation |
| **Cross-family combos** | Two or three special combinations |
| **Objectives** | One to three objective types that grant an evolution opportunity (applied after battle) |
| **Upgrades, equipment, relics** | About 15 to 20 relics, 10 to 15 equipment items, a few upgrades per family |
| **Divine summons** | One to three legendary summons at a shrine, with a clear sacrifice interface |
| **Campaign map** | One branching map or act of 12 to 18 nodes with standard, elite, boss, recruitment, evolution, shrine, event, and reward nodes |
| **Enemies** | Small roster of enemy types, a few elites, one final boss |
| **Narrative** | Intro, princess branch (two outcomes minimum), short story events, an ending that preserves the mysteries |
| **UI** | Army management screen with bulk tools, map screen, battle HUD, settings, pause |
| **Audio and visuals** | Cohesive pass from placeholder to final, core sound effects, one or two music tracks, readable battle effects |
| **Save** | Save and continue for an in-progress run, settings persistence |
| **Platform** | Steam build, store page assets, basic achievements |
| **Quality** | Stable performance at maximum army size, no game-breaking bugs, basic balance pass |

### 12.3 Suggested eight-week milestones **[PROPOSAL]**

A rough plan only. Adjust to the real team size and skills.

| Week | Focus | Exit criteria |
|------|-------|---------------|
| **1** | **Foundations and data.** Extend the data schema (families, evolution, capacity). Battle simulation skeleton | Data-driven units load. A simple auto-battle runs headless |
| **2** | **Battle prototype.** Individual soldiers on screen, basic combat, simple enemies, performance check | A watchable battle with dozens of units at a stable frame rate |
| **3** | **Army and recruitment.** Slots, capacity, reserves, slot machine v1 | Spin to recruit, fill slots, fight a battle |
| **4** | **Evolution and bulk tools.** Branching evolution, mass selection and evolve | Evolve a whole army in a few clicks |
| **5** | **Campaign map and run structure.** Map, encounter types, rewards, run end | A full run from start to boss with placeholder content |
| **6** | **Content and systems.** Relics, equipment, upgrades, objectives, divine summons, princess story | Feature-complete, with content in place |
| **7** | **Polish and balance.** Audio, effects, balance, UI polish, save and load, bug fixing | Release-candidate quality |
| **8** | **Release preparation.** Steam integration, store page, testing, final fixes, build and submit | Submitted and ready to launch |

**Risk note [PROPOSAL]:** Steam store page and review lead times are outside the team's control. Create the store page early (weeks 1 to 3) rather than at the end, and treat the final week as buffer for submission and fixes, not new features.

### 12.4 Cut list, in order if time runs short **[PROPOSAL]**

Cut from the top first:

1. Per-family tier 3 branches reduced to a single path
2. Third princess outcome
3. Slot expansion beyond four slots
4. Cross-family combinations reduced to one
5. Equipment reduced to a single slot type
6. Jackpot events
7. Number of relics and enemy types
8. Number of families from 4 to 3

**Do not cut:** the slot machine, bulk evolve tools, individual visible soldiers, battle speed controls, save and continue, or stable performance. These define the game or are essential for quality.

### 12.5 Definition of done for launch **[PROPOSAL]**

- A player can complete a full run from start to boss and see an ending.
- Two runs feel noticeably different due to recruitment, families, evolution, and story choices.
- Army management never feels tedious.
- The game runs stably on a modest PC at maximum army size.
- The mysteries around the protagonist are intact.

---

## 13. Future possibilities

Everything in this section is **[POST-LAUNCH]**. None of it is required for release and none should be built before launch-critical work is complete. These are ideas, not commitments.

### 13.1 Content expansion

- More unit families, deeper evolution trees, and more tier 4 units
- More legendary summons and more cross-family combinations
- Additional acts, biomes, and enemy factions
- Expanded relic, equipment, and story event pools
- Additional princess outcomes and further branching storylines

### 13.2 Systems expansion

- Slots six to eight, completing the planned expansion to eight
- Slot machine upgrades: reel editing, nudges, special machines
- Live mid-battle evolution
- Terrain, hazards, and richer battlefield objectives
- Per-soldier equipment for champion units
- Meta-progression such as a permanent unlock tree
- Saved army presets and auto-evolve suggestions

### 13.3 Modes and replayability

- Difficulty tiers and ascension-style modifiers
- Daily or weekly seeded challenge runs (the seeded RNG in `GameSession` supports this)
- Endless mode
- Custom or challenge runs with special rules

### 13.4 Quality of life and platform

- Controller and Steam Deck optimisation
- Additional localisation
- Cloud saves, more achievements, and statistics screens
- Mod support, enabled by the data-driven content approach
- Steam Workshop for custom units or events

### 13.5 Narrative

- Expanded lore that continues to preserve the central mysteries
- New perspectives or characters
- Optional voice lines for the entity

### 13.6 Possible larger projects

- Console ports
- Sequels or expansions that explore the entity's origin, if the team chooses to
- Spectator or replay tools for sharing impressive battles

---

## Appendix A. Consolidated open questions

These need decisions before or during prototyping. Each is currently a **[PROPOSAL]** or unknown.

| # | Question | Section | Needed by |
|---|----------|---------|-----------|
| 1 | Do units die permanently between battles? | 6.3 | Before economy tuning (week 3) |
| 2 | Is evolution per-unit payment, merging, or both? | 5.3 | Week 1 (data schema) |
| 3 | Final slot capacity values and tier costs | 4.2 | Week 3 |
| 4 | Slot machine symbols, reel count, and payout design | 3 | Week 3 |
| 5 | Maximum on-screen soldiers (performance budget) | 4.3 | Week 2 |
| 6 | How cross-family results fit into single-family slots | 5.5 | Week 6 |
| 7 | Live or end-of-battle evolution from objectives | 6.5 | Week 5 |
| 8 | Do unit upgrades survive evolution? | 7.2 | Week 4 |
| 9 | Sacrifice amount: fixed or scaling | 8.5 | Week 6 |
| 10 | Which families does each princess outcome unlock? | 10.3 | Week 5 |
| 11 | How and when slots expand | 4.1 | Week 5 |

## Appendix B. Relationship to the current codebase

The current project (see `README.md`) already provides pieces this design builds on. This appendix is informational and does not change the codebase.

| Design need | Existing foundation | Likely extension (not yet done) |
|-------------|---------------------|---------------------------------|
| Data-driven units, abilities, items, enemies | `GameDefinition`, `UnitData`, `AbilityData`, `ItemData`, `EnemyData`, `GameData` autoload | Add family, evolution, and capacity cost fields |
| Logic separate from presentation | `scripts/logic/`, `scripts/presentation/` | Battle simulation and army logic in `logic/` |
| Decoupled systems | `EventBus` autoload | New signals for recruitment, evolution, and battle events |
| Flow control | `GameManager` | Run states: map, preparation, battle, run end |
| Run state and seeded randomness | `GameSession` | Army, slots, reserves, currency, relics, map progress |
| Main menu and game scene | `scenes/main_menu`, `scenes/game` | Map, army, slot machine, and battle scenes |
