#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'HELP'
Bash IP Sweeper: discover hosts responding to ICMP echo on an authorized network.
Usage: ./ip_sweeper.sh -n CIDR [-j JOBS] [-w SECONDS] [-o FILE]
  -n CIDR       IPv4 subnet (e.g. 192.168.56.0/24), required
  -j JOBS       Concurrent pings, 1-256 (default: 32)
  -w SECONDS    Timeout per ping, 1-10 (default: 1)
  -o FILE       Optional output file for responding IP addresses
  -h            Show help
Example: ./ip_sweeper.sh -n 192.168.56.0/24 -j 32 -o live_hosts.txt
HELP
}
error() { printf 'Error: %s\n' "$*" >&2; exit 1; }
network=''; jobs=32; timeout=1; outfile=''
while getopts ':n:j:w:o:h' opt; do
  case "$opt" in
    n) network=$OPTARG;; j) jobs=$OPTARG;; w) timeout=$OPTARG;; o) outfile=$OPTARG;;
    h) usage; exit 0;; :) error "Option -$OPTARG needs a value";;
    *) error "Unknown option -$OPTARG";;
  esac
done
shift $((OPTIND-1))
(( $# == 0 )) || error 'Unexpected positional arguments'
[[ -n $network ]] || { usage >&2; error 'Provide -n CIDR'; }
[[ $jobs =~ ^[0-9]+$ ]] && (( jobs >= 1 && jobs <= 256 )) || error 'Jobs must be 1-256'
[[ $timeout =~ ^[0-9]+$ ]] && (( timeout >= 1 && timeout <= 10 )) || error 'Timeout must be 1-10 seconds'
command -v ping >/dev/null || error 'ping not installed (install iputils-ping)'
[[ $network == */* ]] || error 'CIDR must contain /prefix'
ip=${network%/*}; prefix=${network#*/}
[[ $prefix =~ ^[0-9]+$ ]] && (( prefix >= 16 && prefix <= 32 )) || error 'Prefix must be /16 through /32 (safety limit)'
IFS=. read -r -a octets <<< "$ip"
(( ${#octets[@]} == 4 )) || error 'Invalid IPv4 address'
value=0
for octet in "${octets[@]}"; do
  [[ $octet =~ ^(0|[1-9][0-9]{0,2})$ ]] || error 'Invalid IPv4 octet'
  (( 10#$octet <= 255 )) || error 'IPv4 octet exceeds 255'
  value=$(( (value << 8) | 10#$octet ))
done
mask=$(( (0xFFFFFFFF << (32-prefix)) & 0xFFFFFFFF ))
base=$((value & mask))
size=$((1 << (32-prefix)))
# /31 and /32 have no traditional network/broadcast exclusions.
start=$base; end=$((base+size-1))
if (( prefix <= 30 )); then start=$((start+1)); end=$((end-1)); fi
count=$((end-start+1))
[[ -z $outfile || $outfile != -* ]] || error 'Output path cannot begin with -'
if [[ -n $outfile ]]; then
  [[ ! -d $outfile ]] || error 'Output path is a directory'
  : > "$outfile" || error 'Cannot write output file'
fi
tmpdir=$(mktemp -d)
cleanup() { rm -rf -- "$tmpdir"; }
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
ip_of() { local n=$1; printf '%d.%d.%d.%d' "$(( (n>>24)&255 ))" "$(( (n>>16)&255 ))" "$(( (n>>8)&255 ))" "$((n&255))"; }
probe() {
  local addr=$1
  if ping -n -c 1 -W "$timeout" "$addr" >/dev/null 2>&1; then
    printf '%s\n' "$addr" > "$tmpdir/$addr"
    printf '[+] UP  %s\n' "$addr"
  fi
}
printf '[*] Scanning %s (%d candidate hosts) with %d workers\n' "$network" "$count" "$jobs"
active=0
for ((n=start;n<=end;n++)); do
  probe "$(ip_of "$n")" &
  active=$((active+1))
  if ((active >= jobs)); then
    wait -n || true
    active=$((active-1))
  fi
done
wait || true
# Sort IP addresses numerically, regardless of completion order.
if compgen -G "$tmpdir/*" >/dev/null; then
  cat "$tmpdir"/* | sort -t . -k1,1n -k2,2n -k3,3n -k4,4n > "$tmpdir/results"
else
  : > "$tmpdir/results"
fi
found=$(wc -l < "$tmpdir/results")
printf '[*] Finished: %d/%d hosts responded to ICMP\n' "$found" "$count"
if [[ -n $outfile ]]; then
  cat "$tmpdir/results" > "$outfile"
  printf '[*] Results saved to %s\n' "$outfile"
fi
