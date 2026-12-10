#!/usr/bin/env bash
# Gera site/index.html (página estática) a partir de out/. Roda no CI depois do smoke.
set -u
cd "$(dirname "$0")/.." && mkdir -p site
esc() { sed 's/&/\&amp;/g; s/</\&lt;/g' "$1" 2>/dev/null || true; }
REPO="${GITHUB_REPOSITORY:-LucasPaton/lab-containerlab-redes}"
SRV="${GITHUB_SERVER_URL:-https://github.com}"
RUN="$SRV/$REPO/actions/runs/${GITHUB_RUN_ID:-0}"

raw() { printf '<h3>%s</h3>\n<pre>' "$1"; esc "$2"; printf '</pre>\n'; }

{
cat <<HTML
<!DOCTYPE html>
<html lang="pt-BR"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Lab de redes com containerlab: resultados</title>
<style>
body{font:16px/1.5 system-ui,sans-serif;max-width:860px;margin:2rem auto;padding:0 1rem;color:#1f2933}
h1{margin-bottom:.2rem} h2{margin-top:2rem;border-bottom:1px solid #d8dee4;padding-bottom:.2rem}
table{border-collapse:collapse;width:100%} td,th{border:1px solid #d8dee4;padding:.4rem .6rem;text-align:left}
th{background:#f3f5f7} pre{background:#f3f5f7;padding:.8rem;overflow-x:auto;font-size:13px}
a{color:#0b61c4} .meta{color:#5f6c7b}
</style></head><body>
<h1>Lab de redes com containerlab</h1>
<p class="meta">Resultado da última execução do CI: roteamento, NAT e falha de link entre 3 containers.</p>
<h2>Topologia</h2>
<pre>client (10.0.1.10/24) ── eth1 [r1] eth2 ── server (10.0.2.10/24)
                         10.0.1.1   10.0.2.1</pre>
<h2>Testes</h2>
<table><tr><th></th><th>Teste</th><th>Descrição</th></tr>
HTML
while IFS=$'\t' read -r id st desc; do
  [ -z "$id" ] && continue
  if [ "$st" = PASS ]; then i='✅'; else i='❌'; fi
  printf '<tr><td>%s</td><td><code>%s</code></td><td>%s</td></tr>\n' "$i" "$id" "$(printf '%s' "$desc" | sed 's/&/\&amp;/g; s/</\&lt;/g')"
done < <(cat out/results.tsv 2>/dev/null)
[ -s out/results.tsv ] || printf '<tr><td>❌</td><td></td><td>o lab não subiu; veja o log da execução</td></tr>\n'
echo '</table><h2>Saídas reais</h2>'
raw "traceroute do client ao server" out/traceroute.txt
raw "curl do client ao server" out/curl.txt
raw "tcpdump no r1 (eth2, lado do server), sem NAT (origem 10.0.1.10)" out/tcpdump-sem-nat.txt
raw "tcpdump no r1 (eth2, lado do server), com NAT (origem 10.0.2.1)" out/tcpdump-com-nat.txt
cat <<HTML
<hr><p class="meta">Gerado em $(date -u '+%Y-%m-%d %H:%M UTC') ·
<a href="$RUN">execução no GitHub Actions</a> ·
<a href="$SRV/$REPO">repositório</a></p>
</body></html>
HTML
} > site/index.html
