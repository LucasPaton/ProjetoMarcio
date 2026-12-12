# Laboratório de redes com Containerlab

Rede roteada em containers (cliente, roteador Linux com NAT e servidor web), com testes automatizados de roteamento, NAT, desempenho e falhas rodando no GitHub Actions a cada push.

[![lab](https://github.com/LucasPaton/lab-containerlab-redes/actions/workflows/lab.yml/badge.svg)](https://github.com/LucasPaton/lab-containerlab-redes/actions/workflows/lab.yml)
[![Containerlab](https://img.shields.io/badge/Containerlab-0.83.0-1f6feb)](https://containerlab.dev)
[![Docker](https://img.shields.io/badge/Docker-netshoot%20%C2%B7%20nginx-2496ED?logo=docker&logoColor=white)](https://github.com/nicolaka/netshoot)
[![Licença](https://img.shields.io/badge/licen%C3%A7a-GPL--2.0-green)](./LICENSE)

**[Resultados ao vivo](https://lucaspaton.github.io/lab-containerlab-redes/)**: página gerada pelo CI com a saída real dos testes (traceroute, tcpdump com e sem NAT, ping, iperf3).

```mermaid
flowchart LR
  C["client<br/>10.0.1.10"] -- "10.0.1.0/24" --- R["r1 · roteador Linux<br/>10.0.1.1 · 10.0.2.1<br/>ip_forward + NAT"]
  R -- "10.0.2.0/24" --- S["server · nginx<br/>10.0.2.10"]
```

## Sobre

Laboratório prático de **análise de tráfego e protocolos de rede**. O Containerlab sobe três containers ligados por links virtuais, e o roteador é um Linux comum, com `ip_forward` e `iptables`. Dá para estudar camadas 2 a 4, roteamento, NAT e troubleshooting sem nenhum equipamento físico.

Tudo o que o guia ensina e tem resultado verificável é conferido por um script no CI. A cada push, a página de resultados é atualizada com as saídas reais.

## O que o laboratório demonstra

- **Roteamento** entre duas redes, com rotas estáticas e `traceroute` passando pelo roteador.
- **NAT (MASQUERADE)** no r1: o `tcpdump` mostra a origem dos pacotes antes e depois do NAT.
- **Desempenho**: latência média e perda com `ping`, banda TCP com `iperf3`.
- **Simulação de falhas** com recuperação: queda de link e máscara de rede errada.
- **Ferramentas de diagnóstico**: `tcpdump`, `ping`, `traceroute`, `iperf3`, `netcat`, `dig` e `curl`.

## Topologia

| Nó | Endereço | Imagem | Função |
|---|---|---|---|
| client | `10.0.1.10/24`, gateway `10.0.1.1` | `nicolaka/netshoot` | Origem dos testes |
| r1 | `10.0.1.1/24` (eth1) e `10.0.2.1/24` (eth2) | `nicolaka/netshoot` | Roteador Linux e ponto de NAT |
| server | `10.0.2.10/24`, rota para `10.0.1.0/24` via `10.0.2.1` | `nginx:alpine` | Servidor web (HTTP 80) |

A definição completa está em [`topologia.yml`](./topologia.yml). O `server` é um nginx enxuto (busybox), sem `tcpdump` nem `iperf3`, por isso as capturas e a medição de banda usam o r1.

## Testes automatizados

O workflow [`lab.yml`](.github/workflows/lab.yml) instala o Containerlab, sobe a topologia e roda [`tests/smoke.sh`](tests/smoke.sh):

- **em pull requests:** só valida;
- **na `main`:** também publica a página de resultados no GitHub Pages.

Os arquivos de saída ficam disponíveis como artefato da execução.

| Grupo | Teste | O que verifica |
|---|---|---|
| Roteamento | `ping-gw` | client alcança o gateway r1 |
| | `ping-server` | client alcança o server através do r1 |
| | `traceroute` | o caminho tem 2 saltos: `10.0.1.1` e depois `10.0.2.10` |
| | `http` | o nginx responde por HTTP através do roteador |
| Desempenho | `iperf3` | mede a banda TCP client → r1 (Mbit/s) |
| NAT | `nat-off-src` | sem NAT, a origem vista na eth2 do r1 é `10.0.1.10` |
| | `nat-on-src` | com MASQUERADE, a origem vira `10.0.2.1` |
| Falhas | `link-down` / `link-up` | com a eth2 derrubada o ping falha, e volta ao restaurar |
| | `mask-wrong` / `mask-fixed` | com máscara `/30` na eth2 o server sai da rede conectada, e volta com `/24` |

O script também registra a latência média, a perda de pacotes e o número de saltos (`out/metrics.tsv`), que aparecem na página.

Ao terminar, ele desfaz qualquer alteração (NAT, link, máscara), mesmo se um teste falhar no meio.

## Como rodar

Pré-requisitos: Linux ou WSL2, Docker e um usuário com `sudo` ([instalação do Containerlab](https://containerlab.dev/install/)).

```bash
# Docker e Containerlab
curl -fsSL https://get.docker.com | sh && sudo usermod -aG docker $USER   # depois, saia e entre na sessão
bash -c "$(curl -sL https://get.containerlab.dev)"

# Laboratório
git clone https://github.com/LucasPaton/lab-containerlab-redes.git
cd lab-containerlab-redes
sudo containerlab deploy -t topologia.yml --reconfigure
bash tests/smoke.sh            # testes (resultado em out/)
bash tests/report.sh           # página em site/index.html
sudo containerlab destroy -t topologia.yml --cleanup
```

## Guia de estudo

O [`laboratorio.md`](./laboratorio.md) traz os experimentos passo a passo, com o resultado esperado de cada um. O [`quick-reference.md`](./quick-reference.md) reúne os comandos principais.

| # | Seção | Conteúdo |
|---|---|---|
| 1 | [Configuração inicial](./laboratorio.md#1-configuração-inicial) | Subir a topologia, IPs, MACs, ping |
| 2 | [Captura de pacotes](./laboratorio.md#2-captura-de-pacotes) | `tcpdump` em tempo real e em `.pcap` |
| 3 | [Análise de protocolos](./laboratorio.md#3-análise-de-tráfego-e-protocolos) | Camadas 2, 3 e 4: MAC, TTL, ICMP |
| 4 | [Roteamento](./laboratorio.md#4-roteamento-entre-redes) | `ip_forward`, `ip route`, `traceroute` |
| 5 | [NAT](./laboratorio.md#5-nat) | MASQUERADE e captura com e sem NAT |
| 6 | [Testes avançados](./laboratorio.md#6-testes-avançados) | `iperf3`, `netcat`, `curl`, `dig` |
| 7 | [Simulação de falhas](./laboratorio.md#7-simulação-de-falhas) | Link down e máscara errada |

## Estrutura do projeto

```
topologia.yml            definição dos 3 nós e dos 2 links
tests/smoke.sh           testes: roteamento, NAT, desempenho e falhas
tests/report.sh          gera a página de resultados a partir de out/
.github/workflows/lab.yml  CI: deploy, testes, artefato e GitHub Pages
laboratorio.md           guia de estudo completo
quick-reference.md       comandos principais
```

## Decisões técnicas

- **Roteador Linux** (netshoot com `ip_forward` e `iptables`) em vez de imagem de roteador comercial: roda em qualquer máquina e no runner gratuito do GitHub, sem licença.
- **Testes em shell puro**: cada verificação é o mesmo comando que o guia ensina, então o teste também documenta o laboratório.
- **Captura no ponto certo**: o `tcpdump` roda na eth2 do r1 (lado do server), onde a diferença entre sem NAT e com NAT aparece.
- **Restauração em `trap`**: o script sempre devolve a topologia ao estado original, mesmo com falha no meio.
- **Versão fixa do Containerlab** no CI, para a execução ser reprodutível.

## Autor

Lucas Paton · [LinkedIn](https://www.linkedin.com/in/lucas-paton-120620268) · [GitHub](https://github.com/LucasPaton)

## Licença

[GPL-2.0](./LICENSE)
