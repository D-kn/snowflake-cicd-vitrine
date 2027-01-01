-- liquibase formatted sql

-- changeset finance:20261231-create-ref-pays
-- comment: Référentiel des pays, codes ISO 3166-1
CREATE TABLE IF NOT EXISTS REF.PAYS (
    CODE_ISO2      VARCHAR(2)   NOT NULL PRIMARY KEY,
    CODE_ISO3      VARCHAR(3)   NOT NULL,
    CODE_NUMERIQUE VARCHAR(3)   NOT NULL,
    NOM            VARCHAR(100) NOT NULL
);

-- Pour ajouter un pays, complète la liste : le changeset sera rejoué.
-- changeset finance:data-ref-pays runOnChange:true splitStatements:false
-- comment: Contenu de REF.PAYS
MERGE INTO REF.PAYS AS C
USING (
    SELECT COLUMN1 AS CODE_ISO2, COLUMN2 AS CODE_ISO3, COLUMN3 AS CODE_NUMERIQUE, COLUMN4 AS NOM
    FROM VALUES
        ('FR', 'FRA', '250', 'France'),
        ('BE', 'BEL', '056', 'Belgique'),
        ('CH', 'CHE', '756', 'Suisse'),
        ('LU', 'LUX', '442', 'Luxembourg'),
        ('DE', 'DEU', '276', 'Allemagne'),
        ('ES', 'ESP', '724', 'Espagne'),
        ('IT', 'ITA', '380', 'Italie'),
        ('PT', 'PRT', '620', 'Portugal'),
        ('GB', 'GBR', '826', 'Royaume-Uni'),
        ('US', 'USA', '840', 'États-Unis'),
        ('CA', 'CAN', '124', 'Canada'),
        ('CM', 'CMR', '120', 'Cameroun'),
        ('CI', 'CIV', '384', 'Côte d''Ivoire'),
        ('SN', 'SEN', '686', 'Sénégal'),
        ('MA', 'MAR', '504', 'Maroc')
) AS S
ON C.CODE_ISO2 = S.CODE_ISO2
WHEN MATCHED THEN UPDATE SET CODE_ISO3 = S.CODE_ISO3, CODE_NUMERIQUE = S.CODE_NUMERIQUE, NOM = S.NOM
WHEN NOT MATCHED THEN INSERT (CODE_ISO2, CODE_ISO3, CODE_NUMERIQUE, NOM)
    VALUES (S.CODE_ISO2, S.CODE_ISO3, S.CODE_NUMERIQUE, S.NOM);