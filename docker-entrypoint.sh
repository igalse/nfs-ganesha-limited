#!/usr/bin/env bash
set -euo pipefail

: "${GANESHA_LOGFILE:=/var/log/ganesha/ganesha.log}"
: "${GANESHA_CONFFILE:=/etc/ganesha/ganesha.conf}"
: "${GANESHA_OPTIONS:=-N NIV_EVENT}"
: "${GANESHA_EPOCH:=}"
: "${GANESHA_LIBPATH:=/usr/lib/x86_64-linux-gnu}"

rpc_init() {
  # Start supporting rpc related daemons where present
  # rpcbind (portmapper)
  (rpcbind || systemctl start rpcbind || true) 2>/dev/null || true
  # idmap for v4
  (rpc.idmapd || true) 2>/dev/null || true
  # statd (optional for NLM)
  (rpc.statd -L || true) 2>/dev/null || true
}

ensure_config() {
  if [[ ! -f "$GANESHA_CONFFILE" ]]; then
    if [[ -f /etc/ganesha/ganesha.conf ]]; then
      :
    elif [[ -f /etc/ganesha/ganesha.conf.example ]]; then
      cp /etc/ganesha/ganesha.conf.example /etc/ganesha/ganesha.conf
      echo "[docker-entrypoint] Installed default ganesha.conf" >&2
    else
      cat >&2 <<'EOF'
[ERROR] No ganesha.conf provided. Mount one into /etc/ganesha.
Minimal example:
NFS_Core_Param { NFS_Port = 2049; }
EXPORT { Export_Id = 1; Path = /export; Pseudo = /export; Access_Type = RW; Squash = No_root_squash; Protocols = 3,4; Transports = TCP; FSAL { Name = VFS; } }
EOF
      exit 1
    fi
  fi
}

case "${1:-server}" in
  shell)
    exec /bin/bash
    ;;
  server)
    ensure_config
    rpc_init
    export LD_LIBRARY_PATH="$GANESHA_LIBPATH:${LD_LIBRARY_PATH:-}"
    echo "[docker-entrypoint] Starting ganesha.nfsd with config $GANESHA_CONFFILE" >&2
    exec /usr/bin/ganesha.nfsd -F -L "$GANESHA_LOGFILE" -f "$GANESHA_CONFFILE" $GANESHA_OPTIONS $GANESHA_EPOCH
    ;;
  *)
    exec "$@"
    ;;
 esac
