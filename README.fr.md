# Chaîne CI/CD pour Snowflake

[![English](https://img.shields.io/badge/English-read-lightgrey)](README.md) [![Français](https://img.shields.io/badge/Fran%C3%A7ais-actif-blue)](README.fr.md)

**Terraform · Liquibase · Azure DevOps · Snowflake**

Un changement proposé dans Git est contrôlé, relu, puis déployé en DEV, en PPD et en PRD, **sans qu'aucune personne n'écrive en production**.

| 3 environnements | 5 schémas par base | 20 crédits par mois au maximum | 0 droit d'écriture humain en PRD |
|:---:|:---:|:---:|:---:|
| DEV, PPD, PRD | RAW, CURATED, REFINED, REF, ADM | 10 + 5 + 5, avec arrêt automatique | seuls les comptes de service déploient |

![Pipeline complet, de DEV à PRD](docs/images/01-pipeline.png)

> Ce dépôt est la copie de présentation d'un projet personnel. Le projet vit et se déploie dans Azure DevOps. Les identifiants de comptes ont été remplacés par des valeurs fictives.

## Pourquoi ce projet

Quand chacun modifie une base de données à la main, quatre problèmes apparaissent :

- **Les environnements divergent.** Un script passe en DEV et échoue en production.
- **Personne ne sait qui a changé quoi,** ni quand, ni pourquoi.
- **Une commande lancée dans la mauvaise fenêtre** suffit à abîmer la production.
- **Les coûts ne sont pas bornés.** Une requête oubliée peut consommer sans limite.

L'objectif est de remplacer la confiance dans la mémoire des personnes par des règles que le système fait respecter.

## Comment ça marche

```mermaid
flowchart LR
    dev["Développeur<br/>VS Code"] --> pr["Pull Request<br/>Azure Repos"]
    pr --> ctrl["Contrôles<br/>format, règles, plan DEV"]
    ctrl -->|merge| d["Déployer DEV"]
    d --> p["Déployer PPD"]
    p --> a1{"Validation 1<br/>ouvre l'accès<br/>aux secrets"}
    a1 --> plan["Plan PRD"]
    plan --> a2{"Validation 2<br/>après lecture<br/>du plan"}
    a2 --> prd["Déployer PRD"]
```

Chaque outil a son domaine. La règle : **un objet, un seul propriétaire.**

| Outil | Ce qu'il gère | Dossier |
|---|---|---|
| **Terraform** | Bases, schémas, rôles, droits, warehouses, budgets | `infra-bootstrap/`, `infra-account/`, `infra/` |
| **Liquibase** | Tables, vues, fonctions, procédures, données de référence | `liquibase/` |
| **Azure DevOps** | Contrôles, ordre de déploiement, secrets, validations | `azure-pipelines*.yml`, `pipelines/` |

## Les deux pipelines

| Fichier | Nom dans Azure DevOps | Rôle |
|---|---|---|
| [`azure-pipelines-bootstrap.yml`](azure-pipelines-bootstrap.yml) | **snowflake-cicd** | Crée les bases et les schémas. Lancé à la main, rarement. |
| [`azure-pipelines.yml`](azure-pipelines.yml) | **snowflake-deploy** | Livre les droits et les objets SQL. Automatique, à chaque changement. |

![Les deux pipelines au vert dans Azure DevOps](docs/images/06-pipelines.png)

**`snowflake-cicd` prépare le terrain.** Il crée les trois bases et leurs cinq schémas, à l'identique en DEV, en PPD et en PRD. À la main, je pourrais oublier un schéma ou un réglage. Le pipeline applique chaque fois la même définition.

**`snowflake-deploy` fait vivre la plateforme.** Il tourne régulièrement : à chaque Pull Request pour contrôler, puis à chaque fusion pour déployer en DEV, en PPD, et en PRD après deux validations.

## Démonstration : ajouter une table de référence des pays

Le parcours réel d'un changement, du fichier SQL à la base.

**1. Le changement est écrit dans un fichier versionné**

```sql
-- changeset finance:20261231-create-ref-pays
CREATE TABLE IF NOT EXISTS REF.PAYS (
    CODE_ISO2      VARCHAR(2)   NOT NULL PRIMARY KEY,
    CODE_ISO3      VARCHAR(3)   NOT NULL,
    CODE_NUMERIQUE VARCHAR(3)   NOT NULL,
    NOM            VARCHAR(100) NOT NULL
);
```

**2. La Pull Request montre le changement et lance les contrôles.** Rien n'est modifié dans Snowflake à ce stade.

![Pull Request : un seul fichier modifié, 38 lignes ajoutées](docs/images/02-pull-request.png)

**3. Après le merge, le même commit part en DEV, puis en PPD.** Si un environnement échoue, les suivants ne sont pas touchés.

**4. La production attend deux validations humaines.** La première ouvre l'accès aux secrets, la seconde se donne après lecture du plan.

![Accord donné sur les secrets de production](docs/images/03-accord-prd.png)

**5. La table existe, créée par le pipeline.** Ici en PPD, où je n'ai pas le droit de créer de table.

![Contenu de REF.PAYS dans Snowflake](docs/images/04-resultat-snowflake.png)

**6. La preuve que la règle tient.** Une création de table tentée à la main en production est refusée.

![Création de table refusée en PRD : droits insuffisants](docs/images/05-refus-ecriture.png)

## Sécurité et droits

Un droit ne va jamais directement à une personne. Il est porté par un rôle d'accès, lui-même donné à un rôle métier.

```mermaid
flowchart LR
    droit["Droits sur<br/>les objets"] --> ar["Rôles d'accès<br/>AR_*"]
    ar --> fr["Rôles métier<br/>FR_*_DEVELOPER"]
    fr --> humain["Personne"]
    ar --> dep["Rôles de déploiement<br/>DEPLOY_*"]
    dep --> robot["Comptes de service<br/>SVC_*"]
```

| Environnement | Ce que peut faire un développeur |
|---|---|
| **DEV** | Tout sur les objets : créer, modifier, supprimer, exécuter |
| **PPD** | Lire, insérer et vider des données. Aucune création ni modification d'objet |
| **PRD** | Lire `CURATED`, `REFINED` et `REF`. Aucune écriture |

- **Six clés privées chiffrées :** une par outil et par environnement, stockées hors de Git.
- **L'accord de production protège le secret lui-même.** Modifier le fichier du pipeline ne suffit donc pas à contourner l'accord.
- **Le plan relu est celui qui est appliqué.** Son empreinte SHA-256 est comparée avant l'exécution. Si elle a changé, le déploiement s'arrête.
- **Les schémas sont en accès géré :** le propriétaire d'une table ne peut pas en distribuer les droits.

## Maîtrise des coûts

Chaque environnement a son warehouse et son budget mensuel, définis ensemble dans `infra-account/`.

| Seuil du budget | Action |
|---|---|
| 50 % et 80 % | Alerte |
| 90 % | Arrêt après les requêtes en cours |
| 100 % | Arrêt immédiat |

Les warehouses sont en taille XSMALL et s'arrêtent après 60 secondes d'inactivité.

## Ce que j'ai appris

- **Une protection dans Terraform ne protège que de Terraform.** Un `DROP DATABASE` lancé à la main sur PPD a réussi malgré `prevent_destroy`. La base a été recréée par le pipeline, puis j'ai retiré ce droit aux humains. La même commande est maintenant refusée.
- **Terraform et Liquibase se complètent.** Le premier décrit un état à atteindre, idéal pour les droits. Le second enregistre une suite de changements, plus sûr pour des tables qui contiennent des données.
- **Les contrôles automatiques servent aussi à leur auteur.** Ils ont arrêté un fichier SQL vide que je venais d'envoyer.

## Limites et prochaines étapes

- Ajouter des tests de données en PPD avant l'accord de production.
- Détecter chaque nuit les écarts entre le code et Snowflake.
- Tester le renouvellement des clés.
- Exiger un second relecteur, ce qui n'a pas de sens tant que je travaille seul.

## Organisation du dépôt

```text
infra-account/              warehouses et budgets
infra-bootstrap/            bases et schémas
infra/                      rôles et droits
liquibase/changelog/        tables, vues, fonctions, procédures
pipelines/                  étapes communes aux environnements
scripts/                    contrôles et lancement des outils
snowflake/                  mise en place initiale du compte
azure-pipelines.yml             contrôle puis déploiement automatique
azure-pipelines-bootstrap.yml   création des bases, lancée à la main
```

Pour comprendre le projet rapidement, commence par [`infra/locals.tf`](infra/locals.tf), qui contient toute la politique d'accès, puis [`azure-pipelines.yml`](azure-pipelines.yml).

## Auteur

**Dicken NGOLO** · [GitHub](https://github.com/D-kn)
