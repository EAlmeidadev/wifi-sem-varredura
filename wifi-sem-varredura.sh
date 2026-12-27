#!/bin/bash
# Desliga a busca automatica de redes (bgscan) enquanto QUALQUER Wi-Fi estiver conectado.
# Desconectado, o notebook continua procurando redes normalmente.
# Instalar: sudo bash wifi-sem-varredura.sh
# Desfazer: sudo bash wifi-sem-varredura.sh desfazer
set -euo pipefail
ALVO=/etc/NetworkManager/dispatcher.d/90-wifi-sem-varredura
[ "$(id -u)" -eq 0 ] || { echo "Rode com sudo."; exit 1; }
if [ "${1:-}" = "desfazer" ]; then
  rm -f "$ALVO"
  echo "Removido. Vale a partir da proxima conexao Wi-Fi."
  exit 0
fi
command -v busctl >/dev/null || { echo "Falta o busctl (systemd). Nada foi instalado."; exit 1; }
[ -d /etc/NetworkManager ] || { echo "Este sistema nao usa o NetworkManager. Nada foi instalado."; exit 1; }
TMP=$(mktemp); trap 'rm -f "$TMP"' EXIT
cat > "$TMP" <<'DISP'
#!/bin/bash
# Chamado pelo NetworkManager: $1 = interface, $2 = evento.
# Nunca devolve erro: se algo falhar, a conexao segue normal, so com a busca ligada.
IFACE="${1:-}"
[ "${2:-}" = "up" ] && [ -n "$IFACE" ] || exit 0
[ -e "${SYSNET:-/sys/class/net}/$IFACE/phy80211" ] || exit 0
S=fi.w1.wpa_supplicant1
caminho() { sed -n 's/^o "\(.*\)"$/\1/p'; }
I=$(busctl --system --timeout=5 call $S /fi/w1/wpa_supplicant1 $S GetInterface s "$IFACE" 2>/dev/null | caminho)
[ -n "$I" ] || exit 0
N=$(busctl --system --timeout=5 get-property $S "$I" $S.Interface CurrentNetwork 2>/dev/null | caminho)
[ -n "$N" ] && [ "$N" != "/" ] || exit 0
if busctl --system --timeout=5 set-property $S "$N" $S.Network Properties 'a{sv}' 1 bgscan s "" 2>/dev/null; then
  logger -t wifi-sem-varredura "busca automatica desligada em $IFACE"
else
  logger -t wifi-sem-varredura "nao foi possivel desligar a busca em $IFACE"
fi
exit 0
DISP
bash -n "$TMP"
install -D -o root -g root -m 0755 "$TMP" "$ALVO"
echo "Instalado."
INICIO=$(date '+%Y-%m-%d %H:%M:%S')
for d in /sys/class/net/*/phy80211; do
  [ -e "$d" ] || continue
  "$ALVO" "$(basename "$(dirname "$d")")" up
done
sleep 1
RESULTADO=$(journalctl -t wifi-sem-varredura --since "$INICIO" --no-pager -q -o cat || true)
if [ -n "$RESULTADO" ]; then
  echo "$RESULTADO"
else
  echo "Nenhum Wi-Fi conectado pelo wpa_supplicant agora. Conecte e confira com: journalctl -t wifi-sem-varredura"
fi
