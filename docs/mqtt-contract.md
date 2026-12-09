# Contrat MQTT — SensorHub

## 1. Échanges et sens des flux

### Télémétrie (`telemetry`)

- **Sens :** objet → application
- **Qui publie :** chaque capteur envoie périodiquement ses mesures (température, humidité, etc.).
- **Qui écoute :** l'application / le superviseur s'abonne pour lire les mesures.

### Statut (`status`)

- **Sens :** objet → application _(et le broker publie le testament `offline` à la place de l'objet en cas de coupure brutale)_.
- **Qui publie :** le capteur annonce `online` à la connexion (et `offline` si coupure propre), ou le broker publie le testament `offline`.
- **Qui écoute :** l'application / le superviseur s'abonne pour savoir quels capteurs sont en ligne ou hors ligne.

### Commande (`cmd`)

- **Sens :** application → objet
- **Qui publie :** l'application / le superviseur envoie un ordre vers un capteur précis (par exemple changer la fréquence de mesure ou un seuil/cible).
- **Qui écoute :** le capteur concerné s'abonne à son topic de commande pour recevoir les ordres qui lui sont destinés.

### Accusé (`ack`)

- **Sens :** objet → application
- **Qui publie :** le capteur confirme qu'il a bien reçu et appliqué la commande.
- **Qui écoute :** l'application / le superviseur s'abonne pour vérifier que la commande a bien été prise en compte.

## 2. Gabarit de topics

Gabarit unique : `sensorhub/{id-objet}/{type-de-message}` (minuscules, sans espace, sans accent, sans `/` initial, avec un identifiant d'objet stable ; le lieu est placé dans le payload plutôt que dans le topic).

- Un seul abonnement `sensorhub/+/telemetry` permet de recevoir les mesures de tous les capteurs.
- L'abonnement `sensorhub/+/status` avec messages retenus permet de connaître l'état actuel des capteurs dès la connexion sans les attendre tous.

## 3. Tableau du contrat

| Topic                            | Sens                | QoS | Retenu | Exemple de payload                                                                                      |
| -------------------------------- | ------------------- | --- | ------ | ------------------------------------------------------------------------------------------------------- |
| `sensorhub/{id-objet}/telemetry` | objet → application | 0   | Non    | `{"v": 1, "ts": "2026-12-09T14:30:00Z", "location": "serre-nord", "temperature": 21.5, "humidity": 48}` |
| `sensorhub/{id-objet}/status`    | objet → application | 1   | Oui    | `online` _(ou `offline`)_                                                                               |
| `sensorhub/{id-objet}/cmd`       | application → objet | 1   | Non    | `{"v": 1, "ts": "2026-12-09T14:31:00Z", "interval_s": 5}`                                               |
| `sensorhub/{id-objet}/ack`       | objet → application | 1   | Non    | `{"v": 1, "ts": "2026-12-09T14:31:01Z", "status": "applied", "interval_s": 5}`                          |

## 4. Justification par topic

- **`sensorhub/{id-objet}/telemetry` :** QoS 0 suffit pour un flux de mesures régulier où la mesure suivante arrive bientôt, et le message n'est pas retenu afin de ne pas diffuser une vieille valeur comme état courant.
- **`sensorhub/{id-objet}/status` :** QoS 1 et retenu garantissent la livraison fiable des changements d'état et l'affichage immédiat du dernier statut (`online` ou `offline`) aux nouveaux abonnés.
- **`sensorhub/{id-objet}/cmd` :** QoS 1 fiabilise l'envoi d'une commande tout en restant plus léger que la QoS 2, sans retenu pour éviter de rejouer une ancienne consigne à un nouvel abonné.
- **`sensorhub/{id-objet}/ack` :** QoS 1 assure la réception de la confirmation d'exécution côté application, sans retenu car il s'agit d'un événement ponctuel lié à une commande.

## 5. Commandes de vérification (statut retenu et testament)

### Statut retenu (`-r` et `-n -r`)

```bash
# 1. Publier un statut retenu en QoS 1
mq mosquitto_pub -t sensorhub/thermo-01/status -m online -q 1 -r

# 2. S'abonner ensuite : le statut retenu arrive immédiatement
mq mosquitto_sub -t 'sensorhub/+/status' -v

# 3. Effacer le message retenu
mq mosquitto_pub -t sensorhub/thermo-01/status -n -r
```

### Testament (`--will-*`)

On vérifie qu'un objet connecté avec un testament `offline` retenu déclenche `offline` dès une coupure brutale (`pkill -9`), contrairement à une fermeture propre.

```bash
# Terminal 1 : observer les statuts
mq mosquitto_sub -t 'sensorhub/+/status' -v

# Terminal 2 : publier online en retenu puis maintenir une connexion avec testament
mq mosquitto_pub -t sensorhub/thermo-01/status -m online -q 1 -r
mq mosquitto_pub -i thermo-01 -t sensorhub/thermo-01/telemetry -l \
  --will-topic sensorhub/thermo-01/status \
  --will-payload offline \
  --will-qos 1 \
  --will-retain

# Terminal 3 : couper brutalement le client dans le conteneur
mq pkill -9 mosquitto_pub
```
