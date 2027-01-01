-- liquibase formatted sql

-- runOnChange : si ce fichier change, la vue est recréée au déploiement suivant.

-- changeset finance:view-curated-v-ecritures runOnChange:true
-- comment: Total des écritures par jour et par devise
CREATE OR REPLACE VIEW CURATED.V_ECRITURES AS
SELECT
    DATE_COMPTABLE,
    DEVISE,
    COUNT(*)     AS NB_ECRITURES,
    SUM(MONTANT) AS MONTANT_TOTAL
FROM CURATED.ECRITURES
GROUP BY DATE_COMPTABLE, DEVISE;
