-- liquibase formatted sql

-- Une table ne se modifie jamais ici après son déploiement :
-- toute évolution passe par un nouveau changeset ALTER TABLE.

-- changeset finance:001-create-curated-ecritures
-- comment: Écritures comptables nettoyées
CREATE TABLE IF NOT EXISTS CURATED.ECRITURES (
    ID             NUMBER(38, 0) NOT NULL PRIMARY KEY,
    DATE_COMPTABLE DATE          NOT NULL,
    MONTANT        NUMBER(14, 2) NOT NULL,
    DEVISE         VARCHAR(3)    NOT NULL DEFAULT 'EUR'
);
