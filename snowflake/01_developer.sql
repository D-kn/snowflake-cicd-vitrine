-- Compte développeur humain, séparé du compte administrateur.
-- À exécuter une fois dans Snowsight avec ACCOUNTADMIN. Relançable sans danger.
-- Aucun mot de passe ici : il se choisit avec le lien affiché par la dernière commande.
USE ROLE USERADMIN;

CREATE USER IF NOT EXISTS DEV_USER
  TYPE = PERSON
  DEFAULT_ROLE = FR_DEV_FINANCE_DEVELOPER      -- rôle créé et attribué par Terraform (infra)
  DEFAULT_WAREHOUSE = WH_DEV_FINANCE
  DEFAULT_SECONDARY_ROLES = ()                 -- un seul rôle, donc un seul environnement à la fois
  COMMENT = 'Développeur humain : DEV et PPD, aucun accès PRD';

-- Affiche un lien à usage unique pour choisir le mot de passe
ALTER USER DEV_USER RESET PASSWORD;
