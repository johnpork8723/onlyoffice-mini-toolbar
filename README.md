# Mini toolbar for ONLYOFFICE Desktop Editors for Linux (unofficial)

A small floating toolbar that appears when you select text with the mouse, similar to the one in other word processors.

> This is an independent community add-on. It is not made or endorsed by ONLYOFFICE.

Appearance

![The mini toolbar](Screenshot_20261211_154708.png)

Theming

![Theme colors](themes.png)

## What it does

- Font and font size, bigger and smaller text
- Format painter
- Bold, italic, underline
- Highlight and font color
- Bullets and numbering, with a few styles

## Requirements

- Linux
- ONLYOFFICE Desktop Editors installed as a **Flatpak** (`https://flathub.org/it/apps/org.onlyoffice.desktopeditors`)
- Developed for version **10.0.0** on x86_64 (not tested on arm64 but theoretically it will work with different architecture)

## Install

1. Download `onlyoffice-mini-toolbar.sh`.
2. Close ONLYOFFICE.
3. In a terminal, go to the folder with the file (usually `cd ~/Downloads`) and run:

   ```bash
   sudo bash onlyoffice-mini-toolbar.sh
   ```

4. Open ONLYOFFICE and select some text in a document.

If you installed ONLYOFFICE only for your own user (`flatpak install --user`), run the command without `sudo`.

## Remove

Close ONLYOFFICE, then run:

```bash
sudo bash onlyoffice-mini-toolbar.sh remove
```

## After an ONLYOFFICE update

An update removes the toolbar. Run the install command again. A newer ONLYOFFICE version may likely break it.

## What the script changes

Inside the installed app's Document editor folder, it:

- adds one file, `mini-toolbar.js`
- adds one line to `index.html` (and `index_loader.html` if present) to load it
- keeps a copy of each changed page as `.orig`, which `remove` restores

The script itself downloads nothing. Please read it before running it, as you should with any script that uses `sudo`.

## Limits

- Document editor only (not spreadsheets, presentations or PDFs)
- Appears after selecting with the mouse, not the keyboard
- The toolbar's labels are in English

## Credits and license

The code was written with Claude, an AI model made by Anthropic.

Licensed under the [GNU AGPL v3.0](LICENSE). Provided as is, without warranty.
