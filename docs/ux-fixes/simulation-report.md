# Simulation before and after (#40, group engine)

Run on 2026-12-23. Before = base `0f4eecb`, after = `fix/engine` `ef36073`. Both ran the same 129 made-up athletes day by day on the real engine, with the fixed hash seed CI uses. These are fictional athletes: no real athlete trained with any of this, and a clean simulation doesn't prove that a plan is right for a person.

## Result

- **After: no check failed in 129 scenarios, and no safety check fired.** The self-test, where broken plans must be caught, passed too.
- **Before: 13 failures, none of them safety.** Twelve were one athlete with 20 minutes who got more than 20 (Rugby back, 21); one was a missing lighter week that came from the check comparing a full-body day with a one-half day. The first is fixed in the engine, the second in the check.
- **The same plan every time.** All 129 athletes got identical workouts under a second, random hash seed.
- **No equipment the athlete didn't list.** Counted apart from the engine: 32,971 exercises against each athlete's own list. Sixteen need a wall or a step (stairs) for an athlete with only their body; the catalogue counts both as always there.
- The new checks (first days, under 14, chest pain, hard run first) exist only in the newer simulator. The base was not measured with them, so "before" says nothing about those rules.
- The simulator mirrors the app's own glue (`TodayEngine`, `GymHistoryBuilder`, `WeeklyPlan`) by hand. That app code itself needs the first Mac build.

## Checks that fired, all 129 scenarios

| Check | What it means | Before | After |
|---|---|---|---|
| SIM-FEAS-ESTIMATE-LOW | the shown minutes and the real minutes are far apart | 599 | 16 |
| SIM-BAL-NO-POWER | weeks without fast work | 30 | 30 |
| SIM-COND-REDUNDANT-ENDURANCE | endurance on top of a sport that already has it | 27 | 9 |
| SIM-BAL-PULL | more pushing than pulling | 19 | 19 |
| SIM-PROG-FLAT | an exercise that never goes up | 15 | 14 |
| SIM-DUR-OVER-CEILING | longer than the time the athlete has (fail) | 12 | 0 |
| SIM-FEAS-CROWDED-30 | too much in 30 minutes | 6 | 6 |
| SIM-BAL-LOWER-GAP | long gap without leg work | 6 | 6 |
| SIM-FEAS-LONGER-THAN-SAID | takes longer than it says | 5 | 0 |
| SIM-DELOAD-OMITTED | lighter week not lighter (fail) | 1 | 0 |

The warnings that stay (pulling, no power, flat progress) were there before and are not made worse. They are open questions for a strength coach.

## By age

Working sets leave out warm-up, stretching and easy movement. Minutes are the simulator's realistic ones.

| Age | Athletes | Workouts | Minutes each, average | Longest | Working sets each | Failures | Warnings |
|---|---|---|---|---|---|---|---|
| 13 | 6 | 157 → 161 | 22.2 → 20.4 | 38 | 9.3 → 8.6 | 1 → 0 | 7 → 6 |
| 15 | 18 | 443 → 440 | 27.6 → 24.6 | 70 → 58 | 11.0 → 10.2 | 0 | 72 → 25 |
| 17 | 31 | 829 → 833 | 34.2 → 30.9 | 83 | 14.0 → 13.8 | 0 | 217 → 19 |
| 21 | 4 | 189 → 164 | 38.5 → 34.3 | 81 → 67 | 16.3 → 14.3 | 12 → 0 | 23 → 8 |

## The first three workouts

Shown minutes and all sets, warm-up included. Two starts to notice: after the first workouts the length jumps to the athlete's own (17, basics: about 15 minutes, then 72), and the first two stay under 30 minutes for everybody.

| Athlete | Before | After |
|---|---|---|
| Soccer midfielder, 13, says "I train regularly", joins on a Wednesday | Full body 21 min, 14 sets; Full body 21 min, 14 sets; Full body 26 min, 17 sets | Full body 14 min, 11 sets; Upper body 8 min, 7 sets; Legs 9 min, 6 sets |
| Basketball guard, 13, knee pain in the first week, asks for something light | Full body 23 min, 15 sets; Upper body 11 min, 8 sets; Recovery session 5 min, 7 sets | Full body 14 min, 11 sets; Upper body 10 min, 7 sets; Easy movement 5 min, 7 sets |
| Volleyball outside hitter, 15, "Not sure", full gym | Full body 40 min, 27 sets; Upper body 30 min, 21 sets; Aerobic base 26 min, 6 sets | Full body 14 min, 11 sets; Upper body 13 min, 9 sets; Legs 16 min, 9 sets |
| Swimmer, 15, new to strength training, joins on a Friday | Recovery session 5 min, 6 sets; After-practice strength 23 min, 13 sets; After-practice strength 22 min, 13 sets | Easy movement 5 min, 6 sets; After practice 20 min, 10 sets; After practice 18 min, 10 sets |
| Football linebacker, 17, knows the basics, 90-minute gym habit | Full body 69 min, 37 sets; Upper body 56 min, 51 sets; Legs 69 min, 56 sets | Full body 14 min, 11 sets; Upper body 15 min, 11 sets; Legs 72 min, 38 sets |
| Soccer forward, 17, knows the basics, a game every Saturday | Legs 20 min, 12 sets; Game-eve primer 20 min, 15 sets; Recovery session 5 min, 6 sets | Full body 14 min, 11 sets; Upper body 15 min, 10 sets; Quick warm-up for tomorrow 19 min, 15 sets |
| Rugby back, 21, trains regularly | Full body 47 min, 29 sets; After-practice strength 23 min, 14 sets; After-practice strength 39 min, 24 sets | Full body 28 min, 17 sets; Upper body 19 min, 11 sets; Legs 60 min, 33 sets |
| Track distance runner, 21, trains regularly, season never said | After-practice strength 25 min, 14 sets; After-practice strength 25 min, 14 sets; After-practice strength 39 min, 24 sets | Full body 25 min, 15 sets; Upper body 16 min, 10 sets; Legs 26 min, 14 sets |

## An easy run doesn't end the day (decision 11)

The same new engine twice: once with the old rule (any run ends the day), once with the new one. Easy means effort 4 or less and under 75 minutes.

| Athlete | Workouts, old rule | new rule | Working leg sets, old rule | new rule | Failures, new rule |
|---|---|---|---|---|---|
| Cross-country runner, 15, easy run on four mornings | 0 | 36 | 0 | 95 | 0 |
| Triathlete, 21, easy, hard and long sessions mixed | 12 | 48 | 44 | 313 | 0 |
| Soccer midfielder, 13, an easy run every training morning | 5 | 21 | 16 | 65 | 0 |
| Swimmer, 17, morning swims | 12 | 35 | 135 | 324 | 0 |

This rule is the one that adds work: athletes who run in the morning now keep their strength plan. No failure and no workout after a hard, long or unrated run. It is **on** (`DayDone.easyCardioKeepsWorkout`), set it to false to go back.

## Twenty minutes

| Athlete | Real minutes, average | Longest (real minutes) | Failures |
|---|---|---|---|
| Soccer midfielder, 13, says 20 minutes every day | 19.2 | 23 | 1 → 0 |
| Basketball guard, 15, says 20 minutes every day in season | 14.8 → 14.4 | 17 | 0 |
| Rugby back, 21, experienced, says 20 minutes every day | 20.7 → 19.1 | 29 → 25 | 12 → 0 |

The engine's own minutes now stay at 20 or less; the realistic ones, with walking and setting up, reach 25 at most. So `ChangeToday.twentyMinutesReady` can be switched on as far as the simulation goes. It stays off until Jacob or a coach accepts that "20 minutes" can take up to 25.

## Every scenario

Changed numbers in bold.

| Scenario | sessions | gym | lower sets | push sets | pull sets | power sets | extra cond. min |
|---|---|---|---|---|---|---|---|
| Basketball guard, 16, 12 weeks in season | 24 | 9 | 23 | 32 | 25 | 8 | 50 |
| Golfer, 17, 12 weeks off-season | 36 | 35 | 172 | 74 | 99 | 156 | 392 |
| Cross-country runner, 15, first season, beginner in the gym | 25 | 0 | 48 | 50 | 58 | 8 | 0 |
| 13-year-old soccer beginner, home equipment only | 36 | 24 | 60 | 57 | 59 | 0 | 0 |
| Soccer goalkeeper, 17, pre-season into season | 36 | 21 | 143 | 60 | 95 | 139 | 179 |
| Volleyball middle blocker, 18, experienced, off-season | 54 | 24 | 296 | 108 | 136 | 102 | 274 |
| Sprint swimmer, 16, in season with a meet | 22 | 2 | 41 | 41 | 37 | 8 | 0 |
| Ice hockey defence, 17, congested schedule | 8 | 0 | 18 | 16 | 16 | 4 | 0 |
| Track sprinter, 17, pre-season | 29 | 12 | 157 | 34 | 34 | 48 | 0 |
| Wrestler, 16, illness mid-season | 20 | 0 | 26 | 34 | 38 | 18 | 0 |
| Soccer forward, 16, only 20 minutes on school days | 18 | 12 | 34 | 12 | 24 | 24 | 0 |
| Soccer defender, 17, 24 weeks pre-season → in season | 70 | 33 | 146 | 95 | 144 | 114 | 76 |
| Distance swimmer, 18, 24 weeks off → in season | 62 | 22 | 301 | 73 | 88 | 42 | 0 |
| Basketball center, 18, 24 weeks in season → post-season | 62 | 25 | 152 | 139 | 128 | 50 | 229 |
| Track distance runner, 40, 24 weeks | 68 | 68 | 451 | 169 | 228 | 117 | 0 |
| Ice hockey goaltender, 16, 12 weeks in season | 24 | 0 | 28 | 24 | 48 | 52 | 0 |
| Wrestler, 17, 12 weeks with a tournament each month | 25 | 16 | 26 | 15 | 20 | 27 | 0 |
| Basketball forward, 17, ankle and knee pain together | 26 | 7 | 13 | 30 | **46 → 47** | 18 | 30 |
| Football linebacker, 16, head pain then a cold | 16 | 7 | 36 | 26 | 26 | 4 | 30 |
| Track sprinter, 18, hamstring pain the week before a championship | 23 | 0 | 41 | 32 | **30 → 31** | 31 | 15 |
| Baseball pitcher, 17, shoulder pain that is never said gone | 12 | 0 | 2 | 4 | 6 | 4 | 0 |
| Volleyball outside hitter, 16, a lot of shoulder pain | 19 | 10 | 26 | 9 | 12 | 9 | 45 |
| Rower, 17, short sleep and flat days together | 12 | 6 | 24 | 22 | 18 | 4 | 0 |
| Golfer, 17, experienced, shoulder pain with a step up due | 41 | 9 | 95 | 71 | 110 | 86 | **346 → 106** |
| Golfer, 17, experienced, knee pain with a step up due | 41 | 9 | 87 | 78 | 106 | 91 | **346 → 138** |
| Soccer midfielder, 13, says "I train regularly", joins on a Wednesday | **24 → 32** | **24 → 31** | **66 → 74** | **66 → 50** | 0 | 0 | 0 |
| Basketball guard, 13, knee pain in the first week, asks for something light | **31 → 30** | **21 → 19** | **43 → 33** | **28 → 41** | **19 → 18** | **2 → 4** | **95 → 75** |
| Volleyball outside hitter, 15, "Not sure", full gym | **44 → 39** | **36 → 32** | **187 → 65** | **73 → 37** | **107 → 46** | **51 → 6** | **316 → 132** |
| Swimmer, 15, new to strength training, joins on a Friday | 23 | 0 | 44 | 44 | 44 | 8 | 15 |
| Football linebacker, 17, knows the basics, 90-minute gym habit | 36 | **36 → 35** | **253 → 228** | **100 → 114** | **114 → 118** | **138 → 120** | **585 → 555** |
| Soccer forward, 17, knows the basics, a game every Saturday | **27 → 28** | 17 | **54 → 52** | **18 → 20** | **32 → 36** | 36 | 15 |
| Football lineman, 17, head knock | 12 | 5 | 30 | 18 | 18 | 4 | 30 |
| Rugby back, 21, trains regularly | **55 → 52** | **19 → 18** | **212 → 205** | **153 → 143** | **126 → 132** | **145 → 119** | **586 → 556** |
| Track distance runner, 21, trains regularly, season never said | **36 → 24** | **0 → 24** | **228 → 65** | **66 → 31** | **98 → 31** | **46 → 0** | 0 |
| Cross-country runner, 15, easy run on four mornings | 36 | 36 | 67 | 38 | 53 | 7 | 0 |
| Triathlete, 21, easy, hard and long sessions mixed | **58 → 48** | **46 → 36** | **344 → 280** | **130 → 115** | **209 → 193** | 0 | 0 |
| Soccer midfielder, 13, an easy run every training morning | **24 → 21** | 21 | 38 | **37 → 32** | **28 → 19** | 0 | 0 |
| Swimmer, 17, morning swims | **36 → 35** | **36 → 35** | **190 → 194** | **77 → 81** | **118 → 127** | **139 → 149** | 0 |
| Basketball forward, 17, a little chest pain | **20 → 21** | 16 | 74 | 25 | 32 | 16 | **136 → 116** |
| Soccer midfielder, 13, says 20 minutes every day | 24 | 24 | 17 | 35 | 20 | 5 | 0 |
| Basketball guard, 15, says 20 minutes every day in season | 25 | 16 | 36 | 16 | 28 | 16 | 10 |
| Rugby back, 21, experienced, says 20 minutes every day | 40 | 16 | **55 → 51** | **50 → 51** | **56 → 57** | **73 → 54** | 96 |
| Tennis player, 15, short on time and travelling | 27 | 20 | **83 → 79** | **40 → 44** | 48 | **63 → 61** | 20 |
| Rower, 18, runs outside the plan | 40 | 0 | 194 | 70 | 88 | 45 | 0 |
| Alpine skier, 16, summer off-season | **54 → 57** | 36 | **159 → 156** | **75 → 70** | **102 → 100** | **54 → 53** | **944 → 872** |
| Lacrosse midfielder, 16, misses sessions | 30 | 25 | 139 | 47 | 63 | 102 | 0 |
| Gymnast, 14, high practice volume | 21 | 8 | 44 | 53 | 61 | 20 | 0 |
| Conflicting inputs: tired legs, a game tomorrow, a gym day planned | 13 | 12 | 68 | 25 | 39 | 33 | 15 |
| Two sports: soccer in autumn, then basketball | 30 | 20 | 50 | 20 | 40 | 30 | 0 |
| Softball infielder, 15, no watch, changes goals | 25 | 19 | 44 | 31 | 15 | 52 | 106 |
| Field hockey goalkeeper, 15, ankle pain with a return | 20 | 17 | 105 | 32 | 40 | 49 | 203 |
| Powerlifter, 18, 24 weeks | **108 → 113** | 82 | 461 | 222 | **327 → 330** | 2 | **1252 → 1200** |
| Basketball guard skips every third session (synthetic behaviour variant of 01-basketball-16-inseason) | 27 | 9 | 28 | 27 | 23 | 8 | 95 |
| Cross-country runner stops sessions early (synthetic behaviour variant of 03-xc-15-beginner) | 25 | 0 | 48 | 50 | 58 | 8 | 0 |
| Rower misses reps for five weeks (synthetic behaviour variant of 14-rower-18-outside-runs) | 40 | 0 | 194 | 70 | 88 | 45 | 0 |
| Alpine skier only does the planned gym days (synthetic behaviour variant of 15-skier-16-offseason) | **52 → 58** | 36 | 152 | 76 | 104 | 53 | **904 → 840** |
| Volleyball blocker trains outside the plan (synthetic behaviour variant of 06-volleyball-middle-18-perf) | 56 | 31 | 243 | 134 | 189 | 124 | 44 |
| Goalkeeper practice is not what the schedule says (synthetic behaviour variant of 05-soccer-gk-17) | 36 | 21 | 135 | 60 | 95 | 139 | 191 |
| Tennis player short on time for six weeks (synthetic behaviour variant of 13-tennis-15-limited-time) | 27 | 20 | 53 | 35 | 17 | 30 | 0 |
| Alpine skier declines extras and says why (synthetic behaviour variant of 15-skier-16-offseason) | **42 → 48** | 36 | 152 | 76 | 104 | 53 | 584 |
| Track sprinter, 17, reports the sprint sessions at practice | 21 | 8 | 114 | 30 | 30 | 48 | 0 |
| Basketball forward, 14, beginner, off-season | **30 → 32** | 24 | 63 | 24 | 37 | 4 | **120 → 80** |
| Volleyball outside hitter, 16, in season with jump-heavy practice | 15 | 0 | 0 | 13 | 25 | 12 | 15 |
| Soccer winger, 16, pre-season, home equipment, acceleration goal | 24 | 21 | 72 | 89 | 35 | 17 | 10 |
| Alpine skier, 16, off-season, knee pain mid-block | **44 → 45** | **30 → 29** | **131 → 111** | 71 | **98 → 92** | **46 → 41** | **727 → 683** |
| Powerlifter, 18, asks for power | 37 | 33 | 275 | 91 | 108 | 120 | 496 |
| Ice hockey forward, 17, off-season | 36 | 16 | 165 | 75 | 97 | 80 | 174 |
| Golfer, 15, beginner | 18 | 18 | 33 | 21 | 25 | 39 | 0 |
| Rower, 18, strength and aerobic goals only | 30 | 0 | 149 | 53 | 59 | 47 | 0 |
| Tennis player, 17, two weeks travelling with bodyweight only | 17 | 17 | 71 | 54 | 24 | 41 | 20 |
| Football skill position, 16, pre-season, ankle pain then return | 20 | 14 | 63 | 32 | 40 | 13 | 0 |
| Swimmer (sprint), 16, off-season dry land | 18 | 6 | 101 | 22 | 24 | 31 | 0 |
| Baseball infielder, 15, pre-season | 21 | 21 | 101 | 34 | 45 | 43 | 152 |
| Softball pitcher, 17, in season | 16 | 0 | 15 | 15 | 37 | 49 | 0 |
| Team handball back, 18, experienced, off-season | 35 | 15 | 171 | 62 | 102 | 66 | 174 |
| Rugby forward, 19, pre-season | 24 | 17 | 131 | 68 | 63 | 70 | 179 |
| Water polo player, 16, in season | 24 | 0 | 32 | 40 | 48 | 20 | 0 |
| Fencer, 17, off-season | 18 | 18 | 88 | 57 | 62 | 11 | 212 |
| Badminton player, 15, in season, beginner in the gym | 16 | 16 | 42 | 14 | 22 | 4 | 0 |
| Table tennis player, 14, off-season | 18 | 18 | 33 | 21 | 25 | 2 | 0 |
| Squash player, 22, in season | 24 | 16 | 46 | 23 | 39 | 16 | 0 |
| Pickleball player, 45, off-season | **30 → 32** | 24 | 64 | 31 | 42 | 4 | **180 → 120** |
| Archer, 16, in season | 18 | 12 | 22 | 14 | 24 | 12 | 0 |
| Road cyclist, 18, pre-season | 21 | 16 | 110 | 43 | 59 | 2 | 0 |
| Mountain biker, 16, off-season | 17 | 17 | 85 | 42 | 53 | 44 | 0 |
| Sailor, 17, in season | **19 → 21** | 12 | 20 | 8 | 8 | 2 | **133 → 104** |
| Surfer, 20, off-season, home kit | 18 | 18 | 90 | 125 | 35 | 0 | 32 |
| Judoka, 16, in season with a tournament | 15 | 14 | 23 | 9 | 9 | 11 | 0 |
| Weightlifter, 17, experienced, off-season | 28 | 0 | 108 | 79 | 45 | 28 | 128 |
| Triathlete, 28, pre-season | 21 | 16 | 97 | 50 | 62 | 4 | 0 |
| Rider, 15, in season | 16 | 12 | 20 | 8 | 8 | 0 | 88 |
| Climber, 19, off-season | **31 → 34** | 3 | 96 | 52 | 90 | 2 | **142 → 52** |
| Esports athlete, 16, off-season, bodyweight | **28 → 30** | 18 | 98 | **52 → 54** | 0 | 0 | **522 → 491** |
| Step team member, 14, in season | 18 | 6 | 20 | 31 | 53 | 14 | 0 |
| Competitive dancer, 16, pre-season | 20 | 15 | 76 | 29 | 41 | 30 | 0 |
| Marching band athlete, 15, in season | 13 | 6 | 18 | 22 | 20 | 4 | 15 |
| Colour guard, 17, in season | 18 | 0 | 12 | 12 | 28 | 16 | 90 |
| Goalball player, 18, off-season | **22 → 24** | 18 | 102 | 44 | 62 | 56 | **176 → 224** |
| Boccia player, 35, off-season | **22 → 24** | 18 | 36 | 23 | 21 | 0 | **128 → 96** |
| Racquetball player, 24, in season | 12 | 6 | 10 | 12 | 16 | 36 | 0 |
| Orienteer, 17, in season | 24 | 8 | 16 | 32 | 48 | 18 | 0 |
| Disc golfer, 16, off-season, home kit | 21 | 17 | 71 | 54 | 28 | 49 | 146 |
| Roundnet player, 15, off-season | 22 | 18 | 36 | 18 | 25 | 5 | 88 |
| Skateboarder, 14, off-season | 18 | 18 | 33 | 21 | 27 | 5 | 0 |
| BMX racer, 17, pre-season | 21 | 20 | 76 | 30 | 48 | 91 | 152 |
| Functional fitness athlete, 30, off-season | 24 | 0 | 108 | 45 | 56 | 7 | 0 |
| Netball player, 16, in season | 24 | 16 | 32 | 16 | 32 | 16 | 0 |
| Boardercross snowboarder, 18, off-season dry land | 36 | 16 | 176 | 86 | 92 | 80 | 214 |
| Indoor hurdler, 16, in season | 24 | 0 | 54 | 40 | 40 | 22 | 0 |
| Unified sports basketball, 20, in season | 18 | 12 | 44 | 17 | 39 | 12 | 0 |
| Competitive cheer flyer, 16, in season | 24 | 8 | 16 | 34 | 48 | 30 | 0 |
| Flag football player, 14, in season | 18 | 12 | 44 | 17 | 39 | 14 | 0 |
| Bowler, 17, in season | 18 | 12 | 24 | 12 | 24 | 12 | 0 |
| Rifle shooter, 16, off-season | **28 → 29** | 18 | 110 | **33 → 32** | 48 | 0 | **416 → 368** |
| Beach ultimate player, 19, off-season | **24 → 25** | 18 | 130 | 43 | 70 | 78 | 380 |
| Gymnast, 13, off-season | 18 | 6 | 57 | 48 | 22 | 5 | 0 |
| Wheelchair basketball player, 17, in season | 18 | 12 | 16 | 20 | 24 | 24 | 0 |
| Basketball guard, 16, home, room: none confirmed | **15 → 16** | 12 | 60 | 62 | 22 | 0 | **116 → 108** |
| Basketball guard, 16, home, room: run | **15 → 16** | 12 | 56 | 53 | 22 | 0 | **116 → 108** |
| Basketball guard, 16, home, room: jump | 15 | 12 | 51 | 59 | 19 | 0 | 116 |
| Basketball guard, 16, home, room: run+jump+throw | **15 → 16** | 12 | **48 → 60** | **46 → 39** | **22 → 19** | **18 → 15** | **116 → 108** |
| Basketball guard, 16, bodyweight, room: run | 15 | 12 | 69 | 52 | 0 | 0 | 116 |
| Basketball guard, 16, fullGym, room: none confirmed | **15 → 16** | 12 | 61 | 40 | 39 | 0 | **104 → 108** |
| Lacrosse attack, 16, skips every second session | 32 | 16 | 48 | 24 | 24 | 64 | 120 |
| Tennis player, 26, stops early often | 40 | 24 | 93 | 40 | 51 | 105 | **602 → 442** |
| Volleyball setter, 15, beginner who struggles with reps | **30 → 32** | 24 | 48 | 24 | 33 | 5 | **132 → 88** |
| Field hockey midfielder, 17, declines every optional session | 32 | 8 | 24 | 32 | 48 | 16 | 120 |
| Rugby player, 17, misses two weeks then comes back | **40 → 41** | 29 | **154 → 144** | **95 → 101** | **104 → 109** | **101 → 94** | **674 → 662** |
| Cyclist, 35, no watch at all | 24 | 24 | 133 | 59 | 87 | 0 | 0 |

## Run it again

`tools/engine-sources.sh`, then `aos-engine suite devportal/sim/scenarios <out>` as in `.github/workflows/simulation.yml`; `AOS_SIM_RUN_ENDS_DAY=1` gives the old run rule; `devportal/sim/compare.py <before> <after>` writes the last table.

# K14: one-tap mornings count towards the seven (fix/checkin2, 2026-12-23)
Run in `ReadinessEngineTests.testSimulatedMorningsStayHonest`: 4,000 made-up athletes per row, mornings drawn around their own usual; an ordinary morning scored, then a clearly bad one. One taps never enter the mean or the spread; at least three mornings answered in full.

| Full mornings + one taps | Ordinary morning amber | red | Bad morning missed |
|---|---|---|---|
| 7 + 0 (today's rule) | 21.7 % | 1.4 % | 0 % |
| 6 + 1 | 22.1 % | 2.4 % | 0 % |
| 5 + 2 | 22.2 % | 1.3 % | 0 % |
| 4 + 3 | 22.6 % | 3.2 % | 0 % |
| 3 + 4 | 21.0 % | 1.0 % | 0 % |

Result: no bad morning missed, at most two more red ordinary mornings in a hundred (more rest, never less). The drawing model is an assumption, not data from athletes.
