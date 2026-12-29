# Bash IP Sweeper

A lightweight Bash tool for discovering IPv4 hosts that respond to ICMP echo requests. Built as a cybersecurity learning and portfolio project.

## Features
- IPv4 CIDR subnet scanning (`/16` through `/32`)
- Concurrent ICMP probes with configurable worker count
- Configurable ping timeout
- Optional sorted list of responding IP addresses
- Input validation and scan summary

## Requirements
See [REQUIREMENTS.md](REQUIREMENTS.md). No Python or third-party Bash packages are needed.

## Installation
```bash
sudo apt update
sudo apt install bash iputils-ping coreutils

git clone https://github.com/YOUR_USERNAME/ip-sweeper.git
cd ip-sweeper
chmod +x ip_sweeper.sh
```
Replace the example clone URL with your repository URL after publishing. Alternatively, download the project ZIP.

## Usage
```bash
./ip_sweeper.sh -h
./ip_sweeper.sh -n 192.168.56.0/24
./ip_sweeper.sh -n 192.168.56.0/24 -j 50 -w 2 -o live_hosts.txt
./ip_sweeper.sh -n 127.0.0.1/32
```

| Flag | Meaning | Default |
|---|---|---|
| `-n` | Required IPv4 CIDR network | None |
| `-j` | Concurrent probes (1-256) | 32 |
| `-w` | Timeout in seconds (1-10) | 1 |
| `-o` | Write responding IPs to a file | Not saved |
| `-h` | Show help | |

## How it works
The script validates the subnet, computes its IPv4 address range, launches concurrent `ping` probes, and reports addresses that respond. For `/30` and larger networks it excludes the network and broadcast addresses; `/31` and `/32` are handled specially.

## Limitations
- ICMP-only discovery: a silent host may still be online if echo replies are blocked.
- IPv4 only; CIDR ranges larger than `/16` are rejected to avoid accidental broad scans.
- Results can vary with packet loss, firewalls, rate limiting, and network conditions.
- Concurrent console output order may vary; saved results are sorted.

## Responsible use
Scan only networks you own or are explicitly authorized to assess. For practice, use a host-only VM network or your own lab.

## License
MIT. See [LICENSE](LICENSE).
