# Boutons: remap the front-panel buttons of an MPC Live III, from its own screen

Press **APPRENDRE** (learn), hit a physical button, pick what it should do. No computer, no text file to edit.

| Mapping | Choosing a track |
| --- | --- |
| ![Mapping page](images/mapping.png) | ![Track list](images/tracks.png) |
| ![What to show](images/display.png) | ![Macros page](images/macros.png) |

*Rendered previews of the plugin's pages. The interface is in French for now; English is planned.*

## What it does

- **36 buttons, 4 gestures each:** press, double press, long press, Shift + button. A gesture can also keep the MPC's original function.
- **Views:** Main, Track Edit, Arrange, Clip Matrix, Step Sequencer, MIDI Learn, Browser, Sampler and more.
- **Mixer:** any page (Volume, Pan/Volume, Send, Effects, I/O) for tracks 1 to 32, Submix 1 to 8, Return 1 to 4 and outputs 1/2, 3/4, 5/6.
- **Insert effects:** open effect 1 to 4 of any of those.
- **Moves:** previous / next track, Step Prev / Next, and up / down / left / right in the clip matrix, by x1, x4, x8 (and x16 for tracks and steps).
- **Others:** previous / next plugin preset, undo, redo, metronome, tap tempo.
- **8 macros** of 4 steps each.

Play, Play Start, Stop, Rec, Overdub, Menu and Shift are never remapped. Settings belong to the machine, not to the project.

## Status

Tested on **one** device: an **MPC Live III (Gen2, 64-bit), MPC OS 3.11**. It will not install on anything else.

- Version 17 is confirmed working there. Version 18 adds the clip matrix moves and two notes on screen; these passed the simulations but have no device report yet.
- Opening an insert effect has no script function, so the script taps the screen. It checks the track with the MPC before touching the slot. An MPC OS update that moves the mixer could break this part.

**Use it at your own risk.** It loads a library into the MPC program and needs root access. It is not made or supported by Akai / inMusic. Save your project first: the installer restarts the MPC program.

## Install

1. On the MPC, in *Preferences > Enhancements*, turn on **Enable Enhancements**, **External Plugin Support**, **Unverified Controller Scripts** and **Developer Mode** (SSH).
2. Download `boutons_v18.tar.gz` from the [Releases](../../releases) page.
3. From a computer on the same network, with your MPC's address:

```sh
scp boutons_v18.tar.gz root@MPC_ADDRESS:/tmp/
ssh root@MPC_ADDRESS 'cd /tmp && tar xzf boutons_v18.tar.gz && sh boutons_v18/installer.sh'
```

The installer keeps other preloaded modules, watches the MPC program for 40 seconds and puts everything back if something fails.

4. On the MPC, add the plugin **Boutons** (developer **AA Utility**, under External Plugins) to a plugin track. It makes no sound.

After a reboot, the module is loaded again only if the [MPC Add-Ins patch (Addin Restore)](https://github.com/open-mpc/mpc-vst-plugins/tree/main/tools/mpc_patch/addin_restore) is installed.

To remove everything:

```sh
ssh root@MPC_ADDRESS 'sh /data/mpc-addins/boutons-pistes/retirer.sh'
```

## How it works

1. `boutons4.c` builds `boutons_pistes.so`, loaded into MPC with `LD_PRELOAD`. It reads the private button port, recognises gestures and hides remapped presses from MPC by setting their velocity to 0.
2. Each action goes to a controller script, `boutonsPistes.lua`, through a virtual MIDI port (channel 16: CC 111 high bits, CC 110 number, CC 112 macro length, CC 119 heartbeat). Without the script, buttons keep their native function (a remapped Locate stays silent).
3. The plugin (`plugin/`) only edits the settings, through `bp_ctl()` exported by the module. They are saved in `/data/mpc-addins/boutons-pistes/boutons.conf`.

`spec.py` is the single list of buttons, functions and questions. It generates `table.h`, and `skin.py` draws the screens from it. Code comments are in French.

## Build and test

```sh
git clone https://github.com/inmusic-software/mpc-plugin-builder-sdk sdk
MPC_SDK=$PWD/sdk sh build.sh          # needs python3 + Pillow and aarch64-linux-gnu-gcc
lua5.4 test/t3.lua; lua5.4 test/t12.lua   # script, against a simulated MPC
bash test/run.sh                      # installer, in a simulated system (needs busybox)
```

`test/t3.c`, `test/fake.c` and `test/host.cpp` test the module and the plugin under qemu-aarch64.

## Credits

- Approach inspired by [akai_standalone_remap](https://github.com/mmiroshnikov/akai_standalone_remap) (MIT) and [mpc-addin-remote](https://github.com/sd88me/mpc-addin-remote) (MIT).
- Built with inMusic's [MPC Plugin SDK](https://github.com/inmusic-software/mpc-plugin-builder-sdk) (MIT).
- Notes from the [Open MPC](https://github.com/open-mpc) projects helped a lot.
- Designed and tested by benja0496-cmd; code written with Claude.

## En français

Boutons change la fonction des boutons physiques de la MPC Live III depuis son écran : appuie sur **APPRENDRE**, puis sur un bouton, et choisis ce qu'il doit faire. Chaque bouton a quatre gestes. Testé sur une seule machine, en 3.11 : à utiliser à tes risques, après avoir enregistré ton projet.
