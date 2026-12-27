# Fika for Logic

A watercolour look for Logic Pro on the Mac. It swaps the dark, computer-ish interface for paper, brush strokes and handwriting.

![Six brush strokes on paper that swell and thin with the sound in them](docs/fika-strokes.png)

*A test picture drawn by the brush in this project, with made-up sounds. It isn't a screenshot of Logic Pro.*

**Shared as is, and not maintained.** This is a finished hobby project. A Logic Pro update may break it, and nobody will be fixing it. You're welcome to copy it and take it further.

## What it changes

- Regions are strokes of a calligraphy brush, in the colours of your tracks. They swell where the audio is loud or the MIDI notes are played hard.
- Track icons are swatches of paint.
- An armed track gets a red seal, and pan knobs are brushed rings with a red dot.
- Labels are handwritten, the background is paper, and grid lines are faint.
- Region names are hidden in the Tracks area.

Some parts, such as the Piano Roll and the Mixer, have only had a light recolouring.

## What you need

- A Mac with Apple silicon (M1 or newer)
- Logic Pro 13.0.1 in your Applications folder, bought once (not the Creator Studio subscription)

It has only been tested on one Mac, with that version of Logic Pro and macOS 27.2.1.

## Install it

1. Download [Fika.for.Logic.zip](https://github.com/ccthink/fika-for-logic/raw/main/download/Fika.for.Logic.zip) and open it.
2. Save your work and quit Logic Pro.
3. Drag **Fika for Logic** into your Applications folder and open it.
4. macOS warns you that it can't check the app, because it isn't registered with Apple. Close the warning, go to **System Settings > Privacy & Security**, scroll down to Security and click **Open Anyway**. You only do this once.
5. Click **Start Logic Pro**. Try it on a copy of a project first.

The **Check for Updates** button looks at the project that this is based on, not at Fika.

## Go back

Open Logic Pro from its own icon and it looks the way Apple made it. To remove Fika, put the app in the Trash.

## How it works

The app starts Logic Pro with a small library loaded into it. The library changes how the interface is drawn while Logic Pro runs. It doesn't change the Logic Pro app or your projects. It writes a file of drawing notes (shapes and sizes only) to `~/Library/Caches/io.github.karlingen.i-see-logic-pro` and doesn't send it anywhere.

## Build it yourself

You need the Xcode Command Line Tools (`xcode-select --install`). Then, from this folder:

```sh
sh fika.sh
```

This runs the tests, builds the app, copies it to Applications and opens it.

You can switch parts off by adding lines to `theme/fika-switches.txt` before you build:

- `no swell` keeps the strokes even
- `show names` brings back the region names
- `no paper`, `no hand`, `no ink` and `no lines` leave out the paper, the handwriting, the dark ink and the faint lines

The brush is in `theme/watercolor.h`, and the code that puts it into Logic Pro is in `theme/light-theme.m`. `AGENTS.md` describes the original project's code.

## Credits

- Based on [I See Logic Pro](https://github.com/karlingen/i-see-logic-pro) by Karl Metum and contributors, who did the hard work of making Logic Pro light. MIT licence, see `LICENSE`.
- The Fika changes were written with Claude, and are shared under the same licence.
- Handwriting font: Patrick Hand by Patrick Wagesreiter, SIL Open Font License, see `theme/PatrickHand-LICENSE.txt`.

Logic Pro is a trademark of Apple Inc. This project isn't made or approved by Apple.
