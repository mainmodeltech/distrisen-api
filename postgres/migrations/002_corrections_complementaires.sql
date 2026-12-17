-- ============================================================
-- DISTRISEN S.A. — Migration 002 (complémentaire, optionnelle)
-- Incohérences trouvées lors de l'analyse du code, NON listées
-- dans le rapport initial. À exécuter après la 001.
--
--   docker-compose exec -T postgres psql -U distrisen_admin -d distrisen_db \
--     < postgres/migrations/002_corrections_complementaires.sql
-- ============================================================

BEGIN;

-- ── A. Statut des réclamations cohérent avec la date de résolution
-- Avant : statut tiré au hasard indépendamment de la date, donc des
-- réclamations 'ouverte' avec date de résolution et des 'résolue' sans.
UPDATE reclamations
SET    statut = CASE WHEN RANDOM() < 0.5 THEN 'résolue' ELSE 'fermée' END
WHERE  date_resolution IS NOT NULL
  AND  statut IN ('ouverte','en_cours');

UPDATE reclamations
SET    statut = CASE WHEN RANDOM() < 0.5 THEN 'ouverte' ELSE 'en_cours' END
WHERE  date_resolution IS NULL
  AND  statut IN ('résolue','fermée');

-- ── B. Codes régions de stocks_mouvements alignés sur le référentiel
-- Avant : KL, SD, TB, KD, ZIG (codes absents de dim_regions / fact_ventes).
UPDATE stocks_mouvements SET region_code = 'KO' WHERE region_code = 'KL';   -- Kaolack
UPDATE stocks_mouvements SET region_code = 'DI' WHERE region_code = 'SD';   -- Diourbel
UPDATE stocks_mouvements SET region_code = 'DI' WHERE region_code = 'TB';   -- Touba (région de Diourbel)
UPDATE stocks_mouvements SET region_code = 'ZG' WHERE region_code = 'ZIG';  -- Ziguinchor
-- Kolda (KD) n'existe pas dans le référentiel du rapport.
-- ⚠️ À VALIDER selon la nouvelle dim_regions : si KD y figure, supprimer cette ligne.
UPDATE stocks_mouvements SET region_code = 'LO' WHERE region_code = 'KD';

-- ── C. Montant des retours = quantité x prix de vente
-- Avant : montant aléatoire (500–15 500 XOF) sans lien avec la quantité
-- ni le produit (ex. 10 sacs de riz à 4 200 XOF valorisés 800 XOF).
UPDATE retours r
SET    montant_xof = r.quantite * p.prix_vente_rec
FROM   produits p
WHERE  p.product_code = r.product_code;

-- ── Contrôles (doivent tous renvoyer 0) ───────────────────────
SELECT 'statut_incoherent' AS controle, COUNT(*) AS nb
FROM   reclamations
WHERE  (date_resolution IS NOT NULL AND statut IN ('ouverte','en_cours'))
   OR  (date_resolution IS NULL     AND statut IN ('résolue','fermée'))
UNION ALL
SELECT 'stocks_hors_referentiel', COUNT(*)
FROM   stocks_mouvements WHERE region_code NOT IN ('DK','TH','SL','ZG','KO','MB','DI','LO')
UNION ALL
SELECT 'retours_montant_incoherent', COUNT(*)
FROM   retours r JOIN produits p USING (product_code)
WHERE  r.montant_xof <> r.quantite * p.prix_vente_rec;

COMMIT;
