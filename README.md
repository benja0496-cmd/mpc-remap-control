# MPC Remap Control

**Extend your workflow. Make your MPC answer to your fingers. Build muscle memory.**

Every producer has a gesture they repeat a hundred times a day. MPC Remap Control lets you put it under the button *you* choose: press **LEARN**, hit a real button on your MPC Live III or Akai Force, pick what it should do. One press, one place, every time, until your hands know the way without looking. No computer, no text file to edit, everything happens on the MPC's own screen.

**⬇ Download:** [MPC Live III, version 1.6](https://github.com/benja0496-cmd/mpc-remap-control/raw/main/download/MPC-Remap-Control-Live-III-1.6.zip) · [Akai Force, version 1.8.1](https://github.com/benja0496-cmd/mpc-remap-control/raw/main/download/MPC-Remap-Control-Force-1.8.1.zip) · [MPC Live, Live II, One, One+, X, X SE: test version 1.8.2](https://github.com/benja0496-cmd/mpc-remap-control/raw/main/download/MPC-Remap-Control-Gen1-1.8.2.zip) · [MPC XL: test version 1.8.2](https://github.com/benja0496-cmd/mpc-remap-control/raw/main/download/MPC-Remap-Control-XL-1.8.2.zip). All ready to copy, for MPC OS 3.11 ([install steps](#install)).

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

Same plugin, with the Force's own 39 buttons: Navigate, Matrix, Clip, Mixer, Master, Step Seq, Launch, the arrows, the 8 scene buttons and more. They all keep their original function until you change them. Three functions are missing because the Force does not have the matching hardware: **Step** (Prev / Next), **Step buttons** and **Track Select** (bank A to D). Play, Stop, Rec, Menu, Shift, the Track Select and Track Assign buttons and the Q-Links are never remapped.

| Force buttons | Navigation |
| --- | --- |
| ![Force button list](images/force_buttons.png) | ![Force navigation list](images/force_navigation.png) |

### On the first-generation MPCs (test version)

For the MPC Live, Live II, One, One+, X and X SE. 42 buttons; one that your model does not have simply does nothing. **Step** (Prev / Next), **Step buttons** and **Track Select** are missing here too. The MPC Key 61, Key 37, One G2 and Key 37 G2 number their buttons differently and are not supported yet.

![Button list of the first-generation version](images/gen1_buttons.png)

### On the MPC XL (test version)

The XL's own 42 buttons, Mix Tracks, Mix Outputs, Mix Returns, Mix Submixes, Track FX and Matrix included, with every function of the Live III version. They all keep their original function until you change them. The XL has no function keys, so the mixer pages are opened by a tap on the screen: please check these first.

![Button list of the MPC XL version](images/xl_buttons.png)

## Status

Each package checks the machine and does nothing on another one.

- **MPC Live III:** version 1.6, the ready-to-copy package included, is confirmed working by its author; version 1.3 is also reported working on a second MPC Live III. More reports are welcome: open an [issue](../../issues).
- **Akai Force:** version 1.8.1, ready-to-copy package, is confirmed working by its author on a Force with MPC OS 3.11, next to the Open MPC Plugin Manager. Changing windows is a little slower than on the Live III. Its installer has only passed the simulations.
- **MPC Live, Live II, One, One+, X, X SE:** **never run on a real device so far.** It passed the simulations and starts the same way as the Force version. Testers wanted: please open an [issue](../../issues) with your model, your MPC OS version and what the plugin or the installer says.
- **MPC XL:** **never run on a real device so far**, simulations only. Testers wanted too.
- Opening an insert effect has no script function, so the script taps the screen. It checks the track with the MPC before touching the slot. An MPC OS update that moves the mixer could break this part.

**Use it at your own risk.** It loads a library into the MPC program and needs root access. It is not made or supported by Akai / inMusic. Save your project first: the installer restarts the MPC program.

## Install

1. On the MPC, in *Preferences > Enhancements*, turn on **Enable Enhancements**, **External Plugin Support**, **Unverified Controller Scripts** and **Developer Mode** (SSH).
2. **MPC Live III only:** install [Addin Restore](https://github.com/open-mpc/mpc-vst-plugins/tree/main/tools/mpc_patch/addin_restore) once. It loads the module each time the MPC starts. The other packages already contain a copy of it.

### MPC Live III: ready to copy

> **A restart is needed after you open the plugin for the first time.** Until then, the buttons do not change. Open the plugin once, save your project, switch the MPC off, then on.

1. Download [`MPC-Remap-Control-Live-III-1.6.zip`](https://github.com/benja0496-cmd/mpc-remap-control/raw/main/download/MPC-Remap-Control-Live-III-1.6.zip) and unzip it.
2. Copy the folder that is inside `portable` into `VST2 Plugins` on your MPC, with an SFTP program or with these two lines (your MPC's address instead of `MPC_ADDRESS`):

```sh
scp -r MPC-Remap-Control-Live-III-1.6/portable root@MPC_ADDRESS:/tmp/
ssh root@MPC_ADDRESS "rm -rf '/nvme/VST2 Plugins/ABRACADABJA - VST - MPC Remap Control'; cp -r /tmp/portable/* '/nvme/VST2 Plugins/'"
```

3. Add the plugin **MPC Remap Control** (developer **ABRACADABJA**, under External Plugins) to a plugin track and wait a few seconds. It puts its module in `/data/mpc-addins/boutons-pistes` and says "Restart the MPC".
4. Save your project, switch the MPC off, then on. It restarts its program once by itself. The plugin then says "Active".

To update, do the same steps. Your settings are kept.

### MPC Live III: with the installer

No reboot, and it puts everything back by itself if something fails. Download [`mpc_remap_control_v1.6.tar.gz`](https://github.com/benja0496-cmd/mpc-remap-control/raw/main/download/mpc_remap_control_v1.6.tar.gz), then:

```sh
scp mpc_remap_control_v1.6.tar.gz root@MPC_ADDRESS:/tmp/
ssh root@MPC_ADDRESS 'cd /tmp && tar xzf mpc_remap_control_v1.6.tar.gz && sh mpc_remap_control_v1.6/installer.sh'
```

### Akai Force, first-generation MPCs and MPC XL: ready to copy

Force: [`MPC-Remap-Control-Force-1.8.1.zip`](https://github.com/benja0496-cmd/mpc-remap-control/raw/main/download/MPC-Remap-Control-Force-1.8.1.zip). MPC Live, Live II, One, One+, X, X SE (test version): [`MPC-Remap-Control-Gen1-1.8.2.zip`](https://github.com/benja0496-cmd/mpc-remap-control/raw/main/download/MPC-Remap-Control-Gen1-1.8.2.zip). MPC XL (test version): [`MPC-Remap-Control-XL-1.8.2.zip`](https://github.com/benja0496-cmd/mpc-remap-control/raw/main/download/MPC-Remap-Control-XL-1.8.2.zip).

1. MockbaMod must not be running: take its SD card out and restart first.
2. Unzip, then copy the folder that is inside `portable` into your `VST2 Plugins` folder. It can be on the internal storage (`/sdcard`) or on your own drive (`/media/...`); on an MPC XL the internal drive is probably `/nvme` or `/storage`. With an SFTP program, or for the internal storage:

```sh
scp -r MPC-Remap-Control-Force-1.8.1/portable root@ADDRESS:/tmp/
ssh root@ADDRESS 'cd /sdcard/VST2*/ && rm -rf ABRACADABJA*Remap* && cp -r /tmp/portable/ABRACADABJA* .'
```

3. Add the plugin **MPC Remap Control** to a plugin track and wait ten seconds. It says "Restart the MPC".
4. Save your project, switch the device off, then on. It restarts its program once by itself. The plugin then says "Active".

To update, copy the new folder, switch off and on, open the plugin once, then switch off and on again. Your settings are kept. If the MPC program stops three times in a row just after starting, the module pauses itself so that the device stays usable.

### Akai Force, first-generation MPCs and MPC XL: with the installer

It puts everything back by itself if the MPC program does not start correctly, so it is the safer choice for a first test on a model nobody has tried. Download [Force](https://github.com/benja0496-cmd/mpc-remap-control/raw/main/download/mpc_remap_control_force_v1.8.1.tar.gz), [first generation](https://github.com/benja0496-cmd/mpc-remap-control/raw/main/download/mpc_remap_control_gen1_v1.8.2.tar.gz) or [MPC XL](https://github.com/benja0496-cmd/mpc-remap-control/raw/main/download/mpc_remap_control_xl_v1.8.2.tar.gz), then, with the name of your file:

```sh
scp mpc_remap_control_gen1_v1.8.2.tar.gz root@ADDRESS:/tmp/
ssh root@ADDRESS 'cd /tmp && tar xzf mpc_remap_control_gen1_v1.8.2.tar.gz && sh mpc_remap_control_gen1_v1.8.2/installer.sh'
```

MPC OS 3.10.1 is the minimum, 3.11 is recommended.

### Good to know

The installers keep other preloaded modules, watch the MPC program for 40 seconds and put everything back if something fails. The plugin makes no sound. The language switch is on its **OPTIONS** page.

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
MPC_SDK=$PWD/sdk sh build_model.sh force  # Akai Force, from the same sources (the published 1.8.1 is the previous build)
MPC_SDK=$PWD/sdk sh build_model.sh gen1   # MPC Live, Live II, One, X
MPC_SDK=$PWD/sdk sh build_model.sh xl     # MPC XL
lua5.4 test/t3.lua; lua5.4 test/t12.lua; lua5.4 test/langue.lua   # script, against a simulated MPC
bash test/run.sh; bash test/simu_model.sh gen1 # installers, in a simulated system (needs busybox)
bash test/copie.sh gen1                   # ready-to-copy package, in a simulated system (needs root and qemu)
OPEN_MPC=<checkout of open-mpc/mpc-vst-plugins> sh catalog/build.sh 1.0.0   # packages in the Open MPC catalog format (not published yet)
```

`test/t3.c`, `test/fake.c` and `test/host.cpp` test the module and the plugin under qemu-aarch64.

## Credits

- Approach inspired by [akai_standalone_remap](https://github.com/mmiroshnikov/akai_standalone_remap) (MIT) and [mpc-addin-remote](https://github.com/sd88me/mpc-addin-remote) (MIT).
- The Force, first-generation and XL packages contain a modified copy of [Addin Restore](https://github.com/open-mpc/mpc-vst-plugins/tree/main/tools/mpc_patch/addin_restore) by sd88me (MIT), see `restore/`.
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
- **Akai Force :** même plugin avec ses 39 boutons, sans « Step », « Boutons Step » ni « Track Select ».
- **MPC Live, Live II, One, One+, X, X SE :** [version de test 1.8.2](https://github.com/benja0496-cmd/mpc-remap-control/raw/main/download/MPC-Remap-Control-Gen1-1.8.2.zip), jamais essayée sur une vraie machine pour l'instant. Vos retours sont les bienvenus.
- **MPC XL :** [version de test 1.8.2](https://github.com/benja0496-cmd/mpc-remap-control/raw/main/download/MPC-Remap-Control-XL-1.8.2.zip), avec ses propres boutons. Jamais essayée sur une vraie machine non plus.
- **8 macros** de 4 étapes : un seul bouton, plusieurs actions.
- **Français ou anglais**, au choix dans la page OPTIONS. Après une première installation, l'écran est en anglais.

Pour MPC OS 3.11, essayé sur peu de machines pour l'instant : à utiliser à vos risques, après avoir enregistré votre projet. Télécharger : [MPC Live III, version 1.6](https://github.com/benja0496-cmd/mpc-remap-control/raw/main/download/MPC-Remap-Control-Live-III-1.6.zip) ou [Akai Force, version 1.8.1](https://github.com/benja0496-cmd/mpc-remap-control/raw/main/download/MPC-Remap-Control-Force-1.8.1.zip), prêtes à copier. **Après la première ouverture du plugin, il faut éteindre puis rallumer la machine** : les boutons ne changent pas avant. L'installation est décrite plus haut, dans *Install*.
