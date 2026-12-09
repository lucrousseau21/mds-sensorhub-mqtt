# SensorHub MQTT

## Étape 1 — Concevoir l'arborescence des topics (07.A)

1. **Question :** Pourquoi mettre le lieu de l'objet (« salon », « serre nord ») dans le payload plutôt que dans le topic ?

   **Réponse :** Le lieu d'un capteur peut changer si l'objet est déplacé, alors que l'identifiant de l'objet reste stable. Placer le lieu dans le payload évite de modifier l'adresse du topic et de casser les abonnements existants lorsqu'un objet change de pièce ou de serre.

2. **Question :** Que reçoit le terminal 1 dans l'expérience ci-dessus ? Pourquoi pas le message `status` ?

   **Réponse :** Le terminal 1 reçoit uniquement les deux messages `serre/device-01/telemetry` (`{"temperature": 21.5}`) et `serre/device-02/telemetry` (`{"temperature": 19.0}`). Le message `serre/device-02/status` n'est pas reçu car le filtre `serre/+/telemetry` impose `telemetry` comme troisième niveau de topic.

3. **Question :** Pourquoi un objet ne doit-il jamais publier sur `cmd` ?

   **Réponse :** Le topic `cmd` est réservé au sens application → objet pour envoyer des ordres vers l'objet. Si un objet publiait dessus, il créerait de la confusion sur le sens des flux et risquerait de déclencher ou perturber d'autres objets ou abonnés écoutant les commandes.

4. **Question :** Quelle est la différence entre `+` et `#` (vus en séance 06) ? Donnez un exemple de filtre pour chacun.

   **Réponse :** `+` remplace un seul niveau (par exemple `serre/+/telemetry`), alors que `#` remplace zéro, un ou plusieurs niveaux de topic (par exemple `serre/#`).

## Étape 2 — Écrire le contrat de messages (07.B)

5. **Question :** `{"t": "21,5"}` est du JSON valide, et le broker l'a accepté. En quoi ne respecte-t-il pas le contrat, et qui doit le détecter ?

   **Réponse :** Le champ `t` est une chaîne de caractères alors qu'il devrait être un nombre. La virgule comme séparateur décimal n'est pas conforme à la norme JSON (qui utilise le point). C'est l'application qui doit le détecter.

6. **Question :** Pourquoi le champ `ts` est-il écrit par l'objet et non par l'application à la réception ? Donnez un scénario concret où la différence se voit.

   **Réponse :** La date de mesure (`ts`) doit venir de l'objet car la réception n'est pas la mesure, à condition que l'horloge de l'objet soit juste. Par exemple, si un capteur perd le réseau pendant 20 minutes, garde 4 mesures en mémoire et les envoie d'un coup au retour du réseau, `ts` garde l'heure réelle de chaque mesure au lieu de leur donner à toutes l'heure d'arrivée.

7. **Question :** À quoi sert le champ `v` du payload ?

   **Réponse :** Le champ `v` indique la version du format du payload pour faire évoluer le contrat sans casser les applications déjà installées.

8. **Question :** Pour des capteurs LoRaWAN qui envoient une mesure par heure sur un réseau facturé à l'octet, choisiriez-vous JSON ou binaire ? Pourquoi ?

   **Réponse :** Il vaut mieux choisir un format binaire (comme Protobuf) plutôt que JSON, car il est beaucoup plus léger (environ 15 octets contre environ 70 octets) quand chaque octet coûte cher.

## Étape 3 — Fiabiliser la livraison (07.C)

- **Preuves 1 :** [https://drive.google.com/drive/folders/1Bm0...zMdl7lvesV?usp=sharing](https://drive.google.com/drive/folders/1Bm0rkcHYMD06zgUninLIBpzMdl7lvesV?usp=sharing)
- **Preuves 2 :** [https://drive.google.com/file/d/1X...0fZueTc/view?usp=sharing](https://drive.google.com/file/d/1Xox8ZxBzHinxE7kkhX-Ifbepo0fZueTc/view?usp=sharing)

9. **Question :** Pourquoi QoS 1 impose-t-il de tolérer les doublons ? Quelle formulation de commande est tolérante : « monter de 1 °C » ou « régler à 20 °C » ?

   **Réponse :** En QoS 1, si l'accusé de réception n'est pas reçu à temps, le message peut être renvoyé, ce qui crée des doublons. « Régler à 20 °C » est tolérante aux doublons car la cible reste 20 °C, contrairement à « monter de 1 °C » qui ferait passer à 21 °C puis 22 °C.

10. **Question :** Pourquoi le statut `online` est-il publié en retenu, alors qu'un flux de mesures ne l'est généralement pas ?

    **Réponse :** Le statut `online` est publié en retenu pour qu'un nouvel abonné sache immédiatement si l'objet est en ligne à l'ouverture. Un flux de mesures n'est généralement pas retenu car une ancienne mesure ne représente pas l'état actuel et un nouvel abonné attend un flux continu plutôt qu'une valeur figée.

11. **Question :** Le testament se déclenche-t-il quand un objet se déconnecte proprement ? Que doit alors publier l'objet lui-même ?

    **Réponse :** Non, le testament ne se déclenche pas lors d'une déconnexion propre (`Ctrl+D`), car la session se ferme normalement. L'objet doit alors publier lui-même `offline` sur son topic de statut avant de se déconnecter.

12. **Question :** Dans quel cas une mesure de température peut-elle rester en QoS 0 sans conséquence ?

    **Réponse :** Une mesure de température peut rester en QoS 0 lorsqu'elle est envoyée fréquemment et qu'une perte ponctuelle n'est pas critique, car une nouvelle mesure arrivera bientôt.

## Étape 5 — Mini-projet : une mini-flotte simulée à la main

- **Preuves 3 :** [https://drive.google.com/file/d/14n5...yn3/view?usp=sharing](https://drive.google.com/file/d/14n5jmsLyykmUQViy0cAUdSiBKZZsiyn3/view?usp=sharing)
- **Preuves 4 :** (Pas réalisé jusqu'au bout mais voici l'avancement) [https://drive.google.com/drive/folders/1Od5yPlVP...IrW?usp=sharing](https://drive.google.com/drive/folders/1Od5yPlVPeYiY6wvg9vP24XWtrvSpUIrW?usp=sharing)
