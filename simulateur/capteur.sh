id="$1"
if [ -z "$id" ]; then echo "Usage: $0 <id>"; exit 1; fi

interval_s=5
cmd_file="/tmp/sensorhub_${id}_interval"
echo "$interval_s" > "$cmd_file"

mq_pub() {
  docker exec -i mosquitto mosquitto_pub "$@"
}

mq_sub() {
  docker exec -i mosquitto mosquitto_sub "$@"
}

cleanup() {
  kill "$cmd_pid" 2>/dev/null || true
  rm -f "$cmd_file"
}
trap cleanup EXIT

mq_pub -t "sensorhub/$id/status" -m "online" -q 1 -r

(
  mq_sub -t "sensorhub/$id/cmd" -q 1 | while IFS= read -r payload; do
    new_interval=$(printf '%s\n' "$payload" | sed -n 's#.*"\?interval_s"\?[[:space:]]*:[[:space:]]*\([0-9][0-9]*\).*#\1#p')
    if [ -n "$new_interval" ] && [ "$new_interval" -ge 1 ]; then
      echo "$new_interval" > "$cmd_file"
      ts_ack=$(date -u +%FT%TZ)
      ack_json=$(printf '{"v":1,"ts":"%s","status":"applied","interval_s":%s}' "$ts_ack" "$new_interval")
      mq_pub -t "sensorhub/$id/ack" -m "$ack_json" -q 1
    fi
  done
) &
cmd_pid=$!

(
  while true; do
    if [ -r "$cmd_file" ]; then
      current_interval=$(cat "$cmd_file")
    else
      current_interval="$interval_s"
    fi
    case "$current_interval" in
      ''|*[!0-9]*) current_interval=5 ;;
    esac

    ts=$(date -u +%FT%TZ)
    temp=$((18 + RANDOM % 8))
    hum=$((40 + RANDOM % 25))
    printf '{"v":1,"ts":"%s","location":"serre-nord","temperature":%s,"humidity":%s}\n' "$ts" "$temp" "$hum"
    sleep "$current_interval"
  done
) | mq_pub -i "$id" -t "sensorhub/$id/telemetry" -l --will-topic "sensorhub/$id/status" --will-payload "offline" --will-qos 1 --will-retain