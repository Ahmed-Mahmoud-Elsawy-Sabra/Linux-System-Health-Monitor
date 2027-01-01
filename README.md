# Linux System Health Monitor

Small Bash-based tool for sampling host/container CPU, memory, and root filesystem usage. Results go to a text log, with separate threshold alerts.

## Run

```bash
docker build -t linux-health-monitor .
docker run --rm --name health-monitor -v "$(pwd)/logs:/app/logs" linux-health-monitor
```

By default the container records a sample every **300 seconds (5 minutes)**. A single sample can be collected with:

```bash
docker run --rm -v "$(pwd)/logs:/app/logs" linux-health-monitor /app/monitor.sh --once
```

Environment variables: `CPU_THRESHOLD=80`, `MEM_THRESHOLD=80`, `DISK_THRESHOLD=85`, `INTERVAL_SECONDS=300`, and `LOG_DIR=/app/logs`.

Logs are written to `logs/health.log` and `logs/alerts.log` on the mounted volume. Run `bash tests/smoke.sh` on Linux to check one-shot logging, alerts and invalid settings. CI runs the smoke test, builds the Docker image and checks container execution; it does not publish the image.

## Notes

CPU load is calculated from two `/proc/stat` samples taken one second apart. Memory comes from `free`; disk use comes from `df -P /`. In a Docker container, CPU and memory measurements may reflect the host or container namespace depending on runtime configuration. This is a learning/operations utility, not a replacement for Prometheus or production alerting.
