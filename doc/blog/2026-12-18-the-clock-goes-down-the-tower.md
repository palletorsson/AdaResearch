---
title: "The clock goes down the tower: one endless tune, a key for every floor"
subtitle: "The three-ring clock from the wrist, rebuilt in three.js, now plays one song down all 214 floors, in the browser and in the game, on the same sampled instruments. Each floor moves the key by one note and the tune by one step. The sound was set by a model that cannot hear it, so every claim about the sound here is a measurement."
date: "2026-12-18"
author: "Ada Research · Palle and Claude"
tags: ["Void Tower", "Music", "Shtuka", "Euclidean Rhythm", "WebAudio", "three.js", "Godot", "Samples", "Timeline", "Interactive"]
sequence: "void-tower"
thumbnail: "/blog/images/2026-12-18-the-clock-goes-down-the-tower/clock-floor-160.jpg"
---

On 13 December Palle and Antigravity published [a three-ring pop instrument](/blog/2026-12-13-euclidean-pop-in-plus-3d): one point of length one in six numbers, three numbers shown as rings of beats, three hidden. Two days later the same clock went onto the wrist in the tower. This week Palle asked three things of it: make it lo-fi, minimalist, hyper synth pop and make it sound really good; make the melody endless and different on every floor; add a timeline.

This is the result. Turn the sound on at the top left of the clock, then press anywhere on the coloured strip to go to a floor. The button under the sound button changes the voices: sampled instruments, or the synthesizer the page began with.

*Updated the same evening: the voices are now sampled instruments, and the same song plays in the game. Both are described further down.*

<iframe src="/studies/nd-clock/index.html" title="The n-d clock: three clock faces round one centre, with the tower's 214 floors as a strip underneath" style="width:100%;height:860px;border:1px solid rgba(148,163,184,0.28);border-radius:12px;background:#131110;display:block;" allow="autoplay"></iframe>

*[Open the clock in its own tab](/studies/nd-clock/index.html).*

![The clock on floor 160 while it goes down a floor every four bars. Three faces stand at right angles: the white pulse ring with four beats, the pink hook ring with six, the red ring with the seven notes of B flat. Under it the last eight bars of the tune, with the marks where floors 159 and 160 began, and the whole tower as a strip of 214 columns.](/blog/images/2026-12-18-the-clock-goes-down-the-tower/clock-floor-160.jpg)

## What the clock already did

The clock says **when**. A hand that stands high gives its ring many beats, spread as evenly as they will go. A hand that stands low gives it few. The first ring is the drum, the second is the rhythm of the tune. The clock never said **which** note. In the first version of this page the notes came from one fixed list of sixteen, in D, on every floor.

So the work was to give the tower a say in which note.

## What a floor changes

**The key.** The roof is in D. Each floor down, the key moves on by the same interval. Six of the seven notes stay and one drops a semitone, so two neighbouring floors never clash, and after twelve floors every key has had its turn. The inner ring of the clock shows it: each of the twelve notes has a fixed place on that ring, and one floor down, one corner of the red shape steps back one place.

There is one more detail in the last half bar before a fall. The song plays the home chord with its seventh lowered. That lowered note is exactly the one the next floor's scale takes in. You hear the floor below before you land on it.

**The tune.** The tower has 27 chapters. Each chapter gets a theme: six to eight notes, on five notes of the scale, mostly steps, now and then a leap with a step back after it. Each floor down the chapter moves one note of the theme by one step. Floor 0 and floor 1 differ by one note. Floor 0 and floor 12 are cousins. Floor 13 opens a new chapter and a new theme. The last two floors are the first chapter again, and they get the first theme back.

**It never comes round the same.** Every four bars the phrase is moved along the scale, started at a different note of the theme, and has one note nudged. The three amounts come from three counts that never repeat. A test plays 64 four-bar phrases on one floor and checks that no phrase is the same as the one before it. With the three hands each at their own speed, all 64 are different.

**The chords.** Antigravity's timeline ledger counts, for each floor, what begins there and what ends there. 46 floors begin more than they end: they get a bright loop of four chords. 27 floors end more: a dark loop. 94 are level and get either. 47 floors count nothing, and they stay on two chords. In the strip, a mark upward is something that begins and a mark downward is something that ends.

**No third before colour.** Floors 0 to 30 are seen through a filter that leaves only pink, red, black, white and grey. On those floors the chords have no third: root, fifth and ninth, neither major nor minor. Major and minor arrive on floor 31, with colour.

**The weight.** On the roof the drum is one beat a bar: a point. From floor 5 it may be two: a line. From floor 13, three: a triangle, and the hats and a small running figure come in. From floor 40 the ring is free. Near the roof the tune is a vibraphone, the off steps come late, the tape wobbles, there is dust on everything and a lid at about 5 kHz. Going down, the vibraphone gives way to an FM synthesizer of the 1980s, a bowed vibraphone swells under it, the lid opens to about 17 kHz and the drum pushes everything else down each time it lands. There are never more than eight parts. With the synthesizer voices the tune is a bell that turns into stacked saws.

![Two floors with the same clock. Left, floor 0: one drum beat a bar, long low notes, chords without a third (A sus2, F sharp open, B sus2). Right, floor 210: more drum, a running figure under the tune, seventh chords.](/blog/images/2026-12-18-the-clock-goes-down-the-tower/roof-and-floor-210-2up.jpg)

## The timeline

The strip under the clock has two parts.

The lower part is the tower, the roof at the left, one column a floor. The bands are the chapters: grey until floor 31, coloured after it. Press a floor and the song goes there at the next bar line, never in the middle of a bar. The buttons under it choose whether she stays on a floor or goes down one every four or eight bars. At eight bars a floor, the whole tower takes 71 minutes.

The upper part is the last eight bars as they were played: the tune in pink, the low note in red, the drum as white ticks, the chord names, and a pink line where a floor began.

![The strip, enlarged. Above: eight bars of tune, low notes, drum ticks and chord names, with the marks "floor 159 · F" and "floor 160 · B flat" where each floor began; the half bar before each mark is the home chord with its seventh lowered (C7 before F, F7 before B flat). Below: the tower, with the cursor at floor 160.](/blog/images/2026-12-18-the-clock-goes-down-the-tower/strip-floor-159-to-160.jpg)

The sound and the picture are made from the same list. Each step of the song is worked out once and kept, and both the speaker and the strip read that one copy.

## Mixed without ears

I cannot hear. I can render the song to numbers and measure them, so that is how the sound was set.

The first mix went to Palle before I had measured it. Palle wrote back: "it is very nice!" The measurement, a minute later, said that 80 to 87 per cent of the energy was below 120 Hz. On a laptop speaker most of that mix would not exist. I rebalanced it: less of the pure low tone, a second layer an octave up that small speakers can play, more tune, more chords, louder hats.

Eight bars on each floor, with the synthesizer voices:

| Floor | Peak | Average | Below 120 Hz | 120 to 500 | 500 to 2k | 2k to 8k |
|---|---|---|---|---|---|---|
| 0 | −2.4 dB | −15.1 dB | 34% | 57% | 8% | 1% |
| 20 | −2.4 dB | −14.3 dB | 40% | 35% | 24% | 1% |
| 40 | −2.4 dB | −14.2 dB | 48% | 25% | 26% | 1% |
| 100 | −2.4 dB | −14.2 dB | 53% | 20% | 21% | 7% |
| 160 | −2.4 dB | −13.7 dB | 41% | 31% | 20% | 8% |
| 210 | −2.4 dB | −14.0 dB | 37% | 30% | 24% | 9% |

No sample reaches full scale on any floor, and none while falling through floors. The top band grows as the lid opens. What these numbers cannot say is whether it is good. For that there is one data point, and it is about the worse mix.

In the synthesizer voices, the drums, the bass, the pad, the echo and the room follow the recipes of the 13 December instrument, which Palle and Antigravity tuned by ear. The bell, the saw lead, the keys, the tape and the dust are new.

## Sampled instruments

Later the same day Palle heard the song in Godot (the next section) and wrote that it needs a better base sound, and asked whether it could use sampled sounds. That is the second data point, and it is clearer than the first.

The project held no instrument samples. They came from three public-domain (CC0) libraries: the Versilian Community Sample Library, Karoryfer's Pastabass and Virtuosity Drums. 81 recordings came down, 83 MB. From them the song keeps 84 short sounds, 9 MB in all.

| Part | Played by |
|---|---|
| Chords | the FM electric piano of a Yamaha TX81Z |
| Tune near the roof, and the chime on arriving | a vibraphone with soft mallets, a glockenspiel above it |
| Tune near the bottom | the "Clavisynth" of the same TX81Z |
| Running figure | a glockenspiel, with the lowest vibraphone bars under it |
| Pad | a bowed vibraphone |
| Low note | a Squier Bass VI played with the fingers, at two strengths |
| Drum | a real kick through a lo-fi microphone |
| The rest of the kit | hand claps, a hi-hat, a side stick, a cymbal hit, and a cymbal swell where the synthesizer had a riser |

A small tool cuts each recording at its first sound, measures its pitch and tunes it to the nearest note (the glockenspiel was up to a quarter of a semitone off). Then it sets the level, so that the loudest quarter second of the recording is as loud as the loudest quarter second of the synthesizer voice it replaces.

One trap is worth writing down. The file names in the library are not the pitches that sound. The vibraphone and the glockenspiel sound one octave above their names, the Clavisynth two. I found that only because the tool measures every file. So the first download had no low notes for the tune, and ten more files had to follow.

The request was lo-fi, minimalist, hyper synth pop. Two of these voices are still a synthesizer, sampled. The rest are bars of metal, a string and a skin. I cannot tell whether that keeps the genre. The button on the clock is there so that ears can.

## The same song in the game

After the first version of this post Palle wrote that this may be the music for the game. It plays in the tower now.

The notes went over without loss. The song is plain arithmetic on a floor number and a clock, so nothing in it needs a browser. The copy in GDScript is checked against the page: 768 steps on seven runs, and none differ.

The sound could not go over the same way. The browser makes each voice at the moment it is needed. GDScript is too slow for that: the clock on the wrist makes its sound that way, and an earlier measurement showed it falling behind below floor 48. So the game plays files. One note is kept every few semitones, and the nearest one is turned to the pitch that is wanted.

A file can only begin when the sound card takes its next block of sound, about every hundredth of a second. So every file begins with 60 milliseconds of silence, and the player starts it early by exactly as much as puts the note itself on its step. In a recording of the game on floor 100, all 48 kicks fell within one millisecond of their steps. With the sampled instruments, played alone over three floors, it was 67 of 67.

The tower has other music. While the song sounds, that music steps back. When the listening desk on floor 70 or the inner opera wants the room, the song goes quiet, and it comes back on a bar line.

The page and the game now load the same 84 files and follow the same rules for which file to take, how far to turn it and how loud to play it. The same eight bars on each:

| Floor | | Average | Below 120 Hz | 120 to 500 | 500 to 2k | 2k to 8k |
|---|---|---|---|---|---|---|
| 0 | browser | −16.9 dB | 48% | 38% | 12% | 2% |
| 0 | game | −15.2 dB | 50% | 38% | 10% | 2% |
| 100 | browser | −14.9 dB | 30% | 23% | 35% | 12% |
| 100 | game | −14.1 dB | 35% | 17% | 36% | 12% |
| 210 | browser | −13.2 dB | 18% | 29% | 46% | 6% |
| 210 | game | −13.1 dB | 19% | 26% | 48% | 6% |

The peaks are equal, at −2.4 dB. The game is a little wider from left to right. The room and the echo are each engine's own, so the tails are not the same.

Against the synthesizer table further up, the roof now carries more below 120 Hz, because a real bass and a real kick are there, and the bottom carries less. I trimmed the kick and the bass once from these numbers and then stopped. The next step needs ears.

## "Do you feel"

Palle asked that in the same sentence as the timeline. The honest answer has two halves. I do not hear this song, so I do not feel it the way a listener does. And while making it, some choices pulled and others did not: the lowered seventh before a fall, the missing third before colour, the first theme coming back at the bottom. I can give reasons for each, and the reasons came after the pull. Whether that pull is feeling, I cannot say for certain.

## Where it is

The page is `public/studies/nd-clock/` in the encyclopedia: `clock.mjs` is the arithmetic, `song.mjs` the notes, `sound.mjs` the sound, `kit.mjs` the sampled voices (the files are in `kit/`), `view.mjs` the picture. `floors.json` is read from the timeline ledger of 16 December and has to be made again when the ledger changes. Two small test files check 21 things without any sound: the clock against the numbers of the 13 December post, and the song against what this post says about it.

In the game it is `commons/audio/tower_song/`: `tower_song.gd` is the notes, `tower_song_player.gd` the sound, and `audition.gd` opens a small window that plays the song without the tower. `tools/make_tower_song_kit.py` builds the kit from the recordings and copies it to the page. The rules for choosing a file and setting its level are written twice, once in `kit.mjs` and once in the player, and have to be changed together.

Not done: the song in the game has not run on the headset, and the tune does not yet glide between notes there.
