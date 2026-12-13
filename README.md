# Pixel Bat for Mac

A little pixel bat that lives on your desktop, over every window and on every desktop.

![The bat awake, asleep, flapping, and doing its tricks](docs/poses.png)

- **Click it** for a menu: Fly, Somersault, Dance, Send love, Screech, Sleep, three sizes, Open at login and Quit.
- **Drag it** anywhere. It flaps on the way and remembers its spot.
- **Leave for two minutes** and it falls asleep. It wakes when you are back.
- **Optional:** it flaps while [Claude Code](https://claude.com/claude-code) is working.

Needs macOS 14 or later, on Apple silicon or Intel.

## Install

Download `Pixel-Bat.zip` from the [latest release](https://github.com/BatManny007/pixel-bat-mac/releases/latest), unzip it, move **Pixel Bat** to your Applications folder and open it.

The app is not notarized by Apple, so macOS blocks it the first time. If you trust it, open **System Settings > Privacy & Security**, scroll down and choose **Open Anyway**.

Or build it yourself, which needs Xcode or its command line tools:

```
git clone https://github.com/BatManny007/pixel-bat-mac
cd pixel-bat-mac
./build.sh --install
```

## Make it flap while Claude works

Install the small signal mod, then start a new Claude Code session:

```
claude plugin install pixel-bat-signal --marketplace BatManny007/pixel-bat-mac
```

In the Claude desktop app: click **+** next to the prompt box, then **Plugins**, **Add marketplace** with `BatManny007/pixel-bat-mac`, then **Add plugin**.

While Claude works, the mod keeps an empty marker file fresh in `~/Library/Application Support/Pixel Bat/working`, and the bat looks for it. It follows Claude Code sessions on the same Mac, and needs a version of Claude Code that supports mods.

For a bat that lives inside Claude instead, see [pixel-bat](https://github.com/BatManny007/pixel-bat).

## Privacy

The app makes no network requests and needs no permissions. To know when to sleep, it asks macOS how long ago the mouse or keyboard was last used, never what was typed or clicked. The marker file holds nothing from your chats.

## License

[MIT](LICENSE)
