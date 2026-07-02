#!/bin/bash

# Script avançado de reconhecimento completo
# Uso: ./advanced_recon.sh dominio.com

DOMINIO=$1

if [ -z "$DOMINIO" ]; then
    echo "Uso: $0 dominio.com"
    exit 1
fi

echo "[+] Dominio alvo: $DOMINIO"
echo

mkdir -p recon_results
cd recon_results

# 1. Resolver IP principal
echo "[1] Resolvendo IP do domínio principal..."
dig +short $DOMINIO | tee ip_principal.txt
echo

# 2. Enumerar subdomínios com subfinder
echo "[2] Subfinder - Subdomínios..."
subfinder -d $DOMINIO -silent -o subdominios.txt
echo "[+] Subdomínios encontrados: $(wc -l < subdominios.txt)"
echo

# 3. Httpx - testar subdomínios ativos
echo "[3] Httpx - Subdomínios ativos com IP, status e título..."
cat subdominios.txt | httpx -silent -sc -title -ip -o ativos.txt
cat ativos.txt
echo

# 4. Resolução reversa
echo "[4] Resolução reversa dos IPs ativos..."
mkdir -p reverse
cat ativos.txt | awk '{print $1}' | while read url; do
    ip=$(echo $url | sed -E 's#https?://([^/:]+).*#\1#')
    echo "[*] $ip:" >> reverse/reverse.txt
    host $ip >> reverse/reverse.txt
done
echo "[-] Resultado da resolução reversa salvo em reverse/reverse.txt"
echo

# 5. Scan rápido de portas TCP comuns com nmap
echo "[5] Scan rápido de portas TCP (80,443,22,21,25,3306,8080)..."
mkdir -p nmap_scans
cat ativos.txt | awk '{print $1}' | while read url; do
    ip=$(echo $url | sed -E 's#https?://([^/:]+).*#\1#')
    echo "[*] Nmap scan: $ip"
    nmap -Pn -p 80,443,22,21,25,3306,8080 -oN nmap_scans/nmap_$ip.txt $ip
done
echo

# 6. Dig TXT e MX
echo "[6] Consultando registros DNS TXT e MX..."
dig +short $DOMINIO TXT > dns_txt.txt
dig +short $DOMINIO MX > dns_mx.txt
echo "[-] Resultados salvos em dns_txt.txt e dns_mx.txt"
echo

# 7. Extração de subdomínios via certificados SSL (crt.sh)
echo "[7] Coletando subdomínios via crt.sh..."
curl -s "https://crt.sh/?q=%25.$DOMINIO&output=json" \
| jq -r '.[].name_value' | sed 's/\*\.//g' | sort -u > crtsh_subdomains.txt
echo "[+] Subdomínios encontrados via crt.sh: $(wc -l < crtsh_subdomains.txt)"
echo

echo "[+] Reconhecimento avançado concluído!"
echo "Todos os resultados estão na pasta recon_results/"