<img src="icon/logo.png" width="160" alt="Pecking Order icon">

# Pecking Order

An addon for World of Warcraft Forever that lets you choose which windows sit in front of which.

Some addon windows always stay in front of your bags or character window, no matter what you click. Pecking Order lets you decide the order.

## Install

Copy the `PeckingOrder` folder into `World of Warcraft\_forever_\Interface\AddOns` and type `/reload`.

## Use

1. Type `/order` and press **Pick a Window**. `/order pick` goes straight to picking.
2. Click the window you want to change. Scroll to reach a window behind another one.
3. Use the arrows to move it: Far Back, Back, Normal, Front or Very Front.

Windows on the same layer take turns: the one you clicked last is in front. Your choices are saved for all your characters.

Blackthornes, Dungeon Journal, Baganator, Bagnon and Pecking Order itself are in the list when installed. They start on **Default**, so nothing changes until you choose a layer. Bagnon support has not been tested in game yet.

## Good to know

- A window with no name that Pecking Order can't find again is only changed until you `/reload`. The list says so.
- Protected windows can't be changed in combat. The change is made when combat ends.
- Pop-ups that an addon places on their own layer keep that layer.

## Code

| File | What it does |
|---|---|
| `PeckingOrder/Core.lua` | Keeps windows on their chosen layer, saves the rules, slash commands |
| `PeckingOrder/Presets.lua` | The addons that are in the list from the start. Add one here |
| `PeckingOrder/Blackthornes.lua` | Stops two Blackthornes buttons from catching clicks through other windows |
| `PeckingOrder/Picker.lua` | Picking a window by pointing at it |
| `PeckingOrder/Window.lua` | The `/order` window |
| `icon/` | The icon and the script that draws it |

## License

MIT, see [LICENSE](LICENSE). Pecking Order is not made or endorsed by the authors of the addons named here.
