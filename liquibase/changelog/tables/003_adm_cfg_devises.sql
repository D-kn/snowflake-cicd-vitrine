-- liquibase formatted sql

-- changeset finance:003-create-adm-cfg-devises
-- comment: Devises acceptées par les chargements
CREATE TABLE IF NOT EXISTS ADM.CFG_DEVISES (
    DEVISE VARCHAR(3)   NOT NULL PRIMARY KEY,
    NOM    VARCHAR(100) NOT NULL,
    ACTIVE BOOLEAN      NOT NULL
);

-- Pour ajouter une devise, complète la liste : le changeset sera rejoué.
-- changeset finance:data-adm-cfg-devises runOnChange:true splitStatements:false
-- comment: Contenu de CFG_DEVISES
MERGE INTO ADM.CFG_DEVISES AS C
USING (
    SELECT COLUMN1 AS DEVISE, COLUMN2 AS NOM, COLUMN3 AS ACTIVE
    FROM VALUES
        ('EUR', 'Euro', TRUE),
        ('USD', 'Dollar américain', TRUE),
        ('GBP', 'Livre sterling', TRUE),
        ('CHF', 'Franc suisse', TRUE)
) AS S
ON C.DEVISE = S.DEVISE
WHEN MATCHED THEN UPDATE SET NOM = S.NOM, ACTIVE = S.ACTIVE
WHEN NOT MATCHED THEN INSERT (DEVISE, NOM, ACTIVE) VALUES (S.DEVISE, S.NOM, S.ACTIVE);
