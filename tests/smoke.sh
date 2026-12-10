#!/usr/bin/env bash
# Teste de fumaça do lab: roda depois do deploy. Escreve out/results.tsv e out/*.txt.
# Uso: bash tests/smoke.sh   (precisa de acesso ao docker)
set -u
P=clab-lab-containerlab-redes
D="docker"; [ -w /var/run/docker.sock ] || D="sudo docker"
cd "$(dirname "$0")/.." && mkdir -p out && : > out/results.tsv

x() { local n=$1; shift; $D exec "$P-$n" "$@"; }
check() { local id=$1 desc=$2; shift 2
  if "$@" >/dev/null 2>&1; then s=PASS; else s=FAIL; fi
  printf '%s\t%s\t%s\n' "$id" "$s" "$desc" | tee -a out/results.tsv; }

# captura 2 pacotes ICMP em r1/eth2 enquanto o client pinga o server; copia para $1
capture() {
  x r1 rm -f /tmp/cap.txt
  $D exec -d "$P-r1" sh -c 'tcpdump -l -i eth2 -c 2 -n icmp > /tmp/cap.txt 2>&1'
  sleep 2
  x client ping -c 2 -W 1 10.0.2.10 >/dev/null 2>&1
  sleep 2
  x r1 cat /tmp/cap.txt > "$1"
}
nat() { x r1 iptables -t nat "$1" POSTROUTING -o eth2 -j MASQUERADE; }

trap 'x r1 ip link set eth2 up >/dev/null 2>&1; nat -D >/dev/null 2>&1' EXIT

check ping-gw "client alcança o gateway r1 (10.0.1.1)" x client ping -c 2 -W 1 10.0.1.1
check ping-server "client alcança o server pela rota (10.0.2.10)" x client ping -c 2 -W 1 10.0.2.10
x client traceroute -n -w 1 10.0.2.10 > out/traceroute.txt 2>&1
x client curl -s -m 5 http://10.0.2.10 > out/curl.txt 2>&1
check http "HTTP no server responde (nginx)" grep -qi nginx out/curl.txt

capture out/tcpdump-sem-nat.txt
check nat-off-src "sem NAT, na eth2 do r1 (rumo ao server), a origem é 10.0.1.10" grep -q '10.0.1.10 >' out/tcpdump-sem-nat.txt
nat -A
capture out/tcpdump-com-nat.txt
nat -D
check nat-on-src "com NAT, na eth2 do r1 (rumo ao server), a origem é 10.0.2.1 (NAT)" grep -q '10.0.2.1 >' out/tcpdump-com-nat.txt

x r1 ip link set eth2 down
check link-down "com eth2 do r1 derrubada, o ping ao server falha" \
  bash -c "! $D exec $P-client ping -c 2 -W 1 10.0.2.10"
x r1 ip link set eth2 up; sleep 2
check link-up "com eth2 restaurada, o ping ao server volta" x client ping -c 2 -W 1 10.0.2.10

! grep -q FAIL out/results.tsv
