# Mochi gamification proposal

Research date: 2026-12-18. Proposal only; no product changes or deployment.

## Direction

Make Mochi a customizable gym companion with a tiny personal gym. The loop is: follow your training/recovery plan, receive a short Mochi reaction, earn permanent XP and spendable coins, customize Mochi and the gym, then unlock the next milestone. Keep the heart/jelly identity recognizable while testing a rounder silhouette with small arms/feet and clear accessory attachment points. Do not turn the character muscular as a consequence of user weight or exercise volume.

Treat Gen Z appeal as a design hypothesis to test, not a demographic fact: expressive accessories, collectible sets, short animations, optional social sharing, concise friendly copy and user control over effects. Preserve the existing dark fitness UI; put colorful playfulness in Mochi's space and celebrations.

## Research and implications

- Finch connects completed goals to companion energy/adventures and separates that progression from spendable Rainbow Stones. Its shops include clothing, colors and home furnishings. Adapt the emotional connection, customization and long-term collection; use only two progression measures initially (XP and coins).
- Finch offers seasonal rewards and free/premium tracks. Its micropet lab attaches an egg to a goal and hatches it after seven completions. Adapt visible progress toward a chosen collectible later, after the basic economy works.
- The relevant LiftUp appears to be Tanveer Dhaliwal's LiftUp Fitness and Gym Tracker (App Store ID 6760911569). Its release notes describe workout-earned Ironmarks, a market with profile cosmetics/themes, and events that multiply XP/currency. This is listing research, not a hands-on audit. There are other unrelated LiftUp apps; confirm the intended app if needed.
- Habitica links tasks to XP, gold, equipment and group quests. Its penalties/group damage are unsuitable for the supportive direction proposed here.
- Duolingo illustrates flexible streak protection and cooperative friend quests. Adapt to weekly training commitments rather than daily workout streaks.
- A Nature megastudy of 61,293 gym members found the top intervention offered microrewards for returning after a missed workout. It does not establish that virtual cosmetics or these proposed values will improve Setcraft retention. Test comeback encouragement instead of punishment.

## Mochi experience

Home: a compact Mochi card with level, coins, today's plan and one chosen cosmetic goal. Tap for Mochi's space (wardrobe, room and shop); events become another section later. Keep workout start accessible directly from Home.

During exercise: small cheer after an exercise is completed, not a modal after every set. Optional haptics and reduced-motion support. Workout end: one summary with earned XP/coins, progress toward the next level and any earned item. Automatically grant rewards; do not make users lose earned rewards by forgetting to claim.

Art exploration comes first: compare the current heart/jelly silhouette, a rounder mochi silhouette and a small gym-creature variation. Test recognition at 32/64 pixels, appeal in the existing UI and whether a user wants to customize it. Prepare idle, wave, thinking, cheer, recovery and welcome-back states; accessories must work with every state. Missing a day never makes Mochi sick or angry.

## Initial economy (tunable proposal)

| Action | XP | Coins | Rule |
|---|---:|---:|---|
| Complete an exercise | 5 | 0 | First eligible completion only; cap 6 rewarded exercises per day |
| Complete a workout | 40 | 20 | Once per day; require at least one completed exercise with a logged working set |
| Complete a planned recovery check-in | 15 | 10 | Once on a scheduled recovery day; no extra workout needed |
| Meet the weekly training commitment | 50 | 30 | Once per week against the recorded weekly commitment |
| Comeback encouragement | 0 | 0 | Welcome-back animation; test a modest bonus later |

With three workouts and four recovery check-ins, a user could earn 130 coins weekly before the weekly bonus. Initial prices: small accessories 30–60, outfits 120–180, backgrounds 200–300. Aim for the first chosen item in the first two workout sessions. Give a free starter accessory so customization starts immediately. Check price/earning ratios in actual usage; these numbers are not established best practices.

XP is lifetime progress and cannot be spent. Coins buy cosmetics. No rewards proportional to weight lifted, calories burned, calorie restriction or body weight lost. Personal records can receive a badge/animation without creating a reason to chase unsafe numbers.

Undoing/re-completing the same exercise never earns twice. Reconcile corrections against the reward ledger; do not silently create negative balances. Imported historical workouts do not receive new currency. Late/offline completions use a defined local activity date and an idempotent server event. Define timezone-change handling before launch. Training-day rearrangements may preserve the week's target; target reductions must not repeatedly grant weekly bonuses.

## Shop and collections

Start with 12–16 items: beanie, headphones, headband, round glasses, oversized hoodie, shoes, wristbands, water bottle, small dumbbell prop and several gym backgrounds. Preview an item on Mochi before purchasing. Show owned/equipped clearly. No duplicate purchases and no random paid boxes. A permanent catalog is simpler to validate than a rotating shop; add a weekly featured shelf later without removing purchased items or manufacturing urgency.

Later sets: Midnight Gym, Cozy Recovery, Arcade Club and Campus Training. Completion badges and share cards use Mochi, outfit and milestones; body metrics/photos are private unless explicitly included by the user.

## Phases and acceptance gates

### Phase 0 — Character and interaction prototype

Deliver three silhouette studies, one chosen character sheet, animation/accessory specifications and clickable Home → workout reward → wardrobe flow. Test with 5–8 people from the intended audience as qualitative discovery, not statistical validation. Gate: recognizable Mochi, understandable reward loop and desire for at least one collectible.

### Phase 1 — Reliable rewards and first unlock

Deliver server-owned XP/coin ledger, workout/exercise/recovery reward triggers, a Home card, short workout-end celebration and one free plus several earnable accessories. Introduce a minimal wardrobe so currency has a concrete use. Gate: retries, reconnects, completion toggles and simultaneous device requests cannot duplicate rewards; normal workout completion still succeeds if reward presentation fails. Preserve the existing paid-plan activation boundary.

### Phase 2 — Full wardrobe and cosmetic shop

Deliver 12–16 items, previews, purchase/equip flows, inventory sync and small personal gym backgrounds. Gate: atomic balance deduction + ownership grant, no negative balances, no duplicate purchases, equipped items survive reinstall/sign-in and animation slots align.

### Phase 3 — Quests, weekly consistency and first event

Deliver plan-relative weekly commitments, recovery-day tasks and a 14-day optional event called Build Mochi's First Gym. Example six-step track: poster → mat → headphones → bench decor → room lighting → full room scene. Earn at most one stamp per eligible training/recovery day; allow completion with 8 qualifying days out of 14 and retain earned rewards. Completion never requires adding workouts beyond the plan. Publish rules before the event starts; use server-controlled configuration. Gate: no pressure to train daily and progress is explainable.

### Phase 4 — Social and recurring content

Deliver optional 2–5 person squad quests based on each person's plan adherence, encouragement reactions and private-by-default share cards. Avoid raw lifting-volume rankings across different bodies/experience levels. Build moderation/reporting controls before public social features. Add seasonal collections only when there is capacity to produce and test new assets regularly.

### Phase 5 — Monetization experiments

Keep base Mochi, earned inventory and a meaningful earnable catalog available across subscription changes. Premium can add cosmetic bundles/room themes and an extra event cosmetic track. Keep paid workout activation as it currently works. Avoid selling progression multipliers initially; earning and pricing should be understandable first. Evaluate conversion alongside satisfaction and training adherence, not time spent in the shop alone.

## Implementation fit

Current starting points: mobile/lib/features/onboarding/components/coach_mascot.dart already implements moods and animation; backend UserWorkoutItem has completion state/timestamps, WorkoutSetLog records sets and WorkoutSession records sessions. These are candidate integration points, not a completed schema review.

Proposed persistence: GamificationProfile, RewardEvent, WalletTransaction, CosmeticItem, UserCosmetic, QuestProgress and EventProgress. Give every reward a unique user/action/source key. Make purchases transactional. Award from trusted completion transitions rather than an endpoint accepting client-supplied coin amounts. Commit workout logging independently of cosmetic presentation; use a recoverable outbox/reconciliation process if awarding happens asynchronously. Version economy rules so support can explain old rewards.

Instrument reward earned, first item unlocked, item equipped, shop visit, quest progress and reward failures. Compare completed planned sessions, day-7/day-30 retention, return after a missed session and first customization against a baseline/control. Watch for suspicious completion toggling, longer logging flows, notification opt-outs and rewards encouraging extra sessions. Define numeric rollout targets from baseline data rather than inventing them now.

## Sources

- Finch home: https://help.finchcare.com/hc/en-us/articles/37780000231309-Exploring-the-Finch-Home-Page
- Finch economy: https://help.finchcare.com/hc/en-us/articles/37780134479757-Energy-vs-Rainbow-Stones
- Finch shops: https://help.finchcare.com/hc/en-us/articles/37935977276813-Shops-in-Finch-Outfits-Travel-and-More
- Finch events: https://help.finchcare.com/hc/en-us/articles/37780438941965-Seasonal-Event-Overview
- Finch micropets: https://help.finchcare.com/hc/en-us/articles/37780505907469-Using-the-Micropet-Lab
- LiftUp listing and version history: https://apps.apple.com/us/app/liftup-fitness-and-gym-tracker/id6760911569
- Habitica: https://habitica.com/static/features
- Duolingo: https://blog.duolingo.com/how-duolingo-streak-builds-habit/
- Gym attendance study: https://www.nature.com/articles/s41586-021-04128-4
