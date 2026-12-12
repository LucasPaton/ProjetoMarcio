# Referência rápida: comandos principais

## Deploy / Destruir

```bash
# Subir o lab
sudo containerlab deploy -t topologia.yml --reconfigure

# Destruir o lab
sudo containerlab destroy -t topologia.yml

# Ver containers rodando
docker ps --filter "name=clab-lab-containerlab-redes"

# Rodar os testes automatizados (11 checks)
bash tests/smoke.sh
```

## Acessar Nós

```bash
docker exec -it clab-lab-containerlab-redes-client bash
docker exec -it clab-lab-containerlab-redes-r1 bash
docker exec -it clab-lab-containerlab-redes-server sh   # nginx:alpine: só busybox
```

## Rede

```bash
# Ver IPs
docker exec clab-lab-containerlab-redes-r1 ip addr show

# Ver MACs
docker exec clab-lab-containerlab-redes-client ip link show eth1

# Ping (client -> gateway e client -> server)
docker exec clab-lab-containerlab-redes-client ping -c 4 10.0.1.1
docker exec clab-lab-containerlab-redes-client ping -c 4 10.0.2.10

# HTTP no server
docker exec clab-lab-containerlab-redes-client curl -s http://10.0.2.10

# Tabela ARP
docker exec clab-lab-containerlab-redes-client arp -n
```

## Roteamento

```bash
# Encaminhamento ligado no r1 (esperado: 1)
docker exec clab-lab-containerlab-redes-r1 sysctl net.ipv4.ip_forward

# Tabelas de rotas
docker exec clab-lab-containerlab-redes-client ip route
docker exec clab-lab-containerlab-redes-r1 ip route
docker exec clab-lab-containerlab-redes-server ip route

# Caminho até o server (hops: 10.0.1.1 e 10.0.2.10)
docker exec clab-lab-containerlab-redes-client traceroute -n 10.0.2.10
```

## NAT (no r1)

```bash
# Ligar NAT (MASQUERADE na saída eth2)
docker exec clab-lab-containerlab-redes-r1 iptables -t nat -A POSTROUTING -o eth2 -j MASQUERADE

# Ver regras de NAT
docker exec clab-lab-containerlab-redes-r1 iptables -t nat -L POSTROUTING -n -v

# Desligar NAT
docker exec clab-lab-containerlab-redes-r1 iptables -t nat -D POSTROUTING -o eth2 -j MASQUERADE

# Tabela de conexões rastreadas (se disponível)
docker exec clab-lab-containerlab-redes-r1 conntrack -L
```

## tcpdump (no r1; o server não tem tcpdump)

```bash
# Lado do cliente (eth1) e lado do server (eth2)
docker exec clab-lab-containerlab-redes-r1 tcpdump -i eth1 -n
docker exec clab-lab-containerlab-redes-r1 tcpdump -i eth2 -n

# Com MACs (camada 2)
docker exec clab-lab-containerlab-redes-r1 tcpdump -i eth2 -n -e

# Verbose (TTL, checksum)
docker exec clab-lab-containerlab-redes-r1 tcpdump -i eth2 -n -vvv icmp

# Salvar em .pcap
docker exec clab-lab-containerlab-redes-r1 tcpdump -i eth2 -n -w /tmp/captura.pcap

# Ler .pcap
docker exec clab-lab-containerlab-redes-r1 tcpdump -r /tmp/captura.pcap -n -v

# Copiar .pcap para o host
docker cp clab-lab-containerlab-redes-r1:/tmp/captura.pcap ./captura.pcap
```

## iperf3 (client <-> r1)

```bash
# Servidor (r1)
docker exec clab-lab-containerlab-redes-r1 iperf3 -s

# Cliente TCP (client)
docker exec clab-lab-containerlab-redes-client iperf3 -c 10.0.1.1

# Cliente UDP
docker exec clab-lab-containerlab-redes-client iperf3 -c 10.0.1.1 -u -b 100M
```

## netcat (client -> server, busybox)

```bash
# Servidor TCP (server)
docker exec clab-lab-containerlab-redes-server nc -l -p 9000

# Cliente TCP (client)
docker exec -it clab-lab-containerlab-redes-client nc 10.0.2.10 9000

# UDP
docker exec clab-lab-containerlab-redes-server nc -u -l -p 9001
docker exec -it clab-lab-containerlab-redes-client nc -u 10.0.2.10 9001
```

## DNS (a partir do r1, que tem saída pela rede de gerência)

```bash
docker exec clab-lab-containerlab-redes-r1 dig @8.8.8.8 google.com
docker exec clab-lab-containerlab-redes-r1 nslookup google.com 8.8.8.8
```

## Simulação de Falhas

```bash
# Derrubar o link r1 <-> server
docker exec clab-lab-containerlab-redes-r1 ip link set eth2 down

# Restaurar o link
docker exec clab-lab-containerlab-redes-r1 ip link set eth2 up

# Alterar máscara da eth2 do r1 (o server sai da rede conectada)
docker exec clab-lab-containerlab-redes-r1 ip addr del 10.0.2.1/24 dev eth2
docker exec clab-lab-containerlab-redes-r1 ip addr add 10.0.2.1/30 dev eth2

# Restaurar máscara
docker exec clab-lab-containerlab-redes-r1 ip addr del 10.0.2.1/30 dev eth2
docker exec clab-lab-containerlab-redes-r1 ip addr add 10.0.2.1/24 dev eth2
```
