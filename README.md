# Fika for Logic

Three hand-made looks for Logic Pro on the Mac: watercolour, a flower meadow and Brazilian-style woodcuts. They swap the dark, computer-ish interface for paper, pictures and handwriting.

![Logic Pro with a row of poppies and a row of daisies in place of its regions](docs/meadow-in-logic.jpg)

*Meadow in Logic Pro, a real screenshot.*

# ⬇️ [Download Fika for Logic](https://github.com/ccthink/fika-for-logic/raw/main/download/Fika.for.Logic.zip)

**You don't need to know any code.** Click the link above and ignore the list of files on this page.

## How to install it

**Check first:** you need a Mac with an M1 chip or newer, and Logic Pro 13.0.1, the version you buy once (not the Creator Studio subscription). To check, open Logic Pro and choose **Logic Pro > About Logic Pro**.

1. **Download it** with the link above. Open the zip in your Downloads folder if it hasn't opened by itself.
2. **Quit Logic Pro.** Save your work first.
3. **Drag Fika for Logic into your Applications folder**, then double-click it.
4. **Get past the warning.** Your Mac will say it can't check the app, because it isn't registered with Apple. Close the message, open **System Settings > Privacy & Security**, scroll down and click **Open Anyway**. You only do this once.
5. **Pick a look and click Start Logic Pro.** Try it on a copy of a project first.

From then on, open Logic with the Fika icon whenever you want the paper look. To change looks, quit Logic, open Fika and pick another. Want normal Logic back? Quit, then open Logic Pro from its own icon.

It has only been tested on one Mac, running macOS 27.2.1. The **Check for Updates** button looks at the project that this is based on, not at Fika.

## The three looks

### Fika

Regions are strokes of a calligraphy brush, and track icons are swatches of paint.

![Four tracks painted as red, blue, yellow and green brush strokes on paper](app/previews/preview-fika.png)

![Logic Pro with a red and an olive brush stroke in place of its regions](docs/fika-in-logic.jpg)

*Fika in Logic Pro, a real screenshot. The strokes swell where the notes are played harder.*

### Meadow

Regions are rows of flowers. A ladybird sits on an armed track, and volume sliders are stems.

![Four tracks drawn as rows of poppies, cornflowers, wheat and ferns](app/previews/preview-meadow.png)

### Cordel

Regions are black figures, like the woodcuts on Brazilian cordel booklets.

![Four tracks drawn as black woodcut fires, birds, kites and cacti](app/previews/preview-cordel.png)

*The pictures of four tracks (Drums, Bass, Keys and Strings) are the app's previews, drawn with its own brush and made-up sounds. They aren't screenshots of Logic Pro.*

## Change the pictures

In Meadow and Cordel, the colour of a **region** picks its picture. Click the region, choose **View > Show Colors**, then click a colour. The colour of the track only changes the small icon beside its name.

| Region colour | Meadow | Cordel |
|---|---|---|
| Red | Poppy | Fire |
| Orange | Marigold | Sun |
| Yellow | Wheat | Kite |
| Lime or teal | Daisy | Star |
| Green | Fern | Cactus |
| Blue | Cornflower | Bird |
| Purple | Lavender | Fish |
| Pink | Tulip | Flower |
| Grey or muted | Dandelion | Moon |

**Shared as is, and not maintained.** This is a finished hobby project. A Logic Pro update may break it, and nobody will be fixing it. You're welcome to copy it and [make your own design](#make-your-own-design).

## What it changes

- Regions follow the sound: strokes swell, and flowers and figures grow, where the audio is loud or the MIDI notes are played hard.
- Default track icons are painted to match the look. Icons you chose yourself may stay as they are.
- Labels are handwritten, the background is paper, and grid lines are faint.
- Region names are hidden in the Tracks area.

Some parts, such as the Piano Roll and the Mixer, have only had a light recolouring.

## Remove it

Put the app in the Trash. It doesn't change Logic Pro, so there's nothing else to undo.

## How it works

The app starts Logic Pro with a small library loaded into it. The library changes how the interface is drawn while Logic Pro runs. It doesn't change the Logic Pro app or your projects. It writes a file of drawing notes (shapes and sizes only) to `~/Library/Caches/io.github.karlingen.i-see-logic-pro` and doesn't send it anywhere.

## Make your own design

Please do! You could paint a coral reef, a night sky or your nan's wallpaper. You don't need to know any code: you describe what you'd like, and an AI app does the building.

**What you need:** the Claude or ChatGPT app on your Mac. You may need a paid plan. At the time of writing (December 2026), Claude needs one for this, while ChatGPT includes a small amount for free.

1. **Get the app.** Download [Claude](https://claude.com/download) or [ChatGPT](https://chatgpt.com/download), then open it and sign in.
2. **Get the Fika files.** At the top of this page, click the green **Code** button, then **Download ZIP**. Open the zip in your Downloads folder. (This is a different download from the app itself.)
3. **Keep a spare.** In your Applications folder, right-click Fika for Logic and choose **Duplicate**, because your new version will replace the original.
4. **Show the AI the folder.** In Claude, click **Code** and choose **Local**. In ChatGPT, choose **Codex**. Then open the folder you just downloaded.
5. **Paste in a prompt** from below. Change the parts in [brackets] to what you want.

The AI will ask before it does certain things, and may need to install Apple's free developer tools the first time. If you're not sure about something, ask it to explain.

It will probably take a few rounds. Screenshots help a lot, so send one each time and say what looks wrong. Test on a copy of a project.

### Try a new design

```text
This folder is Fika, a theme that changes how Logic Pro looks. Read README.md
and AGENTS.md first.

I'd like to add a new look called [Coral Reef]. Each region should become
[a row of coral and fish], and the region's colour should pick which one.
They should grow where the sound is louder, as they do in Meadow. The mood
is [calm, faded, like an old picture book].

Before you change any code, show me a mockup picture of a few tracks and wait
for my OK. Then add it as a fourth look beside Fika, Meadow and Cordel, and
leave those three as they are. Use my own ideas or original drawings, not
someone else's characters or artwork.

I'm not a programmer, so explain things simply. Remind me to save my work and
quit Logic Pro before you build with: sh fika.sh
```

### Change something small

```text
This folder is Fika, a theme that changes how Logic Pro looks. Read README.md
and AGENTS.md first.

In the [Meadow] look, I'd like [the poppies to be smaller and the background
to be a warmer cream]. Change only that. Remind me to save my work and quit
Logic Pro before you build with: sh fika.sh
```

### Fix it when it stops working

First, open Logic Pro from its own icon. If the problem is still there, Fika isn't the cause. If it only happens with Fika, try this:

```text
This folder is Fika, a theme that changes how Logic Pro looks. Read README.md
and AGENTS.md first.

It has stopped working properly. What I see: [Logic opens but looks normal /
some parts are dark / it crashes]. It started [after a Logic Pro update / a
macOS update / I'm not sure].

Check which versions of Logic Pro and macOS I have, and compare them with the
version Fika was tested with (TESTED_LOGIC_BUILD in theme/gray-rule.h). Then
run "sh fika.sh log" and read check/logic-notes.txt, plus any recent Logic
Pro crash report. Tell me the likely cause in plain words before you change
anything.

Only change files in this folder. Don't change the Logic Pro app, my projects
or my Mac's security settings. If it can't be fixed safely, say so.
```

If you make something you like, you're welcome to share it. Keep the `LICENSE` file with it, so that Karl Metum's original work is credited.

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

The brush is in `theme/watercolor.h`, the flowers are in `theme/meadow.h`, the woodcuts are in `theme/cordel.h`, and the code that puts it into Logic Pro is in `theme/light-theme.m`. `AGENTS.md` describes the original project's code.

## Credits

- Based on [I See Logic Pro](https://github.com/karlingen/i-see-logic-pro) by Karl Metum and contributors, who did the hard work of making Logic Pro light. MIT licence, see `LICENSE`.
- The Fika changes were written with Claude, and are shared under the same licence.
- Handwriting font: Patrick Hand by Patrick Wagesreiter, SIL Open Font License, see `theme/PatrickHand-LICENSE.txt`.

Logic Pro is a trademark of Apple Inc. This project isn't made or approved by Apple.
