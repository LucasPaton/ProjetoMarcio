# ⚡ Quick Reference — Comandos Principais

## Deploy / Destruir

```bash
# Subir o lab
sudo containerlab deploy -t topologia.yml --reconfigure

# Destruir o lab
sudo containerlab destroy -t topologia.yml

# Ver containers rodando
docker ps --filter "label=containerlab=ProjetoMarcio"
```

## Acessar Nós

```bash
docker exec -it clab-ProjetoMarcio-node-a bash
docker exec -it clab-ProjetoMarcio-node-b bash
```

## Rede

```bash
# Ver IPs
ip addr show eth1

# Ver MACs
ip link show eth1

# Ping
docker exec clab-ProjetoMarcio-node-a ping -c 4 10.0.0.2

# ARP table
docker exec clab-ProjetoMarcio-node-a arp -n
```

## tcpdump

```bash
# Captura simples
docker exec clab-ProjetoMarcio-node-b tcpdump -i eth1 -n

# Com MACs (camada 2)
docker exec clab-ProjetoMarcio-node-b tcpdump -i eth1 -n -e

# Verbose (TTL, checksum)
docker exec clab-ProjetoMarcio-node-b tcpdump -i eth1 -n -vvv

# Salvar em .pcap
docker exec clab-ProjetoMarcio-node-b tcpdump -i eth1 -n -w /tmp/captura.pcap

# Ler .pcap
docker exec clab-ProjetoMarcio-node-b tcpdump -r /tmp/captura.pcap -n -v

# Copiar .pcap para o host
docker cp clab-ProjetoMarcio-node-b:/tmp/captura.pcap ./captura.pcap
```

## iperf3

```bash
# Servidor (node-b)
docker exec clab-ProjetoMarcio-node-b iperf3 -s

# Cliente TCP (node-a)
docker exec clab-ProjetoMarcio-node-a iperf3 -c 10.0.0.2

# Cliente UDP
docker exec clab-ProjetoMarcio-node-a iperf3 -c 10.0.0.2 -u -b 100M
```

## netcat

```bash
# Servidor TCP (node-b)
docker exec clab-ProjetoMarcio-node-b nc -l -p 9000

# Cliente TCP (node-a)
docker exec clab-ProjetoMarcio-node-a nc 10.0.0.2 9000

# UDP
docker exec clab-ProjetoMarcio-node-b nc -u -l -p 9001
docker exec clab-ProjetoMarcio-node-a nc -u 10.0.0.2 9001
```

## DNS

```bash
docker exec clab-ProjetoMarcio-node-a dig @8.8.8.8 google.com
docker exec clab-ProjetoMarcio-node-a nslookup google.com 8.8.8.8
```

## Simulação de Falhas

```bash
# Derrubar interface
docker exec clab-ProjetoMarcio-node-b ip link set eth1 down

# Restaurar interface
docker exec clab-ProjetoMarcio-node-b ip link set eth1 up

# Alterar máscara
docker exec clab-ProjetoMarcio-node-b ip addr del 10.0.0.2/24 dev eth1
docker exec clab-ProjetoMarcio-node-b ip addr add 10.0.0.2/30 dev eth1

# Restaurar máscara
docker exec clab-ProjetoMarcio-node-b ip addr del 10.0.0.2/30 dev eth1
docker exec clab-ProjetoMarcio-node-b ip addr add 10.0.0.2/24 dev eth1
```
