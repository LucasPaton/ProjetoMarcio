#!/usr/bin/env bash
# Teste de fumaça do lab: roda depois do deploy.
# Escreve out/results.tsv (id, PASS/FAIL, descrição), out/metrics.tsv (métrica, valor) e out/*.txt.
# Uso: bash tests/smoke.sh   (precisa de acesso ao docker)
set -u
P=clab-lab-containerlab-redes
D="docker"; [ -w /var/run/docker.sock ] || D="sudo docker"
cd "$(dirname "$0")/.." && mkdir -p out && : > out/results.tsv && : > out/metrics.tsv

x() { local n=$1; shift; $D exec "$P-$n" "$@"; }
check() { local id=$1 desc=$2; shift 2
  if "$@" >/dev/null 2>&1; then s=PASS; else s=FAIL; fi
  printf '%s\t%s\t%s\n' "$id" "$s" "$desc" | tee -a out/results.tsv; }
metric() { printf '%s\t%s\n' "$1" "$2" | tee -a out/metrics.tsv; }
fails() { bash -c "! $D exec $P-client ping -c 2 -W 1 $1"; }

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
mask() { x r1 ip addr del "10.0.2.1/$1" dev eth2 && x r1 ip addr add "10.0.2.1/$2" dev eth2; }

restore() {
  x r1 ip link set eth2 up
  nat -D
  x r1 ip addr show eth2 | grep -q '10.0.2.1/30' && mask 30 24
} >/dev/null 2>&1
trap restore EXIT

# 1. Conectividade e roteamento
check ping-gw "client alcança o gateway r1 (10.0.1.1)" x client ping -c 2 -W 1 10.0.1.1
check ping-server "client alcança o server pela rota (10.0.2.10)" x client ping -c 2 -W 1 10.0.2.10
x client traceroute -n -w 1 10.0.2.10 > out/traceroute.txt 2>&1
check traceroute "traceroute passa pelo r1 (salto 1 = 10.0.1.1, salto 2 = 10.0.2.10)" \
  bash -c "grep -Eq '^ *1 +10\.0\.1\.1 ' out/traceroute.txt && grep -Eq '^ *2 +10\.0\.2\.10 ' out/traceroute.txt"
metric saltos "$(grep -Ec '^ *[0-9]+ ' out/traceroute.txt)"
x client curl -s -m 5 http://10.0.2.10 > out/curl.txt 2>&1
check http "HTTP no server responde através do roteador (nginx)" grep -qi nginx out/curl.txt

# 2. Desempenho: latência client -> server e banda client -> r1 (o server não tem iperf3)
x client ping -c 10 -i 0.2 -W 1 10.0.2.10 > out/ping.txt 2>&1
metric latencia_ms "$(sed -nE 's#.*= [0-9.]+/([0-9.]+)/.*#\1#p' out/ping.txt)"
metric perda_pct "$(sed -nE 's#.* ([0-9.]+)% packet loss.*#\1#p' out/ping.txt)"
$D exec -d "$P-r1" iperf3 -s -1 >/dev/null; sleep 1
x client iperf3 -c 10.0.1.1 -t 3 -f m > out/iperf3.txt 2>&1
mbps=$(awk '/receiver/ {for (i=1;i<=NF;i++) if ($i=="Mbits/sec") print $(i-1)}' out/iperf3.txt)
metric banda_mbps "${mbps:-}"
check iperf3 "iperf3 TCP client -> r1 mede banda (Mbit/s)" test -n "$mbps"

# 3. NAT: origem vista na eth2 do r1, sem e com MASQUERADE
capture out/tcpdump-sem-nat.txt
check nat-off-src "sem NAT, na eth2 do r1 (rumo ao server), a origem é 10.0.1.10" grep -q '10.0.1.10 >' out/tcpdump-sem-nat.txt
nat -A
capture out/tcpdump-com-nat.txt
nat -D
check nat-on-src "com NAT, na eth2 do r1 (rumo ao server), a origem é 10.0.2.1 (NAT)" grep -q '10.0.2.1 >' out/tcpdump-com-nat.txt

# 4. Falhas: link down e máscara errada, cada uma seguida da recuperação
x r1 ip link set eth2 down
check link-down "com eth2 do r1 derrubada, o ping ao server falha" fails 10.0.2.10
x r1 ip link set eth2 up; sleep 2
check link-up "com eth2 restaurada, o ping ao server volta" x client ping -c 2 -W 1 10.0.2.10

mask 24 30
x r1 ip route get 10.0.2.10 > out/rota-mascara-errada.txt 2>&1
check mask-wrong "com máscara /30 na eth2 do r1, o server sai da rede conectada e o ping falha" fails 10.0.2.10
mask 30 24; sleep 1
check mask-fixed "com a máscara /24 de volta, o ping ao server volta" x client ping -c 2 -W 1 10.0.2.10

! grep -q FAIL out/results.tsv
