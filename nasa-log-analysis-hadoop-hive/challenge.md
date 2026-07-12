## Difficultés techniques rencontrées et résolues

- **SerDe introuvable** (`ClassNotFoundException: RegexSerDe`) : la version
  `hive.contrib.serde2.RegexSerDe` nécessite un JAR externe non chargé par
  défaut sur ce cluster EMR. Résolu en utilisant la version native
  `hive.serde2.RegexSerDe`, incluse dans le coeur de Hive.

- **Contrainte de typage du SerDe** : RegexSerDe (version contrib) n'accepte
  que des colonnes STRING, y compris pour des champs numeriques comme
  `status`. Solution : declaration en STRING + conversion via CAST() dans
  les requetes necessitant un tri/comparaison numerique.

- **LOAD DATA vs LOCATION** : choix de LOAD DATA LOCAL INPATH plutot que
  LOCATION externe, pour un chargement explicite depuis le disque local
  du noeud maitre vers HDFS.