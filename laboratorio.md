# 📋 Laboratório — Guia Completo

> Todos os comandos abaixo devem ser executados após o deploy da topologia com `sudo containerlab deploy -t topologia.yml --reconfigure`.
>
> Topologia: `client` (10.0.1.10) → `r1` (10.0.1.1 / 10.0.2.1) → `server` (10.0.2.10, nginx). O `server` usa `nginx:alpine` (busybox): **sem `tcpdump` e sem `iperf3`**, por isso as capturas e o iperf3 usam o `r1`.
> O resultado automatizado destes testes está em https://lucaspaton.github.io/lab-containerlab-redes/.

---

## 1. Configuração Inicial

### 1.1 Subir a topologia com três nós (client, r1 e server)

```bash
sudo containerlab deploy -t topologia.yml --reconfigure
```

Verifique se os containers estão rodando:

```bash
docker ps --filter "name=clab-lab-containerlab-redes"
```

**Resultado esperado:** três containers `clab-lab-containerlab-redes-client`, `clab-lab-containerlab-redes-r1` e `clab-lab-containerlab-redes-server` com status `Up`.

---

### 1.2 Acessar os nós via Docker

Acesse o client:

```bash
docker exec -it clab-lab-containerlab-redes-client bash
```

Acesse o r1 (em outro terminal):

```bash
docker exec -it clab-lab-containerlab-redes-r1 bash
```

Acesse o server (em outro terminal; só tem `sh`):

```bash
docker exec -it clab-lab-containerlab-redes-server sh
```

---

### 1.3 Verificar interfaces e endereços IP

```bash
docker exec clab-lab-containerlab-redes-client ip addr show eth1
docker exec clab-lab-containerlab-redes-r1 ip addr show
docker exec clab-lab-containerlab-redes-server ip addr show eth1
```

**Resultado esperado:**
- client: `10.0.1.10/24` na interface `eth1`
- r1: `10.0.1.1/24` em `eth1` e `10.0.2.1/24` em `eth2`
- server: `10.0.2.10/24` na interface `eth1`

---

### 1.4 Identificar endereços MAC

```bash
docker exec clab-lab-containerlab-redes-client ip link show eth1
docker exec clab-lab-containerlab-redes-r1 ip link show eth1
docker exec clab-lab-containerlab-redes-r1 ip link show eth2
docker exec clab-lab-containerlab-redes-server ip link show eth1
```

Anote os endereços MAC (formato `aa:bb:cc:dd:ee:ff`) — eles serão visíveis na captura de pacotes.

---

### 1.5 Testar conectividade básica com `ping`

Do **client** para o gateway **r1**:

```bash
docker exec clab-lab-containerlab-redes-client ping -c 4 10.0.1.1
```

Do **client** para o **server** (atravessa o roteador):

```bash
docker exec clab-lab-containerlab-redes-client ping -c 4 10.0.2.10
```

**Resultado esperado:** `0% packet loss` nos dois casos.

---

## 2. Captura de Pacotes

> O `server` não tem `tcpdump`. Capturamos no **r1**: `eth1` é o lado do client e `eth2` é o lado do server.

### 2.1 Monitoramento em tempo real com `tcpdump`

Inicie a captura no **r1**, lado do server (deixe rodando):

```bash
docker exec clab-lab-containerlab-redes-r1 tcpdump -i eth2 -n
```

---

### 2.2 Envio de pings entre os nós

Em outro terminal, envie pings do **client** ao **server**:

```bash
docker exec clab-lab-containerlab-redes-client ping -c 5 10.0.2.10
```

Observe no terminal do `tcpdump` os pacotes ICMP `echo request` e `echo reply` aparecendo em tempo real.

---

### 2.3 Salvando capturas em arquivos `.pcap`

Capture e salve em arquivo no **r1**:

```bash
docker exec clab-lab-containerlab-redes-r1 tcpdump -i eth2 -n -w /tmp/captura.pcap
```

Em outro terminal, envie pings:

```bash
docker exec clab-lab-containerlab-redes-client ping -c 10 10.0.2.10
```

Pressione `Ctrl+C` no terminal do tcpdump para encerrar a captura.

---

### 2.4 Visualização com `tcpdump -r`

Leia o arquivo `.pcap` gerado:

```bash
docker exec clab-lab-containerlab-redes-r1 tcpdump -r /tmp/captura.pcap -n -v
```

Para visualizar no **Wireshark**, copie o arquivo para o host:

```bash
docker cp clab-lab-containerlab-redes-r1:/tmp/captura.pcap ./captura.pcap
```

Abra o arquivo `captura.pcap` no Wireshark.

---

## 3. Análise de Tráfego e Protocolos

### 3.1 Estudo de pacotes ICMP (Echo Request / Reply)

Capture com mais detalhes filtrando apenas ICMP, no r1:

```bash
docker exec clab-lab-containerlab-redes-r1 tcpdump -i eth2 -n -v icmp
```

Envie pings do client:

```bash
docker exec clab-lab-containerlab-redes-client ping -c 3 10.0.2.10
```

Observe na saída:
- `ICMP echo request` — pacote enviado pelo client
- `ICMP echo reply` — resposta do server

---

### 3.2 Camada 2 — Endereços MAC de origem/destino

Capture com flag `-e` para exibir informações da camada Ethernet:

```bash
docker exec clab-lab-containerlab-redes-r1 tcpdump -i eth2 -n -e icmp
```

Observe os campos:
- **src MAC** → MAC da `eth2` do r1 (o MAC do client **não** aparece deste lado)
- **dst MAC** → MAC da `eth1` do server

Rode o mesmo na `eth1` do r1 e compare: lá aparecem o MAC do client e o MAC da `eth1` do r1. Cada segmento de rede tem seus próprios MACs; o roteador os reescreve a cada salto.

---

### 3.3 Camada 3 — TTL e Checksum

Capture com verbose máximo (`-vvv`):

```bash
docker exec clab-lab-containerlab-redes-r1 tcpdump -i eth2 -n -vvv icmp
```

Observe:
- **TTL (Time To Live):** o client envia com 64; ao passar pelo r1 chega ao server com **63** (cada roteador decrementa 1).
- **checksum:** valor de verificação de integridade do cabeçalho IP

---

### 3.4 Camada 4 — Campos Type e Code do ICMP

Na saída do tcpdump com `-vvv`, observe:

| Campo | Valor | Significado |
|-------|-------|-------------|
| `type 8` | Echo Request | Pacote de ping enviado |
| `type 0` | Echo Reply | Resposta ao ping |
| `code 0` | — | Sem erro específico |

---

## 4. Roteamento entre redes

O client (`10.0.1.0/24`) e o server (`10.0.2.0/24`) estão em redes diferentes. Quem liga as duas é o **r1**.

### 4.1 Encaminhamento de pacotes (`ip_forward`)

```bash
docker exec clab-lab-containerlab-redes-r1 sysctl net.ipv4.ip_forward
```

**Resultado esperado:** `net.ipv4.ip_forward = 1`. Com `0`, o r1 descartaria pacotes que não são para ele.

Para ver o efeito, desligue, teste e religue:

```bash
docker exec clab-lab-containerlab-redes-r1 sysctl -w net.ipv4.ip_forward=0
docker exec clab-lab-containerlab-redes-client ping -c 2 -W 1 10.0.2.10
docker exec clab-lab-containerlab-redes-r1 sysctl -w net.ipv4.ip_forward=1
```

O ping do meio falha (`100% packet loss`); o gateway `10.0.1.1` continua respondendo, pois o pacote é para o próprio r1.

---

### 4.2 Tabelas de rotas (`ip route`)

```bash
docker exec clab-lab-containerlab-redes-client ip route
docker exec clab-lab-containerlab-redes-r1 ip route
docker exec clab-lab-containerlab-redes-server ip route
```

**Resultado esperado:**
- client: `default via 10.0.1.1` — tudo que não é local vai ao r1
- r1: duas redes conectadas, `10.0.1.0/24` (eth1) e `10.0.2.0/24` (eth2)
- server: `10.0.1.0/24 via 10.0.2.1` — rota de volta para o client passando pelo r1

Sem essa rota de volta no server, o pedido chegaria, mas a resposta não voltaria.

---

### 4.3 Caminho até o server com `traceroute`

```bash
docker exec clab-lab-containerlab-redes-client traceroute -n 10.0.2.10
```

**Resultado esperado:** 2 saltos — `10.0.1.1` (r1) e `10.0.2.10` (server).

---

### 4.4 HTTP através do roteador

```bash
docker exec clab-lab-containerlab-redes-client curl -s http://10.0.2.10
```

**Resultado esperado:** a página padrão do nginx (`Welcome to nginx!`).

---

## 5. NAT

Com **NAT (MASQUERADE)** no r1, os pacotes que saem pela `eth2` têm a origem trocada pelo IP do próprio r1 (`10.0.2.1`). O server passa a enxergar o r1, e não o client.

### 5.1 Sem NAT: o server vê o IP do client

Inicie a captura no **r1**, `eth2`:

```bash
docker exec clab-lab-containerlab-redes-r1 tcpdump -i eth2 -n -c 4 icmp
```

Em outro terminal:

```bash
docker exec clab-lab-containerlab-redes-client ping -c 2 10.0.2.10
```

**Resultado esperado:** origem `10.0.1.10 > 10.0.2.10`.

---

### 5.2 Ligar o NAT

```bash
docker exec clab-lab-containerlab-redes-r1 iptables -t nat -A POSTROUTING -o eth2 -j MASQUERADE
docker exec clab-lab-containerlab-redes-r1 iptables -t nat -L POSTROUTING -n -v
```

Repita a captura e o ping do passo 5.1.

**Resultado esperado:** origem `10.0.2.1 > 10.0.2.10`. O client continua pingando normalmente: a tradução é transparente.

---

### 5.3 Desligar o NAT

```bash
docker exec clab-lab-containerlab-redes-r1 iptables -t nat -D POSTROUTING -o eth2 -j MASQUERADE
```

Confirme com `iptables -t nat -L POSTROUTING -n` que a regra sumiu. Estes são exatamente os checks `nat-off-src` e `nat-on-src` do CI.

---

## 6. Testes Avançados

### Cenário A — Medição de largura de banda com `iperf3`

O `server` (nginx:alpine) não tem `iperf3`; o teste é feito entre **client** e **r1**.

**Passo 1:** Inicie o servidor iperf3 no r1:

```bash
docker exec clab-lab-containerlab-redes-r1 iperf3 -s
```

**Passo 2:** Em outro terminal, execute o cliente no client:

```bash
docker exec clab-lab-containerlab-redes-client iperf3 -c 10.0.1.1
```

**Resultado esperado:** relatório com a largura de banda medida (Mbps/Gbps) no link client ↔ r1.

Teste com UDP:

```bash
docker exec clab-lab-containerlab-redes-client iperf3 -c 10.0.1.1 -u -b 100M
```

---

### Cenário B — Simulação de conexões TCP/UDP com `netcat`

O `nc` do busybox no server aceita `-l -p`, como no netshoot.

**TCP:**

No server (escuta):

```bash
docker exec clab-lab-containerlab-redes-server nc -l -p 9000
```

No client:

```bash
docker exec -it clab-lab-containerlab-redes-client nc 10.0.2.10 9000
```

Digite uma mensagem e pressione Enter — ela aparecerá no terminal do server.

**UDP:**

No server:

```bash
docker exec clab-lab-containerlab-redes-server nc -u -l -p 9001
```

No client:

```bash
docker exec -it clab-lab-containerlab-redes-client nc -u 10.0.2.10 9001
```

---

### Cenário C — Consultas DNS com `dig` / `nslookup`

O client usa o r1 como rota padrão, e o r1 não faz NAT para a rede de gerência. Por isso a consulta DNS é feita a partir do **r1**, que tem saída pela `eth0` do Docker:

```bash
docker exec clab-lab-containerlab-redes-r1 dig @8.8.8.8 google.com
```

Usando `nslookup`:

```bash
docker exec clab-lab-containerlab-redes-r1 nslookup google.com 8.8.8.8
```

Observe nos resultados:
- **ANSWER SECTION:** endereços IP retornados
- **Query time:** tempo de resposta DNS em milissegundos
- **SERVER:** servidor DNS utilizado

---

## 7. Simulação de Falhas

### Falha 1 — Interface inativa (link down no r1)

**Derrube a `eth2` do r1 (lado do server):**

```bash
docker exec clab-lab-containerlab-redes-r1 ip link set eth2 down
```

**Tente pingar do client:**

```bash
docker exec clab-lab-containerlab-redes-client ping -c 4 -W 1 10.0.2.10
```

**Resultado esperado:** `100% packet loss` (timeout). O gateway `10.0.1.1` continua respondendo, o que localiza o problema depois do r1.

**Veja por que o ping só expira:**

```bash
docker exec clab-lab-containerlab-redes-r1 ip route get 10.0.2.10
```

Sem a `eth2`, o r1 perdeu a rota conectada `10.0.2.0/24`, mas ainda tem a rota padrão pela `eth0` (rede de gerência do Docker). Então `10.0.2.10` passa a ser encaminhado para o lado errado, onde ninguém responde, e o ping apenas expira (sem mensagem de erro do r1).

**Restaure a interface:**

```bash
docker exec clab-lab-containerlab-redes-r1 ip link set eth2 up
```

Verifique que a conectividade foi restaurada (aguarde 1 ou 2 segundos):

```bash
docker exec clab-lab-containerlab-redes-client ping -c 3 10.0.2.10
```

---

### Falha 2 — Máscara de rede incorreta

**Altere a máscara da `eth2` do r1 para `/30`** (a rede passa a ser `10.0.2.0/30`, e o server, `10.0.2.10`, fica fora dela):

```bash
docker exec clab-lab-containerlab-redes-r1 ip addr del 10.0.2.1/24 dev eth2
docker exec clab-lab-containerlab-redes-r1 ip addr add 10.0.2.1/30 dev eth2
```

**Tente pingar do client:**

```bash
docker exec clab-lab-containerlab-redes-client ping -c 4 -W 1 10.0.2.10
```

**Resultado esperado:** falha (timeout). O r1 não considera mais `10.0.2.10` vizinho direto, então o pacote cai na rota padrão e sai pela interface errada (`eth0`). Confirme com `ip route get 10.0.2.10` no r1.

**Restaure a configuração original:**

```bash
docker exec clab-lab-containerlab-redes-r1 ip addr del 10.0.2.1/30 dev eth2
docker exec clab-lab-containerlab-redes-r1 ip addr add 10.0.2.1/24 dev eth2
```

**Confirme que a conectividade foi restaurada:**

```bash
docker exec clab-lab-containerlab-redes-client ping -c 3 10.0.2.10
```

**Resultado esperado:** `0% packet loss`

---

## 🧹 Destruir o laboratório

```bash
sudo containerlab destroy -t topologia.yml
```
