# Sound and Music

Every sound the Remix makes and the music: what each one is, when the game plays it and the numbers that make it.
This is how things stand at 0.17.0. The routines are in [the platform layer](PLATFORM_LAYER.md) and the plan for the
soundtrack is in [the Remix plan](REMIX_PLAN.md).

The Oric game had three sounds, all on its AY chip: the two engines, the rising sweep that starts a round and the
explosion. They're here on the SID with the Oric's pitches. The music is new in the Remix, and the tune and its
player are placeholders. I've played with it on and it's fine for now.

---

## What There Is

| Sound             | In the source  | Voice      | When                                |
|:------------------|:---------------|:-----------|:------------------------------------|
| Player 1's engine | `EngineTone`   | 1          | All through a round                 |
| Player 2's engine | `EngineTone`   | 2          | All through a round                 |
| The start sweep   | `StartSweep`   | 1 and 2    | As a round starts, 2.6 s            |
| The crash         | `ExplosionSfx` | 3          | A cycle hits something              |
| A pick-up         | `PickupSfx`    | 3          | A cycle takes one                   |
| The tune          | `MusicPlay`    | 1–2 or 1–3 | Intro, menu, and a game if it's set |

The sound effects are in `src/sound.s`, the falling pitch of the crash in `src/explosion.s` and the music in
`src/music.s`.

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

One short tune loops: four bars in A minor, F, C and G at 125 beats a minute on PAL, about 7.7 seconds a loop. It's
three tracks, one for each voice, and each voice has one fixed sound.

| Voice | Part | Wave       | Attack, decay | Sustain, release |
|:------|:-----|:-----------|:--------------|:-----------------|
| 1     | Bass | Pulse, 50% | 2 ms, 300 ms  | 10, 204 ms       |
| 2     | Lead | Sawtooth   | 2 ms, 1.5 s   | 8, 300 ms        |
| 3     | Pad  | Triangle   | 56 ms, 300 ms | 12, 750 ms       |

The bass plays the bar's root in eighths, jumping up an octave on the off beats. A note is released two frames
before its end. There's no filter, vibrato or any other effect.

A track is pairs of bytes, a note and a length in frames, ending with `$FF`, which sends it back to its start. Notes
run from C2 to B5 and the whole tune fits in one table under 256 bytes. The player and tune take about 380 bytes of
the main program.

### How It Fits In

`MusicPlay` is called once a frame from the frame interrupt, so the tune never stalls when the game is busy.
`MusicInit` starts it on three voices or on two, and `MusicStop` gives the SID back to the engines and the crash.

### How the Voices Are Shared

The SOUND row on the menu says what a game plays. The intro and the menu always have the tune on all three voices.

| Setting           | Voices 1 and 2 | Voice 3     |
|:------------------|:---------------|:------------|
| Music and effects | Bass and lead  | Crash noise |
| Music only        | Bass and lead  | The pad     |
| Effects only      | Both engines   | Crash noise |

With music and effects there are no engine drones and the tune loses its pad. The start sweep is skipped while music
plays, but the round still waits the same 2.6 seconds, so a round starts when it always did.

---

## PAL and NTSC

All the pitches are right on a PAL machine and about 4% sharp on NTSC, which isn't corrected. The tune keeps its
tempo on NTSC because the player leaves out every sixth call.

---

## Changing a Sound

| To change                 | Edit                                         |
|:--------------------------|:---------------------------------------------|
| Engine pitches            | `ENGINE_NORMAL`, `ENGINE_BOOST` in `sound.s` |
| The sweep                 | `SWEEP_A`, `SWEEP_B`, `SWEEP_TICKS`          |
| The crash's envelope      | `EffectVoice` in `sound.s`                   |
| The crash's falling pitch | `NoisePitch` in `explosion.s`                |
| The tune's notes          | `Bass`, `Lead`, `Pad` in `music.s`           |
| The tune's three sounds   | `VoiceWave`, `VoiceAD`, `VoiceSR`            |
| The tempo                 | `STEP` in `music.s`                          |

Anything new that writes to the SID has to check `SoundMode` first, the way the engine and crash routines do, or it
will fight the music for a voice.

---

## Not Yet Done

- The real tunes, made in a tracker, with the player under the BASIC ROM at `$A000`. Who writes them is open.
- Players on this page for each sound, which my Dork's Dilemma and Tycoon Tex pages have. Those are made by a
  script that runs the game's routines in a 6502 simulator, and this project doesn't have one yet.
- Getting the sounds out as WAVs or note data for someone else to work on. Proposed in the Remix plan, not built.
- One engine on the shared voice while music plays, which the plan allows for.
- Sounds for the menu, a bonus or the bouncer. There are none.
