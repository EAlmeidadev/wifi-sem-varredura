# Wi-Fi sem varredura

## 🇺🇸 English

A small **Bash** script that removes the periodic latency spikes some Linux laptops get on Wi-Fi when the signal is weak.

> **Status:** early version, confirmed on one machine so far: KDE neon (Ubuntu 24.04 base), NetworkManager 1.46, wpa_supplicant 2.10 and a Realtek RTL8852BE. Reports from other systems are welcome in the issues.

## The problem

While connected, NetworkManager tells `wpa_supplicant` to look for a better access point in the background (`bgscan`). When the signal is below about -70 dBm, this happens **every 30 seconds**. During each scan the card leaves your channel for a few seconds, and the ping jumps.

Measured on a laptop with a Realtek RTL8852BE, on 5 GHz at about -74 dBm, 300 pings to the router:

| | Background scan on | Background scan off |
|---|---|---|
| Average | 6.9 ms | 1.7 ms |
| Worst spike | 205 ms | 8 ms |

In this test the scan was turned off by pinning the network to one access point. The script turns off the same scan without pinning anything. To confirm it, the scan was forced to run about every 12 seconds and then the script was run, 36 seconds each: scans went from 2 to 0, the average from 12.3 to 1.4 ms and the worst spike from 118 to 4 ms.

## Do I have this problem?

Check whether the background scan is on:

```bash
journalctl -u NetworkManager | grep bgscan | tail -1
```

Then run these in two terminals. If the spikes line up with `scan started`, this script is for you:

```bash
ping "$(ip route | awk '/^default/{print $3; exit}')"
iw event -t
```

## Requirements

* Linux with `systemd` and NetworkManager, using `wpa_supplicant` (not `iwd`);
* Superuser (`sudo`) privileges.

## Usage

```bash
git clone https://github.com/EAlmeidadev/wifi-sem-varredura.git
cd wifi-sem-varredura
sudo ./wifi-sem-varredura.sh
```

If a Wi-Fi network is connected, it should print `busca automatica desligada em <interface>` ("automatic scan turned off"). It stays active after a reboot.

To undo:

```bash
sudo ./wifi-sem-varredura.sh desfazer
```

## How it works

It installs a NetworkManager dispatcher script in `/etc/NetworkManager/dispatcher.d/90-wifi-sem-varredura`. Whenever a Wi-Fi network connects, it clears the `bgscan` option of that connection through D-Bus, without reconnecting. When you are disconnected, Linux looks for networks as usual.

## Limitations

* In places with several access points, the laptop may stay on the one it first connected to until the signal is lost;
* Scans requested by other programs still happen, such as the KDE network panel while it is open;
* It does not improve a weak signal or fix a faulty router.

---

## 🇧🇷 Português

Um script pequeno em **Bash** que elimina os picos periódicos de latência que alguns notebooks com Linux têm no Wi-Fi quando o sinal é fraco.

> **Situação:** versão inicial, confirmada em uma máquina até agora: KDE neon (base Ubuntu 24.04), NetworkManager 1.46, wpa_supplicant 2.10 e placa Realtek RTL8852BE. Relatos de outros sistemas são bem-vindos nas issues.

## O problema

Durante a conexão, o NetworkManager manda o `wpa_supplicant` procurar um ponto de acesso melhor em segundo plano (`bgscan`). Com sinal abaixo de uns -70 dBm, isso acontece **a cada 30 segundos**. Em cada busca, a placa sai do seu canal por alguns segundos e o ping dispara.

Medido em um notebook com Realtek RTL8852BE, no 5 GHz com cerca de -74 dBm, com 300 pings até o roteador:

| | Com a busca | Sem a busca |
|---|---|---|
| Média | 6,9 ms | 1,7 ms |
| Pior pico | 205 ms | 8 ms |

Nesse teste, a busca foi desligada prendendo a rede a um ponto de acesso. O script desliga a mesma busca sem prender nada. Para confirmar, a busca foi forçada a rodar a cada 12 segundos, mais ou menos, e depois o script foi executado, com 36 segundos em cada caso: as buscas foram de 2 para 0, a média de 12,3 para 1,4 ms e o pior pico de 118 para 4 ms.

## Eu tenho esse problema?

Veja se a busca em segundo plano está ligada:

```bash
journalctl -u NetworkManager | grep bgscan | tail -1
```

Depois rode estes em dois terminais. Se os picos coincidirem com `scan started`, este script é para você:

```bash
ping "$(ip route | awk '/^default/{print $3; exit}')"
iw event -t
```

## Requisitos

* Linux com `systemd` e NetworkManager, usando `wpa_supplicant` (não `iwd`);
* Permissão de superusuário (`sudo`).

## Uso

```bash
git clone https://github.com/EAlmeidadev/wifi-sem-varredura.git
cd wifi-sem-varredura
sudo ./wifi-sem-varredura.sh
```

Se houver um Wi-Fi conectado, deve aparecer `busca automatica desligada em <interface>`. Continua valendo depois de reiniciar.

Para desfazer:

```bash
sudo ./wifi-sem-varredura.sh desfazer
```

## Como funciona

Ele instala um script do NetworkManager em `/etc/NetworkManager/dispatcher.d/90-wifi-sem-varredura`. Sempre que um Wi-Fi conecta, o script limpa a opção `bgscan` daquela conexão por D-Bus, sem reconectar. Desconectado, o Linux procura redes normalmente.

## Limitações

* Em lugares com vários pontos de acesso, o notebook pode ficar no primeiro em que conectou até perder o sinal;
* Buscas pedidas por outros programas continuam, como a do painel de redes do KDE enquanto está aberto;
* Não melhora sinal fraco nem conserta roteador com defeito.
