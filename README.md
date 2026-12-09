Etape 1 - Concevoir l'arborescence des topics (07.A)

1.  Question: Pourquoi mettre le lieu de l'objet (« salon », « serre nord ») dans le payload plutôt que dans le topic ?
    Réponse: Le lieu d'un capteur peut changer si l'objet est déplacé, alors que l'identifiant de l'objet reste stable. Placer le lieu dans le payload évite de modifier l'adresse du topic et de casser les abonnements existants lorsqu'un objet change de pièce ou de serre.

2.  Question: Que reçoit le terminal 1 dans l'expérience ci-dessus ? Pourquoi pas le message status ?
    Réponse: Le terminal 1 reçoit uniquement les deux messages serre/device-01/telemetry ({"temperature": 21.5}) et serre/device-02/telemetry ({"temperature": 19.0}). Le message serre/device-02/status n'est pas reçu car le filtre serre/+/telemetry impose telemetry comme troisième niveau de topic.

3.  Question: Pourquoi un objet ne doit-il jamais publier sur cmd ?
    Réponse: Le topic cmd est réservé au sens application -> objet pour envoyer des ordres vers l'objet. Si un objet publiait dessus, il créerait de la confusion sur le sens des flux et risquerait de déclencher ou perturber d'autres objets ou abonnés écoutant les commandes.

4.  Question: Quelle est la différence entre + et # (vus en séance 06) ? Donnez un exemple de filtre pour chacun.
    Réponse: + remplace un seul niveau (par exemple serre/+/telemetry), alors que # remplace zéro, un ou plusieurs niveaux de topic.
