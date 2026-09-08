# SoccerTracker

A native iOS app (SwiftUI + SwiftData) for running a *racha* — a kickabout made
up of many short matches between the same teams — and seeing who did what at
the end of the night.

The whole app is in Portuguese, regardless of the language the phone is set
to — including dates and times.

## Signing in

The app opens on a sign-in screen. Accounts are **local to the phone** — there
is no server, nothing is sent anywhere, and it works offline like the rest of
the app.

- Create an account with a name, email and password, or sign in to one that
  already exists on the device.
- The password is never stored. What's kept is a PBKDF2-HMAC-SHA256 hash
  (60,000 iterations) and the random 16-byte salt it was derived with. The
  comparison at sign-in runs in constant time.
- A wrong email and a wrong password give the same message, so the screen can't
  be used to find out which emails have accounts.
- Each account only sees its own kickabouts. `Racha.ownerID` holds the
  account's id and the list filters on it.
- Only the account id is remembered between launches — no password, no token.
  Signing out forgets it; signing back in brings everything straight back.

This is deliberately modest, and worth being clear about: it's a lock on the
front door of a local app, not real identity. Anyone with the unlocked phone
and the password gets in, and the database sits in the app's own container. If
this ever needs to be real, Sign in with Apple or a backend is the next step.

## Structure of the app

A **kickabout (racha)** is the top-level thing. You create one for the night,
set up the **teams** that will play, and every **match** happens inside it.
That's what makes end-of-night totals possible.

```
Racha  ──┬── Team ── Player
         └── Match ─── Goal (scorer, assister, own goal, minute)
```

## What it does

**Setting up a kickabout**

- Name it, optionally give the venue. The date is always today — nothing to set.
- Choose the rules once, for the whole night: first to **2 or 3 goals**, or
  **7 / 8 / 9 / 10 minutes**, whichever comes first. Every match inherits them
  and can still be overridden individually.
- Build the teams: name, shirt colour, and a squad each. Up to six teams.
- "Reuse the teams from last time" copies the whole setup from your last
  kickabout, so a regular game is a few taps.

**Playing a match**

- Starting a match is choosing two teams — the squads and rules come with them.
- **Countdown clock** with start / pause / reset. It's stored as an end time
  rather than a tick count, so it stays honest if the phone locks, the app is
  backgrounded, or iOS kills it mid-match.
- Tap *Goal* under either team, pick the scorer and optionally the assister and
  the minute. Own goals are supported and credited to the other team.
- **The match ends itself.** Reaching the goal cap or running the clock to zero
  are both objective, so the app doesn't ask: it finishes the match, shows an
  alert with the final score and why it ended, and OK takes you back to the
  kickabout ready for the next game. A mis-tapped goal is recoverable —
  *Reabrir partida* on the full-time screen puts it back in play with a fresh
  clock. There's also a manual *Encerrar agora* for ending one early.
**End of the night**

*Kickabout stats* gives you:

- Matches played, goals scored, players.
- Highlights: top scorer, most assists, best team — each shown only when one
  person or team is clear of the rest, never on a tie.
- A table: played, won, drawn, lost, goal difference, points (3 for a win).
- Full lists of scorers and assisters.

Everything is stored locally with SwiftData. No accounts, no network, offline.

## Running it

1. Open `SoccerTracker.xcodeproj` in Xcode 16 or newer.
2. Pick an iPhone simulator (or your own iPhone) and press ⌘R.
3. For your own phone: select the **SoccerTracker** target → *Signing &
   Capabilities*, choose your Apple ID team, and change the bundle identifier
   from `com.example.SoccerTracker` to something unique.

Minimum deployment target is iOS 17.0 (SwiftData needs it).

## Layout

```
SoccerTracker/
├── SoccerTrackerApp.swift      app entry, SwiftData container
├── Auth/
│   ├── RootView.swift          sign-in screen or the app
│   ├── AuthView.swift          sign in / create account
│   ├── AuthSession.swift       who is signed in
│   └── PasswordHasher.swift    PBKDF2-HMAC-SHA256 over CryptoKit
├── Models/
│   ├── Account.swift           a local account (name, email, password hash)
│   ├── Racha.swift             the night; owner, and where totals are counted
│   ├── RachaStats.swift        standings and highlight picking
│   ├── Team.swift              name, colour, squad
│   ├── Player.swift            a player, for one racha
│   ├── Match.swift             teams, score, timeline, format, countdown
│   ├── Goal.swift              scorer, assister, minute, own-goal flag
│   ├── TeamSide.swift          home / away
│   └── TeamPalette.swift       shirt colours
├── Views/
│   ├── RachaListView.swift     root list of kickabouts
│   ├── NewRachaView.swift      name, rules, teams and squads
│   ├── RachaDetailView.swift   matches, teams, stats — and MatchScreen, which
│   │                           watches for the end of a match
│   ├── NewMatchView.swift      pick two teams
│   ├── LiveMatchView.swift     scoreboard, clock, goal log
│   ├── GoalEntrySheet.swift    scorer / assister / minute
│   ├── MatchDetailView.swift   finished match
│   ├── RachaStatsView.swift    end-of-night stats
│   └── TeamEditView.swift      rename, recolour, add or remove players
└── Components/
    ├── ScoreboardView.swift
    ├── MatchTimerView.swift
    ├── Formatting.swift        dates always in pt-BR
    ├── Pluralization.swift     "1 gol" / "3 gols"
    ├── GoalTimelineRow.swift
    └── TeamBadge.swift
```

## Two things worth knowing about the data model

**Counting happens in one place.** `Player` and `Team` deliberately have no
inverse arrays back to `Goal` or `Match`. A model with two
relationships to the same destination type — scorer *and* assister both point
at `Player`; home *and* away both point at `Team` — gets them silently mixed up
by SwiftData, and any total read off those arrays comes out wrong. So every
total is counted by walking `Racha → Match → Goal`, which has exactly one
relationship between each pair of types. `Racha` holds those counting methods;
`Player` just forwards to them.

The cost is that deleting a player can't rely on a cascade — `TeamEditView`
removes their goals explicitly first.

**Ending a match is watched from above.** The detection lives in `MatchScreen`,
the wrapper that shows either the live match or the full-time screen — not in
`LiveMatchView`. Finishing a match replaces `LiveMatchView`, so an alert owned
by it would vanish along with the view that raised it. The goal cap is caught
with `onChange`; the clock needs a half-second poll, because the countdown is
derived from a stored end date and nothing fires when it reaches zero.

**Scores are computed, never stored.** A goal's team comes from its scorer's
team, flipped when it's an own goal, so deleting a goal always leaves the
scoreline correct.

## Possible next steps

- Carry players across kickabouts so season-long stats build up.
- Player ratings, if they're ever wanted back.
- Share a kickabout's results as an image or link.
- Live sharing so teammates follow the score from their own phones.
