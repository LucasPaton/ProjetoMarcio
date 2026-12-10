# 🌐 Laboratório com Containerlab

> Laboratório prático de **Análise de Tráfego e Protocolos de Rede** usando um ambiente virtualizado com **Containerlab** e **Docker**.

[![Lab CI](https://github.com/LucasPaton/lab-containerlab-redes/actions/workflows/lab.yml/badge.svg)](https://github.com/LucasPaton/lab-containerlab-redes/actions/workflows/lab.yml)
[![Containerlab](https://img.shields.io/badge/Containerlab-v0.83.0-blue?logo=linux)](https://containerlab.dev)
[![Docker](https://img.shields.io/badge/Docker-required-blue?logo=docker)](https://www.docker.com)
[![Licença](https://img.shields.io/badge/licença-GPL--2.0-green)](./LICENSE)

👉 **[Ver resultados ao vivo](https://lucaspaton.github.io/lab-containerlab-redes/)** — página gerada pelo CI a cada push, com a saída real dos testes.

---

## 📖 Visão Geral

Este laboratório utiliza o **Containerlab** como orquestrador de containers para explorar conceitos fundamentais de redes em ambiente controlado, praticando troubleshooting e analisando tráfego em diferentes camadas do modelo OSI.

**O que este laboratório demonstra:**

- Deploy de uma rede virtual **roteada** com **cliente, roteador e servidor web** usando Containerlab.
- Roteamento entre duas redes (`ip_forward`, rotas estáticas, `traceroute`).
- **NAT (MASQUERADE)** no roteador, comparando a origem dos pacotes com e sem NAT.
- Captura e análise de pacotes com `tcpdump`.
- Testes de conectividade e desempenho com `ping` e `iperf3`.
- Simulação de conexões TCP/UDP com `netcat`.
- Consultas DNS com `dig` e `nslookup`.
- Simulação de falhas de rede (link down e máscara errada) e análise do efeito nas rotas do roteador.

Roteamento, NAT e queda de link são verificados automaticamente no CI; os demais itens são exercícios guiados em `laboratorio.md`.

---

## Topologia

```
┌─────────────────────────── Máquina Host ───────────────────────────┐
│                                                                    │
│  ┌──────────┐ eth1     eth1 ┌──────────┐ eth2     eth1 ┌──────────┐ │
│  │  client  ├───────────────┤    r1    ├───────────────┤  server  │ │
│  │ 10.0.1.10│  10.0.1.0/24  │ 10.0.1.1 │  10.0.2.0/24  │ 10.0.2.10│ │
│  └──────────┘               │ 10.0.2.1 │               │  (nginx) │ │
│                             └──────────┘               └──────────┘ │
└────────────────────────────────────────────────────────────────────┘
```

| Nó     | Endereço IP                    | Imagem              | Função                                   |
| ------ | ------------------------------ | ------------------- | ---------------------------------------- |
| client | `10.0.1.10/24` (gw `10.0.1.1`) | `nicolaka/netshoot` | Cliente — origem dos testes              |
| r1     | `10.0.1.1/24` e `10.0.2.1/24`  | `nicolaka/netshoot` | Roteador Linux (`ip_forward`) e ponto de NAT |
| server | `10.0.2.10/24` (rota `10.0.1.0/24` via `10.0.2.1`) | `nginx:alpine` | Servidor web (HTTP na porta 80) |

> O `server` é um nginx enxuto (busybox): não tem `tcpdump` nem `iperf3`. As capturas são feitas no **r1**.

---

## 🔧 Pré-requisitos

### 0. Requisitos do Sistema

Os seguintes requisitos devem ser atendidos para que o Containerlab execute com sucesso ([https://containerlab.dev/install/](https://containerlab.dev/install/)):

- Um usuário com privilégios de `sudo`.
- Um servidor Linux ou WSL2 ([https://learn.microsoft.com/pt-br/windows/wsl/install](https://learn.microsoft.com/pt-br/windows/wsl/install)).

### 1. Instalar o Docker

```bash
curl -fsSL https://get.docker.com | sh
sudo usermod -aG docker $USER
```

> Saia e entre novamente na sessão após adicionar seu usuário ao grupo `docker`.

### 2. Instalar o Containerlab

```bash
bash -c "$(curl -sL https://get.containerlab.dev)"
```

Verifique a instalação:

```bash
containerlab version
```

---

## ⏬ Obtendo o Laboratório

Clone o repositório e acesse o diretório:

```bash
git clone https://github.com/LucasPaton/lab-containerlab-redes.git
cd lab-containerlab-redes
```

> 📁 Arquivos principais:
> - `topologia.yml` — Definição da topologia Containerlab
> - `laboratorio.md` — Guia passo a passo de todos os experimentos

---

## 🚀 Deploy da Topologia

```bash
sudo containerlab deploy -t topologia.yml --reconfigure
```

Verifique se os containers estão rodando:

```bash
docker ps --filter "name=clab-lab-containerlab-redes"
```

---

## 📑 Índice do Laboratório

| # | Seção | Descrição |
|---|-------|-----------|
| 1 | [Configuração Inicial](./laboratorio.md#1-configuração-inicial) | Subir topologia, verificar IPs e MACs, testar ping |
| 2 | [Captura de Pacotes](./laboratorio.md#2-captura-de-pacotes) | tcpdump em tempo real e salvando em .pcap |
| 3 | [Análise de Protocolos](./laboratorio.md#3-análise-de-tráfego-e-protocolos) | Camadas 2, 3 e 4 — ICMP, MAC, TTL |
| 4 | [Roteamento entre redes](./laboratorio.md#4-roteamento-entre-redes) | ip_forward, ip route, traceroute |
| 5 | [NAT](./laboratorio.md#5-nat) | MASQUERADE no r1, tcpdump com e sem NAT |
| 6 | [Testes Avançados](./laboratorio.md#6-testes-avançados) | iperf3, netcat, curl, dig/nslookup |
| 7 | [Simulação de Falhas](./laboratorio.md#7-simulação-de-falhas) | Link down no r1, máscara errada |

---

## ✅ Testes automatizados

O workflow [`lab.yml`](.github/workflows/lab.yml) sobe a topologia no GitHub Actions, roda `tests/smoke.sh` e publica o resultado em [GitHub Pages](https://lucaspaton.github.io/lab-containerlab-redes/). Para rodar localmente (após o deploy): `bash tests/smoke.sh`.

| Teste | O que verifica |
|-------|----------------|
| `ping-gw` | client alcança o gateway r1 (10.0.1.1) |
| `ping-server` | client alcança o server pela rota (10.0.2.10) |
| `http` | HTTP no server responde (nginx) |
| `nat-off-src` | sem NAT, na eth2 do r1 (rumo ao server), a origem é 10.0.1.10 |
| `nat-on-src` | com NAT, na eth2 do r1 (rumo ao server), a origem é 10.0.2.1 (NAT) |
| `link-down` | com eth2 do r1 derrubada, o ping ao server falha |
| `link-up` | com eth2 restaurada, o ping ao server volta |

---

## 🎯 Objetivos

- Explorar conceitos fundamentais de redes em ambiente controlado.
- Praticar troubleshooting simulando falhas reais.
- Analisar tráfego em diferentes camadas (Ethernet, IP, ICMP).
- Utilizar ferramentas amplamente usadas por administradores de sistemas e engenheiros de rede.

---

## 🧹 Limpeza

Para destruir o laboratório e remover todos os containers:

```bash
sudo containerlab destroy -t topologia.yml
```

---

## 📚 Referências

- [Documentação do Containerlab](https://containerlab.dev/quickstart/)
- [nicolaka/netshoot — Container de diagnóstico de rede](https://github.com/nicolaka/netshoot)
- [Wireshark — Análise de pacotes](https://www.wireshark.org/)
- [iperf3 — Medição de banda](https://iperf.fr/)
