# Sound and Music

Every sound the Remix makes and the music: what each one is, when the game plays it and the numbers that make it.
This is how things stand at 0.19.0. The routines are in [the platform layer](PLATFORM_LAYER.md) and the plan for the
soundtrack is in [the Remix plan](REMIX_PLAN.md).

The Oric game had three sounds, all on its AY chip: the two engines, the rising sweep that starts a round and the
explosion. They're here on the SID with the Oric's pitches. The music is new in the Remix: two tunes, one for the menu
and one for the game. They're first drafts and I haven't settled on them yet.

---

## What There Is

| Sound             | In the source  | Voice      | When                                |
|:------------------|:---------------|:-----------|:------------------------------------|
| Player 1's engine | `EngineTone`   | 1          | All through a round                 |
| Player 2's engine | `EngineTone`   | 2          | All through a round                 |
| The start sweep   | `StartSweep`   | 1 and 2    | As a round starts, 2.6 s            |
| The crash         | `ExplosionSfx` | 3          | A cycle hits something              |
| A pick-up         | `PickupSfx`    | 3          | A cycle takes one                   |
| The tunes         | `MusicPlay`    | 1–2 or 1–3 | Intro, menu, and a game if it's set |

The sound effects are in `src/sound.s`, the falling pitch of the crash in `src/explosion.s` and the music in
`src/music.s` and `src/tunes.inc`.

---

## The Effects

Pitches come from the Oric's AY periods. An AY tone of period P plays at 1 MHz / (16 × P), and the SID value for it
on a PAL machine is 1,064,250 / P.

### The engines

Each engine is a steady pulse wave at 50% width, a low drone that steps up while its rider is boosting.

| Setting             | Normal      | Boosting    |
|:--------------------|:------------|:------------|
| AY period           | `$05FE`     | `$0480`     |
| SID frequency value | 693         | 923         |
| Pitch on PAL        | About 41 Hz | About 54 Hz |

| Register         | Value   | Meaning        |
|:-----------------|:--------|:---------------|
| Waveform         | `$41`   | Pulse, gate on |
| Pulse width      | `$0800` | 50%            |
| Attack, decay    | `$00`   | 2 ms, 6 ms     |
| Sustain, release | `$F0`   | Full, 6 ms     |

### The start sweep

Both engines rise from a low drone over 64 steps of two frames each, which is 2.6 seconds on PAL, and then settle at
their normal pitch. Nothing else happens while it plays.

| Voice | AY period                  | Pitch on PAL                 |
|:------|:---------------------------|:-----------------------------|
| 1     | `$04FE` falling to `$0101` | About 49 Hz rising to 243 Hz |
| 2     | `$05FF` falling to `$0202` | About 41 Hz rising to 122 Hz |

### The crash

The crash is noise on voice 3 with a long decay. The engines go off first, as they did on the Oric.

| Register         | Value            | Meaning           |
|:-----------------|:-----------------|:------------------|
| Waveform         | `$81`            | Noise, gate on    |
| Frequency        | `$0400` to start | A low rumble      |
| Attack, decay    | `$0A`            | 2 ms, 1.5 s       |
| Sustain, release | `$00`            | Decays to silence |

The Remix adds a falling pitch. During the blast the frequency's high byte steps down through 48, 44, 40, 36, 32,
29, 26, 23 and 20.

### A pick-up

This one is the Remix's own. It's a triangle wave on the crash's voice, which has nothing to do until then. It rises
for eight frames and dies away.

| Register         | Value  | Meaning               |
|:-----------------|:-------|:----------------------|
| Waveform         | `$11`  | Triangle, gate on     |
| Frequency, high  | 48–76  | 4 higher each frame   |
| Attack, decay    | `$09`  | 2 ms, 750 ms          |
| Sustain, release | `$00`  | Decays to silence     |

`ExplosionSfx` sets the voice up again before a crash, since the two want different settings.

---

## The Music

There are two tunes. Both go round until something stops them.

| Tune | Plays over                                   | Key     | Beats a minute | Length            |
|:-----|:---------------------------------------------|:--------|:---------------|:------------------|
| Menu | The intro picture, menu and hi-score table   | D minor | 107            | 24 bars, 54 s     |
| Game | A game, unless it's set to effects only      | E minor | 150            | 32 bars, 51 s     |

The menu's starts with four bars of bass and a ripple of chord notes, then the drums and the melody come in. The
ripple goes through the SID's filter, which opens and closes over about ten seconds.

The game's has two melodies, the first one again, and then eight bars of fast runs before it goes back to the start.
Voices 1 and 2 have to carry it, since voice 3 belongs to the crash when effects are on, so the drums and the bass
share voice 1.

| Voice | Menu tune           | Game tune                           |
|:------|:--------------------|:------------------------------------|
| 1     | Bass and drums      | Bass and drums                      |
| 2     | The ripple          | The melody, then the runs           |
| 3     | The melody          | Chords, then a slow tune under runs |

### How a Tune Is Written

A tune is a list of patterns for each voice. A pattern is notes with lengths in sixteenths and an instrument to play
them on, and a list can move the patterns after it up or down by semitones, so one bar of bass does for every chord.
It's all in `src/tunes.inc` as names you can read:

| In a pattern     | What it does                                          |
|:-----------------|:------------------------------------------------------|
| `E5`, `Fs5`      | A note, C2 to B5, with `s` for a sharp                |
| `REST`           | Nothing for that long                                 |
| `LEN(4)`         | The notes from here on are four sixteenths            |
| `INS(LEAD)`      | The notes from here on use that instrument            |

| In a voice's list | What it does                                         |
|:------------------|:-----------------------------------------------------|
| `pGBeat`          | Plays that pattern                                   |
| `UP(-4)`          | Moves the patterns from here on down four semitones  |
| `AGAIN`           | Back to the start                                    |

All three voices of a tune have to come to the same number of bars, or they drift apart when it goes round.

### The Instruments

| Instrument       | Wave           | Movement                                 | Used for            |
|:-----------------|:---------------|:-----------------------------------------|:--------------------|
| `BASS`           | Pulse          | Width sweeps                             | Game bass           |
| `KICK`           | Triangle       | A frame of noise, then the pitch drops   | Both                |
| `SNARE`          | Noise          | A frame of pulse, then the pitch falls   | Both                |
| `LEAD`           | Pulse          | Width sweeps, vibrato                    | Game melody         |
| `PLUCK`          | Sawtooth       | None                                     | Game runs           |
| `MINOR`, `MAJOR` | Pulse          | A chord, one note a frame; width sweeps  | Game chords         |
| `SOFT`           | Triangle       | A little vibrato                         | Game slow tune      |
| `RIPPLE`         | Pulse          | Width sweeps slowly, filtered            | Menu ripple         |
| `DEEP`           | Sawtooth       | None                                     | Menu bass           |
| `SING`           | Pulse          | Width sweeps slowly, vibrato             | Menu melody         |

Vibrato waits 12 frames, so only the longer notes have it. Every note is released two frames before its end.

The player takes about 660 bytes of the main program. The tunes, instruments and pitches are about 910 bytes under the
BASIC ROM, where about 560 are left.

### What It Costs

The player runs once a frame in the interrupt, and that comes out of the game's time. I measured it at the top pace
with the computer riding both cycles, music and effects on and no classic arena, which is as hard as it gets. A late
frame slows the game slightly for that moment.

| Late frames     | PAL  | NTSC  |
|:----------------|:-----|:------|
| No music        | 3.0% | 8.8%  |
| The placeholder | 3.2% | 9.6%  |
| These tunes     | 3.6% | 11.1% |

That's one run of each, about 26 rounds, so the small differences are only a guide.

### How It Fits In

`MusicPlay` is called once a frame from the frame interrupt, so a tune never stalls when the game is busy.
`MusicInit` starts either tune on three voices or on two, and `MusicStop` gives the SID back to the engines and the crash.

### How the Voices Are Shared

The SOUND row on the menu says what a game plays. The intro and the menu always have their tune on all three voices.

| Setting           | Voices 1 and 2 | Voice 3     |
|:------------------|:---------------|:------------|
| Music and effects | Bass, melody   | Crash noise |
| Music only        | Bass, melody   | Chords      |
| Effects only      | Both engines   | Crash noise |

With music and effects there are no engine drones and the tune loses its chords. The start sweep is skipped while music
plays, but the round still waits the same 2.6 seconds, so a round starts when it always did.

---

## PAL and NTSC

All the pitches are right on a PAL machine and about 4% sharp on NTSC, which isn't corrected. The tunes keep their
tempo on NTSC because the player leaves out every sixth call.

---

## Changing a Sound

| To change                 | Edit                                         |
|:--------------------------|:---------------------------------------------|
| Engine pitches            | `ENGINE_NORMAL`, `ENGINE_BOOST` in `sound.s` |
| The sweep                 | `SWEEP_A`, `SWEEP_B`, `SWEEP_TICKS`          |
| The crash's envelope      | `EffectVoice` in `sound.s`                   |
| The crash's falling pitch | `NoisePitch` in `explosion.s`                |
| A tune's notes            | Its patterns and lists in `tunes.inc`        |
| An instrument             | `InsWave` to `InsHitHi` in `tunes.inc`       |
| A tune's tempo            | `MenuFrames`, `GameFrames` in `tunes.inc`    |

Anything new that writes to the SID has to check `SoundMode` first, the way the engine and crash routines do, or it
will fight the music for a voice.

---

## Not Yet Done

- A fanfare for a new hi-score. The player can take another tune now.
- Players on this page for each sound, which my Dork's Dilemma and Tycoon Tex pages have. Those are made by a
  script that runs the game's routines in a 6502 simulator, and this project doesn't have one yet.
- Getting the sounds out as WAVs or note data for someone else to work on. Proposed in the Remix plan, not built.
- One engine on the shared voice while music plays, which the plan allows for.
- Sounds for the menu, a bonus or the bouncer. There are none.
