# Requirements

## Operating system
Linux (tested syntax targets Kali Linux / Debian-based distributions).

## Required tools
- Bash **5.0+** (`wait -n` is used)
- `ping` from **iputils-ping**
- GNU coreutils (`mktemp`, `sort`, `cat`, `wc`, `rm`)
- `compgen` (Bash builtin)

Install on Kali/Debian:
```bash
sudo apt update
sudo apt install bash iputils-ping coreutils
```

Check:
```bash
bash --version
command -v ping
```

No Python packages or `requirements.txt` are needed because this is a Bash project.
