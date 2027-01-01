FROM ubuntu:22.04

RUN apt-get update && apt-get install -y --no-install-recommends bash procps coreutils gawk \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app
COPY scripts/monitor.sh /app/monitor.sh
RUN chmod +x /app/monitor.sh && mkdir -p /app/logs
ENV INTERVAL_SECONDS=300
CMD ["/app/monitor.sh"]
