# Fika for Logic

A watercolour look for Logic Pro on the Mac. It swaps the dark, computer-ish interface for paper, brush strokes and handwriting.

# ⬇️ [Download Fika for Logic](https://github.com/ccthink/fika-for-logic/raw/main/download/Fika.for.Logic.zip)

**You don't need to know any code.** Click the link above and ignore the list of files on this page.

## How to install it

**Check first:** you need a Mac with an M1 chip or newer, and Logic Pro 13.0.1, the version you buy once (not the Creator Studio subscription). To check, open Logic Pro and choose **Logic Pro > About Logic Pro**.

1. **Download it** with the link above. Open the zip in your Downloads folder if it hasn't opened by itself.
2. **Quit Logic Pro.** Save your work first.
3. **Drag Fika for Logic into your Applications folder**, then double-click it.
4. **Get past the warning.** Your Mac will say it can't check the app, because it isn't registered with Apple. Close the message, open **System Settings > Privacy & Security**, scroll down and click **Open Anyway**. You only do this once.
5. **Click Start Logic Pro.** Try it on a copy of a project first.

From then on, open Logic with the Fika icon whenever you want the paper look. Want normal Logic back? Quit, then open Logic Pro from its own icon.

It has only been tested on one Mac, running macOS 27.2.1. The **Check for Updates** button looks at the project that this is based on, not at Fika.

![Six brush strokes on paper that swell and thin with the sound in them](docs/fika-strokes.png)

*A test picture drawn by the brush in this project, with made-up sounds. It isn't a screenshot of Logic Pro.*

**Shared as is, and not maintained.** This is a finished hobby project. A Logic Pro update may break it, and nobody will be fixing it. You're welcome to copy it and take it further.

## What it changes

- Regions are strokes of a calligraphy brush, in the colours of your tracks. They swell where the audio is loud or the MIDI notes are played hard.
- Track icons are swatches of paint.
- An armed track gets a red seal, and pan knobs are brushed rings with a red dot.
- Labels are handwritten, the background is paper, and grid lines are faint.
- Region names are hidden in the Tracks area.

The app has three painted looks. **Fika** is the watercolour one described here. **Meadow** turns each region into a row of flowers that grow with the sound, and the colour of the track picks the flower. **Cordel** prints black figures like the woodcuts on Brazilian cordel booklets, such as cacti, suns, birds and kites.

Some parts, such as the Piano Roll and the Mixer, have only had a light recolouring.

## Remove it

Put the app in the Trash. It doesn't change Logic Pro, so there's nothing else to undo.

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
