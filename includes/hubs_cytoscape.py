"""Calcula o grau dos nós no Cytoscape, com o NetworkAnalyzer, para as duas redes do STRING.

Roda dentro da imagem oficial cytoscape/cytoscape-desktop, pela API do Cytoscape (CyREST).
Na raiz do projeto, depois de renderizar o relatório:

  docker run -d --name cytoscape --platform linux/amd64 \
    -e XVFB_SCREEN_WIDTH=1280 -e XVFB_SCREEN_HEIGHT=800 -e CYREST_PORT=1234 -e NOVNC_PORT=6080 \
    -v "$PWD":/projeto cytoscape/cytoscape-desktop:latest
  docker exec -w /projeto cytoscape python3 includes/hubs_cytoscape.py
  docker rm -f cytoscape
"""
import csv
import json
import time
import urllib.error
import urllib.request

API = "http://127.0.0.1:1234/v1/"
REDES = {"DEGs": "string_rede_degs", "Exploratória": "string_rede_exploratoria"}


def chamar(caminho, metodo="GET", **dados):
    corpo = json.dumps(dados).encode() if metodo == "POST" else None
    pedido = urllib.request.Request(API + caminho, corpo, {"Content-Type": "application/json"}, method=metodo)
    with urllib.request.urlopen(pedido, timeout=60) as resposta:
        texto = resposta.read()
    return json.loads(texto) if texto else None


def esperar_cytoscape(segundos=180):
    for _ in range(segundos // 3):
        try:
            if chamar("")["allAppsStarted"]:
                return
        except (urllib.error.URLError, ConnectionError):
            pass
        time.sleep(3)
    raise SystemExit("O Cytoscape não respondeu.")


esperar_cytoscape()
cytoscape = chamar("version")["cytoscapeVersion"]
apps = chamar("commands/apps/list%20installed", "POST")["data"]
analyzer = next(a["version"] for a in apps if a["appName"] == "NetworkAnalyzer")

linhas = []
for rede, arquivo in REDES.items():
    # Uma rede por vez: com duas abertas, o Cytoscape criou um nó a mais na segunda
    chamar("networks", "DELETE")
    rede_id = chamar("commands/network/load%20file", "POST", file=f"/projeto/resultados/{arquivo}.graphml")["data"]["networks"][0]
    chamar("commands/network/set%20current", "POST", network=f"SUID:{rede_id}")
    chamar("commands/analyzer/analyze", "POST", directed="false")
    nos = chamar(f"networks/{rede_id}/tables/defaultnode/rows")
    linhas += sorted(([rede, n["name"], int(n["Degree"]), cytoscape, analyzer] for n in nos), key=lambda x: (-x[2], x[1]))
    print(rede, len(nos), "nós")

with open("includes/hubs_cytoscape.csv", "w", encoding="utf-8", newline="") as saida:
    tabela = csv.writer(saida, lineterminator="\n")
    tabela.writerow(["rede", "gene", "grau", "cytoscape", "networkanalyzer"])
    tabela.writerows(linhas)
