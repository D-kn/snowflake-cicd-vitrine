-- liquibase formatted sql

-- changeset finance:002-create-raw-ecritures
-- comment: Écritures brutes, tout en texte comme dans le fichier source
CREATE TABLE IF NOT EXISTS RAW.ECRITURES (
    ID             VARCHAR,
    DATE_COMPTABLE VARCHAR,
    MONTANT        VARCHAR,
    DEVISE         VARCHAR,
    CHARGE_LE      TIMESTAMP_NTZ NOT NULL DEFAULT CURRENT_TIMESTAMP()::TIMESTAMP_NTZ
);
