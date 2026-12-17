-- ============================================================
-- DISTRISEN S.A. — Migration 001
-- Corrections demandées dans le rapport "INCOHÉRENCES DONNÉES DISTRISEN SA"
--
-- À exécuter UNE FOIS sur la base déjà déployée, avec le compte
-- distrisen_admin (apprenants_ro est en lecture seule) :
--   docker-compose exec -T postgres psql -U distrisen_admin -d distrisen_db \
--     < postgres/migrations/001_corrections_rapport_incoherences.sql
--
-- Les scripts de postgres/init/ ne tournent qu'au premier démarrage
-- (volume vide) : ils ne corrigent PAS une base existante.
-- ============================================================

BEGIN;

-- ── 1. Codes régions des clients (correspondance du rapport) ──
UPDATE clients c
SET    region_code = m.region_code
FROM (VALUES
  ('C001','DK'),('C002','TH'),('C003','SL'),('C004','ZG'),('C005','KO'),
  ('C006','MB'),('C007','DI'),('C008','LO'),('C009','DK'),('C010','TH'),
  ('C011','SL'),('C012','ZG'),('C013','KO'),('C014','MB'),('C015','DI'),
  ('C016','LO'),('C017','DK'),('C018','TH'),('C019','SL'),('C020','ZG')
) AS m(client_id, region_code)
WHERE  c.client_id = m.client_id;

-- ── 2. Réclamations : délai de traitement jamais négatif ──────
-- Toutes les dates de résolution sont recalculées à partir de la date
-- de réclamation (+2 à +29 jours). Recalculer aussi les lignes "positives"
-- évite des délais irréalistes de plusieurs centaines de jours.
UPDATE reclamations
SET    date_resolution = date_reclamation + (2 + FLOOR(RANDOM() * 28))::INT
WHERE  date_resolution IS NOT NULL;

-- ── Contrôles (doivent tous renvoyer 0) ───────────────────────
SELECT 'reclamations_delai_negatif' AS controle, COUNT(*) AS nb
FROM   reclamations WHERE date_resolution < date_reclamation
UNION ALL
SELECT 'clients_hors_referentiel', COUNT(*)
FROM   clients WHERE region_code NOT IN ('DK','TH','SL','ZG','KO','MB','DI','LO');

COMMIT;
