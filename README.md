# MPC Remap Control

**Extend your workflow. Make your MPC answer to your fingers. Build muscle memory.**

Every producer has a gesture they repeat a hundred times a day. MPC Remap Control lets you put it under the button *you* choose: press **LEARN**, hit a real button on your MPC Live III or Akai Force, pick what it should do. One press, one place, every time, until your hands know the way without looking. No computer, no text file to edit, everything happens on the MPC's own screen.

**⬇ Download 1.5:** [MPC Live III](https://github.com/benja0496-cmd/mpc-remap-control/raw/main/download/mpc_remap_control_v1.5.tar.gz) · [Akai Force](https://github.com/benja0496-cmd/mpc-remap-control/raw/main/download/mpc_remap_control_force_v1.5.tar.gz), both for MPC OS 3.11 ([install steps](#install)).

By **ABRACADABJA**. Interface in English and French. [Version française plus bas](#en-français).

| Mapping | Choosing a track |
| --- | --- |
| ![Mapping page](images/mapping.png) | ![Track list](images/tracks.png) |
| ![What to show](images/display.png) | ![Macros page](images/macros.png) |
| ![Step button modes](images/step_buttons.png) | ![Track Select banks](images/track_select.png) |

*Rendered previews of the plugin's pages, drawn on a computer (that is why the first one says "Module missing").*

## What it does

- **36 buttons, 4 gestures each:** press, double press, long press, Shift + button. A gesture can also keep the MPC's original function.
- **Views:** Main, Track Edit, Arrange, Clip Matrix, Step Sequencer, MIDI Learn, Browser, Sampler and more.
- **Mixer:** any page (Volume, Pan/Volume, Send, Effects, I/O) for tracks 1 to 32, Submix 1 to 8, Return 1 to 4 and outputs 1/2, 3/4, 5/6.
- **Insert effects:** open effect 1 to 4 of any of those.
- **Moves:** previous / next track, Step Prev / Next, and up / down / left / right in the clip matrix, by x1, x4, x8 (and x16 for tracks and steps).
- **Step buttons (new in 1.3):** switch the 16 step buttons straight to Drum Seq, Track Select, Track Arm, Track Mute, Clip Launch and 10 more modes, with one press. The Last Step window closes by itself after 3 seconds, then the buttons go to Drum Seq (1.5).
- **Track Select (new in 1.3):** open the Track Select screen on bank A, B, C or D. Hold the button to keep it open, or press once: it closes when you pick a track, or after 4 seconds.
- **Others:** previous / next plugin preset, undo, redo, metronome, tap tempo.
- **8 macros** of 4 steps each.

Play, Play Start, Stop, Rec, Overdub, Menu and Shift are never remapped. Settings belong to the machine, not to the project.

### On the Akai Force

Same plugin, with the Force's own 39 buttons: Navigate, Matrix, Clip, Mixer, Master, Step Seq, Launch, the arrows, the 8 scene buttons and more. They all keep their original function until you change them. Two functions are missing because the Force does not have the matching hardware: **Step buttons** and **Track Select** (bank A to D). Play, Stop, Rec, Menu, Shift, the Track Select and Track Assign buttons and the Q-Links are never remapped.

| Force buttons | Navigation |
| --- | --- |
| ![Force button list](images/force_buttons.png) | ![Force navigation list](images/force_navigation.png) |

## Status

For the **MPC Live III (Gen2, 64-bit)** and the **Akai Force (32-bit)**, with MPC OS 3.11. Each package refuses to install on another machine.

- **MPC Live III:** version 1.5 is confirmed working by its author; version 1.3 is also reported working on a second MPC Live III. More reports are welcome: open an [issue](../../issues).
- **Akai Force:** an earlier build was tried by the author on a Force and works, a little slower than the Live III when changing windows. The 1.5 package passed the simulations but has no device report yet.
- Opening an insert effect has no script function, so the script taps the screen. It checks the track with the MPC before touching the slot. An MPC OS update that moves the mixer could break this part.

**Use it at your own risk.** It loads a library into the MPC program and needs root access. It is not made or supported by Akai / inMusic. Save your project first: the installer restarts the MPC program.

## Install

1. On the MPC, in *Preferences > Enhancements*, turn on **Enable Enhancements**, **External Plugin Support**, **Unverified Controller Scripts** and **Developer Mode** (SSH).
2. Download the package for your machine: [`mpc_remap_control_v1.5.tar.gz`](https://github.com/benja0496-cmd/mpc-remap-control/raw/main/download/mpc_remap_control_v1.5.tar.gz) (MPC Live III) or [`mpc_remap_control_force_v1.5.tar.gz`](https://github.com/benja0496-cmd/mpc-remap-control/raw/main/download/mpc_remap_control_force_v1.5.tar.gz) (Akai Force).
3. From a computer on the same network, with your MPC's address:

```sh
scp mpc_remap_control_v1.5.tar.gz root@MPC_ADDRESS:/tmp/
ssh root@MPC_ADDRESS 'cd /tmp && tar xzf mpc_remap_control_v1.5.tar.gz && sh mpc_remap_control_v1.5/installer.sh'
```

On an Akai Force:

```sh
scp mpc_remap_control_force_v1.5.tar.gz root@FORCE_ADDRESS:/tmp/
ssh root@FORCE_ADDRESS 'cd /tmp && tar xzf mpc_remap_control_force_v1.5.tar.gz && sh mpc_remap_control_force_v1.5/installer.sh'
```

The Force must run without MockbaMod: take its SD card out and restart first.

Run the installer even if you already copied the plugin folder by hand: the plugin is only the screen, and it shows "Module missing" until the installer has loaded the part that reads the buttons. It finds your plugin folder by itself (internal or external drive).

The installer keeps other preloaded modules, watches the MPC program for 40 seconds and puts everything back if something fails.

4. On the MPC, add the plugin **MPC Remap Control** (developer **ABRACADABJA**, under External Plugins) to a plugin track. It makes no sound. The language switch is on the **OPTIONS** page.

After a reboot, the module is loaded again only if the [MPC Add-Ins patch (Addin Restore)](https://github.com/open-mpc/mpc-vst-plugins/tree/main/tools/mpc_patch/addin_restore) is installed.

To remove everything:

```sh
ssh root@MPC_ADDRESS 'sh /data/mpc-addins/boutons-pistes/retirer.sh'
```

## How it works

1. `boutons4.c` builds `boutons_pistes.so`, loaded into MPC with `LD_PRELOAD`. It reads the private button port, recognises gestures and hides remapped presses from MPC by setting their velocity to 0.
2. Each action goes to a controller script, `boutonsPistes.lua`, through a virtual MIDI port (channel 16: CC 111 high bits, CC 110 number, CC 112 macro length, CC 113 language, CC 119 heartbeat). Without the script, buttons keep their native function (a remapped Locate stays silent).
3. The plugin (`plugin/`) only edits the settings, through `bp_ctl()` exported by the module. They are saved in `/data/mpc-addins/boutons-pistes/boutons.conf`.

`spec.py` is the single list of buttons, functions and questions. It generates `table.h`, and `skin.py` draws the screens from it. Code comments are in French.

## Build and test

```sh
git clone https://github.com/inmusic-software/mpc-plugin-builder-sdk sdk
MPC_SDK=$PWD/sdk sh build.sh              # MPC Live III; needs python3 + Pillow and aarch64-linux-gnu-gcc
MPC_SDK=$PWD/sdk sh build_force.sh        # Akai Force, from the same sources
lua5.4 test/t3.lua; lua5.4 test/t12.lua; lua5.4 test/langue.lua   # script, against a simulated MPC
bash test/run.sh; bash test/simu_force.sh # installers, in a simulated system (needs busybox)
OPEN_MPC=<checkout of open-mpc/mpc-vst-plugins> sh catalog/build.sh 1.0.0   # packages in the Open MPC catalog format (not published yet)
```

`test/t3.c`, `test/fake.c` and `test/host.cpp` test the module and the plugin under qemu-aarch64.

## Credits

- Approach inspired by [akai_standalone_remap](https://github.com/mmiroshnikov/akai_standalone_remap) (MIT) and [mpc-addin-remote](https://github.com/sd88me/mpc-addin-remote) (MIT).
- Built with inMusic's [MPC Plugin SDK](https://github.com/inmusic-software/mpc-plugin-builder-sdk) (MIT).
- Notes from the [Open MPC](https://github.com/open-mpc) projects helped a lot.
- Designed and tested by ABRACADABJA (benja0496-cmd); code written with Claude.

## En français

**Étendez votre workflow. Faites répondre votre MPC à vos doigts. Facilitez la mémoire musculaire.**

On répète tous les mêmes gestes cent fois par jour. MPC Remap Control les place sous le bouton que *vous* choisissez : touchez **APPRENDRE**, appuyez sur un vrai bouton de la MPC Live III, choisissez ce qu'il doit faire. Le même geste, au même endroit, à chaque fois, jusqu'à ce que vos mains connaissent le chemin sans regarder.

- **36 boutons, 4 gestes chacun :** appui, double appui, appui long, Shift + bouton.
- **Aller droit au but :** une piste, son plugin, un effet, une page du mixeur, un Submix, un Return, une sortie.
- **Se déplacer :** pistes, pas et matrice de clips, par 1, 4, 8 (et 16 pour les pistes et les pas).
- **Boutons Step (nouveau en 1.3) :** passer les 16 boutons en Track Arm, Track Select, Track Mute, Clip Launch… d'un seul appui.
- **Track Select (nouveau en 1.3) :** ouvrir l'écran sur la banque A, B, C ou D.
- **Akai Force :** même plugin avec ses 39 boutons, sans « Boutons Step » ni « Track Select ».
- **8 macros** de 4 étapes : un seul bouton, plusieurs actions.
- **Français ou anglais**, au choix dans la page OPTIONS. Après une première installation, l'écran est en anglais.

Pour la MPC Live III et l'Akai Force sous MPC OS 3.11 uniquement, essayé sur peu de machines pour l'instant : à utiliser à vos risques, après avoir enregistré votre projet. Télécharger la version 1.5 : [MPC Live III](https://github.com/benja0496-cmd/mpc-remap-control/raw/main/download/mpc_remap_control_v1.5.tar.gz) ou [Akai Force](https://github.com/benja0496-cmd/mpc-remap-control/raw/main/download/mpc_remap_control_force_v1.5.tar.gz). L'installation est décrite plus haut, dans *Install*.
