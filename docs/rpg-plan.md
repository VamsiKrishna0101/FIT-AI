# SetCraft RPG plan — "Level up in real life, with Mochi"

Written 2026-12-19. A plan only: we build it one step at a time, and each step
starts with a prototype the founder approves before any app code.

## What we take from Arise (and what we do better)

Arise: Level Up Workout Game (4.8 stars, 21K ratings) proves that Gen Z will pay for a workout
app that feels like an anime power-up. What its players like (from reviews):

- Daily Quests, and missing one **costs XP**, which keeps people consistent.
- Levelling up, workouts ranked **E to S**, "aura farming", victory photos.
- Anime-style challenge workouts (for example, 100 push-ups + 100 squats + a run).

What its players complain about, and how we win there:

- **Paywall before you can try anything.** Our free tier is all of training plus XP.
- **No pause when sick or injured, so progress is lost.** We add a Rest / Injury shield.
- **Unclear how quests and workouts connect.** One loop: your plan *is* your quest.
- **No real character.** We have Mochi, a companion that reacts, grows and wears outfits.
  Arise has a rank; we have a rank *and* a buddy.

We copy the feeling, not the content: no anime names, characters, logos or art.
Ranks, words and visuals are our own, in black and white, with Mochi's flavour
colour as the only colour.

## The core loop

```
Open app → Today's Quests (from your plan)
   → Train (XP for each set, live)
   → VICTORY cutscene (XP, loot, rank bar, Mochi powers up)
   → Share card / Mochi goes on an expedition
   → Come back: expedition loot, streak, next quest
```

## Language (our own words)

| Thing | Name |
|---|---|
| Ranks | **E → D → C → B → A → S → SS** (each rank has 5 tiers: C1…C5) |
| Currency | **Aura ✦** (exists) |
| Daily tasks | **Daily Quests** |
| Weekly goal | **Weekly Boss** |
| Stats | **STR, END, PWR, CORE, VIT** (from real lifts) |
| Workout end | **VICTORY** |
| Missed day protection | **Shield** |

---

## Step 1 — VICTORY: the workout-complete cutscene (the first fix)

The moment the founder called cheap. It has to feel premium **every** workout, not only on a level-up.

**The scene (about 4 s, tap to skip):**
1. **Impact:** a white flash, a heavy vibration, a bass hit. Mochi slams into the middle of the
   screen with squash and stretch.
2. **Hero number:** a huge **+55 XP** counts up, with a tick sound and light vibration;
   white particles stream into Mochi.
3. **Loot drop:** chrome reward cards land and stack (WORKOUT +40, 3 EXERCISES +15,
   NEW PR +25, STREAK x3), each with a "clack".
4. **Rank bar:** a thick white bar charges up with a glowing tip. On a level-up: the energy
   aura (already approved), "LEVEL UP" slams in. On a rank-up: a separate, bigger scene.
5. **Victory card:** Mochi in a victory pose, the workout stats, streak, rank, and buttons for
   **Share** and **Victory photo** (this also earns the weekly photo XP we already have).

**How it's built:**
- An HTML prototype first, for approval (`artifacts/mochi-design/victory-v1.html`).
- Flutter: particles, count-up, card drop and bar are done in code.
- Mochi's motion: a Rive file with idle, land, cheer, power-up and victory states.
  First version done by us; if it isn't premium enough, hire a Rive animator.
- 5 short sound effects and matched vibration patterns. Respects reduce-motion and silent mode.

**Done when:** a normal 3-exercise workout feels like a win, and the founder approves it on
the phone.

## Step 2 — Ranks E → SS, and a better level curve (numbers APPROVED 2026-12-19)

- **Levels 1–100.** XP for the next level = `50 + 15 × (level − 1)`, capped at **600**.
  Level 2 needs 50, so the first workout always levels you up.
- **Ranks by level band, no tiers:** shown as "LV 23 · C RANK".

| Rank | Levels | Total XP | Casual (~300/wk) | Regular (~400/wk) | Hardcore (~600/wk) | Look |
|---|---|---|---|---|---|---|
| E | 1–9 | 0 | start | start | start | Iron (gunmetal) |
| D | 10–19 | 990 | ~3 wk | ~2.5 wk | ~1.5 wk | Bronze |
| C | 20–34 | 3,515 | ~3 mo | ~2 mo | ~6 wk | Silver |
| B | 35–49 | 10,115 | ~8 mo | ~6 mo | ~4 mo | Gold |
| A | 50–69 | 19,040 | ~15 mo | ~11 mo | ~7 mo | Diamond (icy blue) |
| S | 70–89 | 31,040 | ~2 yr | ~18 mo | ~1 yr | Mythic (purple, glows) |
| SS | 90–100 | 43,040 | ~2.8 yr | ~2 yr | ~1.4 yr | Prism (holographic rainbow) |

- Rank gems are the one colourful thing outside Mochi (founder, 2026-12-19): faceted hex gems with the rank letter.
- **Aura:** +35 for each level-up; rank-up bonus D 100, C 200, B 300, A 500, S 800, SS 1,500,
  plus a rank-only item for Mochi (item comes with the shop).
- **Missed day** (with Daily Quests): −10 XP, but never drop below the start of your
  current level, so a level or rank is never lost.
- Existing XP is kept and simply re-counted on the new curve.
- Re-check the timings when Daily Quests add more XP a week.
- **Rank-up cutscene:** the rarest, biggest moment (see victory-v1.html, "Rank up").

## Step 3 — Daily Quests (the quest window)

- A sharp black-and-white "quest window" on Today, with **3 quests a day**, built from
  the user's plan:
  - Main: finish today's workout.
  - Side: log 12 sets / hit a PR / check in.
  - Rest days: a recovery quest (stretch, walk, check in).
- All 3 done = a **bonus chest** (Aura + XP).
- **Streak** with a flame on Mochi.
- **Missed day, soft penalty:** the streak breaks and a small XP debt shows up
  ("−10 XP, Mochi is sad"). Earn it back with a **Comeback Quest**. Never a negative level.
- **Shield:** mark a day as sick, injured or travelling; the streak is protected (a few per
  month free, more for Pro).

## Step 4 — Stats from real lifts

- **STR** (heavy compound weight), **END** (volume and reps), **PWR** (explosive moves),
  **CORE** (core work), **VIT** (consistency and recovery).
- They grow from real logged sets, using the exercise library's muscle and gear data.
- **Muscle ranks** on the body map: each muscle gets its own E→S rank. "Your chest is C3."
  Nobody else does this as well, because we already have the anatomy atlas.
- Shown as a stat card on the Mochi profile; changes show up in VICTORY ("STR +2").

## Step 5 — Mochi comes alive

- Full Rive character: idle breathing, tap reactions, sleepy at night, hyped before a
  workout, proud after.
- **Expeditions (Finch-style):** after a workout Mochi leaves for a few hours and comes back
  with Aura, a rare item or a story line. A reason to open the app tomorrow.
- **Evolution by rank:** a stronger aura, an aura trail, a crown at S rank. Same Mochi, more
  power.

## Step 6 — The Aura shop and outfits

- Outfits (hoodie, headband, shades, chains), aura trails and Today backgrounds.
- Vector/Rive parts stored once in the app, owned items on the server.
- No paid random boxes. Pro gets a monthly exclusive item and an Aura bonus.

## Step 7 — Social and sharing

- Victory and rank-up share cards sized for TikTok and Instagram stories (free marketing).
- **Weekly recap** cutscene every Monday.
- Later: friends, a friends leaderboard, co-op Weekly Boss.

## Step 8 — Weekly Boss and Trials

- **Weekly Boss:** the weekly volume goal shown as a boss with an HP bar. Every set does
  damage. Beat it for a big chest.
- **Trials:** our own challenge workouts ranked E–S (for example, "Iron Hundred": 100 push-ups,
  100 squats, 2 km). Clearing a Trial unlocks a title.

---

## Free vs Pro (fits the freemium decision)

| Free | Pro |
|---|---|
| XP, levels, ranks, VICTORY cutscene | More Shields per month |
| Daily Quests, streak, basic stats | Muscle ranks, detailed stats |
| Mochi, basic outfits, share cards | Exclusive outfits, Aura bonus, Trials |

## Order and rough size

| # | Step | Size |
|---|---|---|
| 1 | VICTORY cutscene | Prototype ½ day, app 1–2 days (+ Rive) |
| 2 | Ranks + level curve | 1 day |
| 3 | Daily Quests + streak + Shield | 2–3 days |
| 4 | Stats + muscle ranks | 2–3 days |
| 5 | Mochi Rive + expeditions | 3–5 days (art is the hard part) |
| 6 | Aura shop | 3 days |
| 7 | Share + weekly recap | 1–2 days |
| 8 | Weekly Boss + Trials | 2–3 days |

Rules for every step: black and white only, server-owned rewards (never paid twice),
a reward never blocks saving a workout, and the founder approves the prototype first.
