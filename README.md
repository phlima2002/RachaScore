# RachaScore

A native iOS app (SwiftUI + Firebase) for running a *racha* — a kickabout made
up of many short matches between the same teams — and seeing who did what at
the end of the night.

The whole app is in Portuguese, regardless of the language the phone is set
to — including dates and times.

## Signing in

Accounts live on **Firebase Authentication** (email + password). The app never
sees or stores a password: `AuthSession` hands the credentials straight to the
Firebase SDK and keeps only the signed-in user it gets back.

- Create an account with a name, email and password, or sign in to an existing
  one. The display name is written to the Firebase profile.
- The session is observed with `addStateDidChangeListener`, so the app opens
  already signed in when there is a saved session, and every screen reacts to
  signing out at once. `RootView` shows a spinner while that first check runs,
  instead of flashing the login screen.
- Wrong email and wrong password give the same message, so the screen can't be
  used to find out which emails have accounts.
- `ErroDeAutenticacao` turns Firebase's numeric error codes into the Portuguese
  sentences the screens show. It matches on the raw codes on purpose — those
  are what stay stable across SDK versions.

## Where the data lives

Everything is in **Cloud Firestore**, under the signed-in user:

```
users/{uid}/rachas/{racha}
                   ├── teams/{team}       players are a list inside the doc
                   ├── matches/{match}    goals are a list inside the doc
                   └── photos/{player}    one document per photo
```

Two things fall out of that shape:

- **One security rule covers the whole app.** Everything is under `users/{uid}`,
  so `request.auth.uid == uid` is the entire access-control story — see
  `firestore.rules`. Nothing in the client decides who may read what.
- **A goal is never half-saved.** Goals are stored inside their match document
  and players inside their team document, so the score and the goals that
  explain it always travel together. Documents stay small, too: the only thing
  big enough to matter is a photo, and each one is a document of its own, so
  changing a photo doesn't resend the team.

Photos are downscaled to 320 pt at JPEG 0.7 (≈20 KB) before being uploaded. For
a real product they'd belong in Firebase Storage; one small document each is
plenty for the size of a kickabout and keeps the project to a single backend
service.

### How the data reaches the screens

`RachaStore` is the only thing in the app that talks to Firestore. The screens
ask it for things ("create this racha", "delete this match") and read
`loja.rachas`; no view knows a collection name or builds a path.

Nothing is fetched once. The store keeps snapshot listeners open, so the app
reacts to any change — including one made on another phone. When a snapshot
arrives, objects already on screen are **reused by id** and only the fields that
actually differ are written, which is why the list doesn't flicker and an open
screen doesn't lose its place.

Writes are debounced (400 ms) and keyed, so holding down a key while renaming a
team is one upload rather than one per letter. Structural changes — creating,
deleting, scoring — are sent immediately.

**Offline works.** Firestore's local cache is on by default: without a
connection the app keeps running, writes queue on the device, and they go up on
their own when the connection returns. No button in the app waits for the
server.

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
- Build the teams: name, shirt colour, and a squad each. Up to six teams. The
  racha and all its teams go up in a single batched write — either the whole
  kickabout exists or none of it does.
- Nothing is set in stone: *Editar racha* changes the name, venue and rules
  later, teams can be added once the night is under way, and removing a team
  takes its matches with it — without one side they don't mean anything.
- "Reuse the teams from last time" copies the whole setup from your last
  kickabout, so a regular game is a few taps.

**Playing a match**

- Starting a match is choosing two teams — the squads and rules come with them.
- **Countdown clock** with start / pause / reset. It's stored as an end time
  rather than a tick count, so it stays honest if the phone locks, the app is
  backgrounded, iOS kills it mid-match — or the match is opened on another
  phone.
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

## Running it

1. Open `SoccerTracker.xcodeproj` in Xcode 16 or newer. The Firebase iOS SDK is
   declared as a Swift Package dependency and resolves on first open.
2. Pick an iPhone simulator (or your own iPhone) and press ⌘R.
3. For your own phone: select the **SoccerTracker** target → *Signing &
   Capabilities*, choose your Apple ID team, and change the bundle identifier
   from `com.example.SoccerTracker` to something unique — then regenerate
   `GoogleService-Info.plist` for the new identifier in the Firebase console.

Minimum deployment target is iOS 17.0.

### The Firebase project

`GoogleService-Info.plist` is committed. It is not a secret — it only names the
project and the public API key, and it has to be in the repository for the app
to build. What actually protects the data is `firestore.rules`, which is
deployed in the Firebase console:

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{uid}/{documento=**} {
      allow read, write: if request.auth != null && request.auth.uid == uid;
    }
  }
}
```

To point the app at your own Firebase project: create one, enable
**Authentication → Email/Password** and **Firestore**, paste those rules, then
replace `SoccerTracker/GoogleService-Info.plist` with the one Firebase gives
you.

## Layout

```
SoccerTracker/
├── SoccerTrackerApp.swift      app entry; FirebaseApp.configure()
├── GoogleService-Info.plist    which Firebase project this app talks to
├── Auth/
│   ├── RootView.swift          sign-in screen or the app; starts/stops the store
│   ├── AuthView.swift          sign in / create account
│   ├── AuthSession.swift       Firebase Auth, wrapped for the screens
│   └── ErroDeAutenticacao.swift Firebase error codes → Portuguese
├── Firebase/
│   ├── RachaStore.swift        the only place that talks to Firestore
│   └── Mapeamento.swift        objects ↔ Firestore documents, side by side
├── Models/
│   ├── Racha.swift             the night; owner, and where totals are counted
│   ├── RachaStats.swift        standings and highlight picking
│   ├── Team.swift              name, colour, squad
│   ├── Player.swift            a player, for one racha
│   ├── Match.swift             teams, score, timeline, format, countdown
│   ├── Goal.swift              scorer, assister, minute, own-goal flag
│   ├── Identidade.swift        equality by id, for SwiftUI navigation
│   ├── TeamSide.swift          home / away
│   └── TeamPalette.swift       shirt colours
├── Views/
│   ├── RachaListView.swift     root list of kickabouts
│   ├── NewRachaView.swift      name, rules, teams and squads
│   ├── EditRachaView.swift     rename a kickabout, change venue and rules
│   ├── RachaDetailView.swift   matches, teams, stats — and MatchScreen, which
│   │                           watches for the end of a match and saves it
│   ├── NewTeamView.swift       add a team to a kickabout already under way
│   ├── NewMatchView.swift      pick two teams
│   ├── LiveMatchView.swift     scoreboard, clock, goal log
│   ├── GoalEntrySheet.swift    scorer / assister / minute
│   ├── MatchDetailView.swift   finished match
│   ├── RachaStatsView.swift    end-of-night stats
│   └── TeamEditView.swift      rename, recolour, add or remove players
└── Components/
    ├── ScoreboardView.swift
    ├── MatchTimerView.swift
    ├── PlayerAvatar.swift      photo or initials; downscales before upload
    ├── CameraPicker.swift
    ├── Formatting.swift        dates always in pt-BR
    ├── Pluralization.swift     "1 gol" / "3 gols"
    ├── GoalTimelineRow.swift
    └── TeamBadge.swift
```

## Three things worth knowing about the data model

**Counting happens in one place.** `Player` and `Team` deliberately have no
arrays back to `Goal` or `Match`. Scorer *and* assister both point at a player;
home *and* away both point at a team — counting from either side double-counts
or mixes the two up. So every total is counted by walking `Racha → Match →
Goal`, the one path where a goal appears exactly once. `Racha` holds those
counting methods; `Player` just forwards to them.

References between objects are stored as **ids**, not object pointers — the same
way they travel in the documents. `Match.homeTeam` and `Goal.scorer` look the
team or player up in the racha. That means a snapshot can arrive in any order
without leaving a dangling link, and nothing needs re-wiring afterwards.

**Ending a match is watched from above.** The detection lives in `MatchScreen`,
the wrapper that shows either the live match or the full-time screen — not in
`LiveMatchView`. Finishing a match replaces `LiveMatchView`, so an alert owned
by it would vanish along with the view that raised it. The goal cap is caught
with `onChange`; the clock needs a half-second poll, because the countdown is
derived from a stored end date and nothing fires when it reaches zero.

`MatchScreen` is also what saves the match. Rather than making every button
(start, pause, reset, finish, reopen) remember to write, it watches
`Match.saveSignature` — a short summary of everything the document holds — and
asks the store to save whenever it changes. One less thing to forget.

**Scores are computed, never stored.** A goal's team comes from its scorer's
team, flipped when it's an own goal, so deleting a goal always leaves the
scoreline correct.

## Possible next steps

- Photos in Firebase Storage instead of Firestore documents.
- Carry players across kickabouts so season-long stats build up.
- Share a kickabout with the other players, so everyone follows the score live
  from their own phone — the listeners are already there; it needs a second
  rule and a list of members on the racha.
- Share a kickabout's results as an image or link.
