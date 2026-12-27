FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends \
      netbase nfs-ganesha nfs-ganesha-mem rpcbind util-linux \
    && getent services sunrpc/tcp >/dev/null \
    && rm -rf /var/lib/apt/lists/*
COPY ganesha.conf entrypoint.sh /fixture/
ENTRYPOINT ["/bin/sh", "/fixture/entrypoint.sh"]
