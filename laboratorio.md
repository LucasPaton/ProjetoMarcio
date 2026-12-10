# 📋 Laboratório — Guia Completo

> Todos os comandos abaixo devem ser executados após o deploy da topologia com `sudo containerlab deploy -t topologia.yml --reconfigure`.

---

## 1. Configuração Inicial

### 1.1 Subir a topologia com dois nós (node-a e node-b)

```bash
sudo containerlab deploy -t topologia.yml --reconfigure
```

Verifique se os containers estão rodando:

```bash
docker ps --filter "label=containerlab=lab-containerlab-redes"
```

**Resultado esperado:** dois containers `clab-lab-containerlab-redes-node-a` e `clab-lab-containerlab-redes-node-b` com status `Up`.

---

### 1.2 Acessar os nós via Docker

Acesse o node-a:

```bash
docker exec -it clab-lab-containerlab-redes-node-a bash
```

Acesse o node-b (em outro terminal):

```bash
docker exec -it clab-lab-containerlab-redes-node-b bash
```

---

### 1.3 Verificar interfaces e endereços IP

No **node-a**:

```bash
ip addr show eth1
```

No **node-b**:

```bash
ip addr show eth1
```

**Resultado esperado:**
- node-a: `10.0.0.1/24` na interface `eth1`
- node-b: `10.0.0.2/24` na interface `eth1`

---

### 1.4 Identificar endereços MAC

No **node-a**:

```bash
ip link show eth1
```

No **node-b**:

```bash
ip link show eth1
```

Anote os endereços MAC (formato `aa:bb:cc:dd:ee:ff`) — eles serão visíveis na captura de pacotes.

---

### 1.5 Testar conectividade básica com `ping`

Do **node-a** para o **node-b**:

```bash
docker exec clab-lab-containerlab-redes-node-a ping -c 4 10.0.0.2
```

**Resultado esperado:** `0% packet loss`

---

## 2. Captura de Pacotes

### 2.1 Monitoramento em tempo real com `tcpdump`

Inicie a captura no **node-b** (deixe rodando):

```bash
docker exec clab-lab-containerlab-redes-node-b tcpdump -i eth1 -n
```

---

### 2.2 Envio de pings entre os nós

Em outro terminal, envie pings do **node-a**:

```bash
docker exec clab-lab-containerlab-redes-node-a ping -c 5 10.0.0.2
```

Observe no terminal do `tcpdump` os pacotes ICMP `echo request` e `echo reply` aparecendo em tempo real.

---

### 2.3 Salvando capturas em arquivos `.pcap`

Capture e salve em arquivo no **node-b**:

```bash
docker exec clab-lab-containerlab-redes-node-b tcpdump -i eth1 -n -w /tmp/captura.pcap
```

Em outro terminal, envie pings:

```bash
docker exec clab-lab-containerlab-redes-node-a ping -c 10 10.0.0.2
```

Pressione `Ctrl+C` no terminal do tcpdump para encerrar a captura.

---

### 2.4 Visualização com `tcpdump -r`

Leia o arquivo `.pcap` gerado:

```bash
docker exec clab-lab-containerlab-redes-node-b tcpdump -r /tmp/captura.pcap -n -v
```

Para visualizar no **Wireshark**, copie o arquivo para o host:

```bash
docker cp clab-lab-containerlab-redes-node-b:/tmp/captura.pcap ./captura.pcap
```

Abra o arquivo `captura.pcap` no Wireshark.

---

## 3. Análise de Tráfego e Protocolos

### 3.1 Estudo de pacotes ICMP (Echo Request / Reply)

Capture com mais detalhes filtrando apenas ICMP:

```bash
docker exec clab-lab-containerlab-redes-node-b tcpdump -i eth1 -n -v icmp
```

Envie pings do node-a:

```bash
docker exec clab-lab-containerlab-redes-node-a ping -c 3 10.0.0.2
```

Observe na saída:
- `ICMP echo request` — pacote enviado pelo node-a
- `ICMP echo reply` — resposta do node-b

---

### 3.2 Camada 2 — Endereços MAC de origem/destino

Capture com flag `-e` para exibir informações da camada Ethernet:

```bash
docker exec clab-lab-containerlab-redes-node-b tcpdump -i eth1 -n -e icmp
```

Observe os campos:
- **src MAC** → endereço MAC do node-a
- **dst MAC** → endereço MAC do node-b

---

### 3.3 Camada 3 — TTL e Checksum

Capture com verbose máximo (`-vvv`):

```bash
docker exec clab-lab-containerlab-redes-node-b tcpdump -i eth1 -n -vvv icmp
```

Observe:
- **TTL (Time To Live):** valor numérico que decrementa a cada roteador (neste lab ponto-a-ponto permanece 64)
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

## 4. Testes Avançados

### Cenário A — Medição de largura de banda com `iperf3`

**Passo 1:** Inicie o servidor iperf3 no node-b:

```bash
docker exec clab-lab-containerlab-redes-node-b iperf3 -s
```

**Passo 2:** Em outro terminal, execute o cliente no node-a:

```bash
docker exec clab-lab-containerlab-redes-node-a iperf3 -c 10.0.0.2
```

**Resultado esperado:** relatório com a largura de banda medida (Mbps/Gbps) entre os dois nós.

Teste com UDP:

```bash
docker exec clab-lab-containerlab-redes-node-a iperf3 -c 10.0.0.2 -u -b 100M
```

---

### Cenário B — Simulação de conexões TCP/UDP com `netcat`

**TCP:**

No node-b (servidor):

```bash
docker exec clab-lab-containerlab-redes-node-b nc -l -p 9000
```

No node-a (cliente):

```bash
docker exec clab-lab-containerlab-redes-node-a nc 10.0.0.2 9000
```

Digite uma mensagem e pressione Enter — ela aparecerá no terminal do node-b.

**UDP:**

No node-b:

```bash
docker exec clab-lab-containerlab-redes-node-b nc -u -l -p 9001
```

No node-a:

```bash
docker exec clab-lab-containerlab-redes-node-a nc -u 10.0.0.2 9001
```

---

### Cenário C — Consultas DNS locais com `dig` / `nslookup`

Consulta DNS usando servidor público (8.8.8.8) a partir do node-a:

```bash
docker exec clab-lab-containerlab-redes-node-a dig @8.8.8.8 google.com
```

Usando `nslookup`:

```bash
docker exec clab-lab-containerlab-redes-node-a nslookup google.com 8.8.8.8
```

Observe nos resultados:
- **ANSWER SECTION:** endereços IP retornados
- **Query time:** tempo de resposta DNS em milissegundos
- **SERVER:** servidor DNS utilizado

---

## 5. Simulação de Falhas

### Falha 1 — Interface inativa (link down)

**Derrube a interface eth1 no node-b:**

```bash
docker exec clab-lab-containerlab-redes-node-b ip link set eth1 down
```

**Tente pingar do node-a:**

```bash
docker exec clab-lab-containerlab-redes-node-a ping -c 4 10.0.0.2
```

**Resultado esperado:** `100% packet loss` — sem resposta.

**Observe os pacotes ARP** no node-a tentando resolver o MAC do node-b:

```bash
docker exec clab-lab-containerlab-redes-node-a tcpdump -i eth1 -n arp
```

O node-a enviará ARP Requests sem receber ARP Reply.

**Restaure a interface:**

```bash
docker exec clab-lab-containerlab-redes-node-b ip link set eth1 up
```

Verifique que a conectividade foi restaurada:

```bash
docker exec clab-lab-containerlab-redes-node-a ping -c 3 10.0.0.2
```

---

### Falha 2 — Máscara de rede incorreta

**Altere a máscara no node-b para uma rede diferente:**

```bash
docker exec clab-lab-containerlab-redes-node-b ip addr del 10.0.0.2/24 dev eth1
docker exec clab-lab-containerlab-redes-node-b ip addr add 10.0.0.2/30 dev eth1
```

**Tente pingar do node-a:**

```bash
docker exec clab-lab-containerlab-redes-node-a ping -c 4 10.0.0.2
```

**Observe o comportamento ARP** — o node-a pode ou não conseguir resolver o MAC dependendo se os hosts ainda estão na mesma rede lógica com a nova máscara.

**Restaure a configuração original:**

```bash
docker exec clab-lab-containerlab-redes-node-b ip addr del 10.0.0.2/30 dev eth1
docker exec clab-lab-containerlab-redes-node-b ip addr add 10.0.0.2/24 dev eth1
```

**Confirme que a conectividade foi restaurada:**

```bash
docker exec clab-lab-containerlab-redes-node-a ping -c 3 10.0.0.2
```

**Resultado esperado:** `0% packet loss`

---

## 🧹 Destruir o laboratório

```bash
sudo containerlab destroy -t topologia.yml
```
