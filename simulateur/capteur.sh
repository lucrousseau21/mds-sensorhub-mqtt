id="$1"
if [ -z "$id" ]; then echo "Usage: $0 <id>"; exit 1; fi

mq_pub() {
  docker exec -i mosquitto mosquitto_pub "$@"
}

mq_pub -t "sensorhub/$id/status" -m "online" -q 1 -r

(
  while true; do
    ts=$(date -u +%FT%TZ)
    temp=$((18 + RANDOM % 8))
    hum=$((40 + RANDOM % 25))
    printf '{"v":1,"ts":"%s","location":"serre-nord","temperature":%s,"humidity":%s}\n' "$ts" "$temp" "$hum"
    sleep 5
  done
) | mq_pub -i "$id" -t "sensorhub/$id/telemetry" -l --will-topic "sensorhub/$id/status" --will-payload "offline" --will-qos 1 --will-retain