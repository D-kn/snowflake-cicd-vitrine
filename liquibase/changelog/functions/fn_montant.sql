-- liquibase formatted sql

-- changeset finance:fn-adm-fn-montant runOnChange:true splitStatements:false stripComments:false
CREATE OR REPLACE FUNCTION ADM.FN_MONTANT(VALEUR VARCHAR)
RETURNS NUMBER(14, 2)
LANGUAGE SQL
COMMENT = 'Convertit 1 234,56 en 1234.56 ; renvoie NULL si la valeur est invalide'
AS
$$
    TRY_TO_DECIMAL(REPLACE(REPLACE(VALEUR, ' ', ''), ',', '.'), 14, 2)
$$;
