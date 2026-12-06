## ⚙️ Dotfiles
[![CI](https://git.meticae.com/Exocen/dotfiles/actions/workflows/ci.yml/badge.svg?branch=Strix)](https://git.meticae.com/Exocen/dotfiles/actions?workflow=ci.yml)

My configuration files, samples, and helpers

| Folder | Content |
| --- | --- |
| `install.sh` | Installation script (below) |
| `user_conf/` | zsh, vim, and the Arch desktop: sway, waybar, dunst, systemd user units |
| `docker_conf/` | Self-hosted services with docker compose (below) |
| `samples/` | Reference snippets: iptables, sshfs, static IP, systemd units |

### 🪄 Automatic installation script

#### Run *install.sh* to
1. Install vim git htop iftop iotop tree zsh make wget curl sudo rsync p7zip
2. Set zsh config (oh-my-zsh) and make zsh the user's shell
3. Set vim config
4. (Optional, Arch and derivatives, non-root user) install my full dev environment:
   packages from `arch-package-list`, `user_conf/home_conf` linked in `~/.config`, systemd user units

Existing `~/.zshrc`, `~/.vimrc` and `~/.config/<app>` are replaced by links to this repo.

#### Usage
```
install.sh [OPTION]

    Options:
    -d     Use debug mode
    -l     Set log path (default: in a new /tmp/install-dir.XXXXXX)
    -n     Skip all user interactions.  Implied 'No' to all actions. Ignore -y.
    -y     Skip all user interactions.  Implied 'Yes' to all actions.
    -h     Display this help and exit
```
Exit code 1 if any step failed, details in the log file.

#### Sample
![script_execution_sample](samples/sample.png)

#### Tested on
On each push, the [CI](https://git.meticae.com/Exocen/dotfiles/actions?workflow=ci.yml) (badge above)
runs `install.sh -n` in a fresh container of each distribution, one job each
(`install.sh on <image>`), with `docker_conf/install_test/docker-run.sh <image>`:

| Distribution | CI job |
| --- | --- |
| Alpine | `install.sh on alpine` |
| Arch (wm conf 🐮 available) | `install.sh on archlinux`, dev env: `install.sh Arch dev env` (`-y`) |
| Debian | `install.sh on debian` |
| Fedora | `install.sh on fedora` |
| Opensuse tumbleweed | `install.sh on opensuse/tumbleweed` |
| Almalinux | `install.sh on almalinux` |
| Ubuntu | `install.sh on ubuntu` |

Images are the distributions' `latest` tags: the green badge means it works on their current release.

Distributions are detected from `/etc/os-release` (`ID`, then `ID_LIKE`): derivatives such as
Linux Mint, Pop!_OS, Manjaro or EndeavourOS use their parent's package manager.

### 🐳 docker_conf

All services are defined in `docker_conf/compose.yaml`. `docker_conf/tools/manager/docker-manager`
(run as root by systemd) starts the ones selected by a conf file, runs each service's
`<service>/pre-start.sh` and `post-start.sh` hooks, then watches the containers: a failing one is
recreated and reported by mail (msmtp).

```
docker-manager start|restart|update conf_file | stop
```