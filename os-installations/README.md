This folder stores my OS configurations for my computers.

The **Alienware-Arch** is my main computer, therefore it'll be the most detailed.
It also contains a dedicated installation guide at [my personal ArchWiki page](https://wiki.archlinux.org/title/User:0xMrRobot).

**Common** holds what is the same on every system (shell, desktop, login screen, network, sound...), so I get the same experience on all of them.
Each system's folder only holds what depends on its hardware, plus its keyboard: install **Common** first, then the system's folder on top of it.

## Installing the files
The files are installed in two different ways, because root must never read
files that the user can edit.

**Home (`home/youruser`): symlinks with [GNU Stow](https://www.gnu.org/software/stow/manual/stow.html)**,
so changes in the repository apply at once. `--no-folding` links each file
instead of whole folders, so **Common** and the system's folder can fill the
same folders. Move existing files out of the way first: Stow doesn't replace
real files.
```sh
pacman -S --needed stow; cd os-installations; stow --no-folding -d Common/home -t ~ youruser; stow --no-folding -d Alienware-Arch/home -t ~ youruser
```
Apps that save their settings from a GUI may replace a link with a regular
file, and the repository stops controlling it. This lists such files:
`find ~/.config ~/.ssh -type f -newer .git/HEAD` (from the repository root).
To remove the links, run the same `stow` commands with `-D`.

**System (`boot/`, `etc/`, `usr/`, `var/`): copies with
[`deploy-system.sh`](deploy-system.sh)**. It shows the diff of every file that
changed and asks before installing it; files in the system's folder win over
the ones in **Common**. Existing files keep their owner and mode, new ones get
0644 (0755 if executable, 0440 in `sudoers.d`, checked with `visudo`).
```sh
sudo ./deploy-system.sh Alienware-Arch
```

Other setups will "only" have their custom configuration files, unless specified otherwise in their respective folder.

Here are some places where I got inspiration from:

## `.bashrc` configuration 
1. https://github.com/ChrisTitusTech/mybash 
2. https://gist.github.com/anonymous/a9055e30f97bd19645c2 
3. https://mywiki.wooledge.org/glob

## sh script syntax 
1. https://www.etalabs.net/sh_tricks.html