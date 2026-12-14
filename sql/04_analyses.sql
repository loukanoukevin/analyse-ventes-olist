-- Q1 : CA et nombre de commandes par mois (janvier 2017 à août 2018)
SELECT TO_CHAR(o.order_purchase_timestamp, 'YYYY-MM') AS mois,
       COUNT(DISTINCT o.order_id)                     AS nb_commandes,
       SUM(oi.price)                                  AS ca
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.order_purchase_timestamp >= '2017-01-01'
  AND o.order_purchase_timestamp <  '2018-09-01'
GROUP BY mois
ORDER BY mois;

-- Remarque : les commandes sans article (le plus souvent annulées ou indisponibles)
-- ne sont pas comptées, car le JOIN ne garde que les commandes qui ont au moins un article.
-- Exemple : 7 451 commandes en novembre 2017, contre 7 544 dans orders.
--
-- Interprétation Q1 :
-- L'entreprise a réalisé 13,6 millions d'euros de CA au total.
-- Ses ventes ont fortement augmenté en 2017, puis se sont stabilisées en 2018
-- entre 844 000 et 997 000 euros par mois.
-- Le pic est atteint en novembre 2017 (1 010 271,37 euros),
-- probablement grâce au Black Friday.


-- Q2 (étape 1) : CA par catégorie, en portugais
SELECT p.product_category_name,
       SUM(oi.price) AS ca
FROM order_items oi
JOIN products p ON oi.product_id = p.product_id
GROUP BY p.product_category_name
ORDER BY ca DESC
LIMIT 10;

-- Q2 (étape 2) : top 10 des catégories par CA, en anglais
SELECT COALESCE(ct.product_category_name_english,
                p.product_category_name,
                'non_renseigne') AS categorie,
       SUM(oi.price) AS ca
FROM order_items oi
JOIN products p ON oi.product_id = p.product_id
LEFT JOIN category_translation ct ON p.product_category_name = ct.product_category_name
GROUP BY categorie
ORDER BY ca DESC
LIMIT 10;

-- Q2 (étape 3) : part du top 3 dans le CA total
SELECT ROUND(SUM(ca) / (SELECT SUM(price) FROM order_items) * 100, 2) AS part_top3
FROM (
    SELECT COALESCE(ct.product_category_name_english,
                    p.product_category_name,
                    'non_renseigne') AS categorie,
           SUM(oi.price) AS ca
    FROM order_items oi
    JOIN products p ON oi.product_id = p.product_id
    LEFT JOIN category_translation ct ON p.product_category_name = ct.product_category_name
    GROUP BY categorie
    ORDER BY ca DESC
    LIMIT 3
) AS top3;

-- Q2 (étape 3) : part du top 10 dans le CA total
SELECT ROUND(SUM(ca) / (SELECT SUM(price) FROM order_items) * 100, 2) AS part_top10
FROM (
    SELECT COALESCE(ct.product_category_name_english,
                    p.product_category_name,
                    'non_renseigne') AS categorie,
           SUM(oi.price) AS ca
    FROM order_items oi
    JOIN products p ON oi.product_id = p.product_id
    LEFT JOIN category_translation ct ON p.product_category_name = ct.product_category_name
    GROUP BY categorie
    ORDER BY ca DESC
    LIMIT 10
) AS top10;


-- Q2 : CA de toutes les catégories (pour compter le nombre total de catégories)
SELECT COALESCE(ct.product_category_name_english,
                p.product_category_name,
                'non_renseigne') AS categorie,
       SUM(oi.price) AS ca
FROM order_items oi
JOIN products p ON oi.product_id = p.product_id
LEFT JOIN category_translation ct ON p.product_category_name = ct.product_category_name
GROUP BY categorie
ORDER BY ca DESC;

-- Nombre total de catégories
SELECT COUNT(*) AS nb_categories
FROM (
    SELECT COALESCE(ct.product_category_name_english,
                    p.product_category_name,
                    'non_renseigne') AS categorie
    FROM order_items oi
    JOIN products p ON oi.product_id = p.product_id
    LEFT JOIN category_translation ct ON p.product_category_name = ct.product_category_name
    GROUP BY categorie
) AS toutes_categories;

-- Interprétation Q2 :
-- Les ventes sont très concentrées sur quelques catégories.
-- Le top 3 (health_beauty, watches_gifts, bed_bath_table), soit 3 catégories sur 74,
-- représente 25,76 % du CA, soit plus d'un quart.
-- Le top 10, soit environ 1 catégorie sur 7, représente 62,36 % du CA,
-- soit près des deux tiers.
-- Ces 10 catégories sont donc prioritaires pour l'entreprise.

-- Q3 : nombre de commandes et panier moyen par État
SELECT c.customer_state AS etat,
       COUNT(DISTINCT o.order_id)                           AS nb_commandes,
       ROUND(SUM(oi.price) / COUNT(DISTINCT o.order_id), 2) AS panier_moyen
FROM customers c
JOIN orders o       ON c.customer_id = o.customer_id
JOIN order_items oi ON o.order_id = oi.order_id
GROUP BY etat
ORDER BY nb_commandes DESC;

-- Q3 : poids de São Paulo dans le nombre total de commandes
SELECT ROUND(
    (SELECT COUNT(DISTINCT o.order_id)
     FROM customers c
     JOIN orders o       ON c.customer_id = o.customer_id
     JOIN order_items oi ON o.order_id = oi.order_id
     WHERE c.customer_state = 'SP')
    * 100.0 /
    (SELECT COUNT(DISTINCT o.order_id)
     FROM orders o
     JOIN order_items oi ON o.order_id = oi.order_id)
, 2) AS part_sp;

-- Interprétation Q3 :
-- Les clients sont très concentrés dans l'État de São Paulo (SP) :
-- 41 375 commandes, soit 41,93 % du total, plus que RJ, MG et RS réunis (29 738).
-- Les 3 premiers États (SP, RJ, MG) représentent 66,57 % des commandes.
-- En revanche, SP a le panier moyen le plus faible du pays (125,75 € par commande),
-- alors que les États éloignés ont les paniers les plus élevés (PB : 216,67 €).
-- Hypothèse : à cause des frais de livraison plus élevés, les clients éloignés
-- commanderaient surtout des produits chers.

-- Q4 : nombre de paiements et montant par moyen de paiement
SELECT payment_type,
       COUNT(*)           AS nb_paiements,
       SUM(payment_value) AS montant_total,
       ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM order_payments), 2)                     AS part_paiements,
       ROUND(SUM(payment_value) * 100.0 / (SELECT SUM(payment_value) FROM order_payments), 2) AS part_montant
FROM order_payments
GROUP BY payment_type
ORDER BY nb_paiements DESC;

-- Interprétation Q4 :
-- La carte de crédit domine très largement : 73,92 % des paiements
-- (environ 3 sur 4) et 78,34 % du montant payé.
-- Le boleto arrive en 2e position avec 19,04 % des paiements :
-- il permet aux clients sans carte bancaire d'acheter en ligne.
-- Les bons d'achat (voucher) représentent 5,56 % des paiements mais seulement
-- 2,37 % du montant : ce sont surtout de petits montants.
-- Anomalie : 3 paiements "not_defined" à 0,00 euro (décision n°9).