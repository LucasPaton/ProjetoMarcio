# 🌐 Laboratório com Containerlab

> Laboratório prático de **Análise de Tráfego e Protocolos de Rede** usando um ambiente virtualizado com **Containerlab** e **Docker**.

[![Containerlab](https://img.shields.io/badge/Containerlab-v0.50+-blue?logo=linux)](https://containerlab.dev)
[![Docker](https://img.shields.io/badge/Docker-required-blue?logo=docker)](https://www.docker.com)
[![Licença](https://img.shields.io/badge/licença-GPL--2.0-green)](./LICENSE)

---

## 📖 Visão Geral

Este laboratório utiliza o **Containerlab** como orquestrador de containers para explorar conceitos fundamentais de redes em ambiente controlado, praticando troubleshooting e analisando tráfego em diferentes camadas do modelo OSI.

**O que este laboratório demonstra:**

- Deploy de uma rede virtual com **1 switch e 2 computadores** usando Containerlab.
- Captura e análise de pacotes com `tcpdump`.
- Testes de conectividade e desempenho com `ping` e `iperf3`.
- Simulação de conexões TCP/UDP com `netcat`.
- Consultas DNS com `dig` e `nslookup`.
- Simulação de falhas de rede e comportamento do protocolo ARP.

---

## Topologia

```
┌──────────────────────────────────────────────────────┐
│                     Máquina Host                     │
│                                                      │
│  ┌──────────┐  eth1     eth1  ┌──────────────────┐   │
│  │  node-a  ├────────────────┤     sw-01        │   │
│  │10.0.0.1  │                │   (switch)       │   │
│  └──────────┘                │                  │   │
│                              │         eth2     │   │
│  ┌──────────┐  eth1          └────────┬─────────┘   │
│  │  node-b  ├────────────────────────┘             │
│  │10.0.0.2  │                                       │
│  └──────────┘                                       │
└──────────────────────────────────────────────────────┘
```

| Nó     | Endereço IP | Função                              |
| ------ | ----------- | ----------------------------------- |
| node-a | `10.0.0.1`  | Computador A — emissor / cliente    |
| node-b | `10.0.0.2`  | Computador B — receptor / servidor  |
| sw-01  | —           | Switch virtual (bridge Linux)       |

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
docker ps --filter "label=containerlab=lab-containerlab-redes"
```

---

## 📑 Índice do Laboratório

| # | Seção | Descrição |
|---|-------|-----------|
| 1 | [Configuração Inicial](./laboratorio.md#1-configuração-inicial) | Subir topologia, verificar IPs e MACs, testar ping |
| 2 | [Captura de Pacotes](./laboratorio.md#2-captura-de-pacotes) | tcpdump em tempo real e salvando em .pcap |
| 3 | [Análise de Protocolos](./laboratorio.md#3-análise-de-tráfego-e-protocolos) | Camadas 2, 3 e 4 — ICMP, MAC, TTL |
| 4 | [Testes Avançados](./laboratorio.md#4-testes-avançados) | iperf3, netcat, dig/nslookup |
| 5 | [Simulação de Falhas](./laboratorio.md#5-simulação-de-falhas) | Link down, máscara errada, ARP |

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
