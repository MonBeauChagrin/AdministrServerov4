\# ЛР3 — eBPF счётчик → Prometheus → Grafana



Счётчик вызовов `clone()` из ЛР2 превращается в метрику Prometheus

через штатный \*\*textfile collector\*\* `node\_exporter` и отображается в Grafana.



\## Установка на хост (Linux)



1\. Установить `bpftrace` и `node\_exporter`:

&#x20;  # Debian/Ubuntu

&#x20;  sudo apt install bpftrace prometheus-node-exporter

&#x20;  # RHEL/Fedora

&#x20;  sudo dnf install bpftrace golang-github-prometheus-node-exporter



Скопировать скрипт и юниты:



sudo cp host/ebpf\_clone\_metric.sh /usr/local/bin/

sudo chmod +x /usr/local/bin/ebpf\_clone\_metric.sh

sudo cp host/ebpf-clone-metric.service /etc/systemd/system/

sudo cp host/ebpf-clone-metric.timer /etc/systemd/system/



Включить textfile collector у node\_exporter.

Отредактировать /etc/default/prometheus-node-exporter (Debian) или systemd unit:

ARGS="--collector.textfile.directory=/var/lib/node\_exporter/textfile\_collector"



И перезапустить:

sudo mkdir -p /var/lib/node\_exporter/textfile\_collector

sudo systemctl restart prometheus-node-exporter



Запустить таймер:

sudo systemctl daemon-reload

sudo systemctl enable --now ebpf-clone-metric.timer



Проверить, что метрика появилась:

sleep 20

curl -s http://localhost:9100/metrics | grep ebpf\_clone\_total



Запуск Prometheus + Grafana

docker compose up -d

Prometheus: http://localhost:9090



Grafana: http://localhost:3000 (admin / admin)



Дашборд LR3 eBPF clone counter уже должен быть в списке (provisioning).



Проверка end-to-end

Открыть дашборд в Grafana.

Создать нагрузку короткоживущими процессами:

bash

timeout 30 bash -c 'while true; do /bin/true; done'

На графике rate(ebpf\_clone\_total\[1m]) должна подняться линия.

Панель «clone() за последнее окно» покажет текущее значение.

