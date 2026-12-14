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

-- Q5 (étape 1) : délai de livraison de quelques commandes
SELECT order_id,
       order_purchase_timestamp,
       order_delivered_customer_date,
       DATE(order_delivered_customer_date) - DATE(order_purchase_timestamp) AS delai_jours
FROM orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NOT NULL
LIMIT 10;

-- Q5 (étape 2) : délai moyen de livraison, en jours
SELECT ROUND(AVG(DATE(order_delivered_customer_date) - DATE(order_purchase_timestamp)), 1) AS delai_moyen
FROM orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NOT NULL;

-- Q5 (étape 3) : nombre et % de commandes livrées en retard
SELECT COUNT(*) AS nb_livrees,
       SUM(CASE WHEN DATE(order_delivered_customer_date) > DATE(order_estimated_delivery_date)
                THEN 1 ELSE 0 END) AS nb_retard,
       ROUND(SUM(CASE WHEN DATE(order_delivered_customer_date) > DATE(order_estimated_delivery_date)
                      THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS pct_retard
FROM orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NOT NULL;

-- Q5 (complément) : délai promis moyen, comparé au délai réel
SELECT ROUND(AVG(DATE(order_estimated_delivery_date) - DATE(order_purchase_timestamp)), 1) AS delai_promis_moyen,
       ROUND(AVG(DATE(order_delivered_customer_date) - DATE(order_purchase_timestamp)), 1) AS delai_reel_moyen
FROM orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NOT NULL;

-- Interprétation Q5 :
-- Les commandes sont livrées en moyenne en 12,5 jours,
-- soit environ deux fois plus vite que le délai promis (24,4 jours en moyenne).
-- Grâce à cette marge, seulement 6,77 % des commandes livrées arrivent en retard
-- (6 534 sur 96 470).
-- Méthode : une commande est en retard si elle est reçue après le jour promis
-- (comparaison des jours, sans les heures). Les 8 commandes livrées sans date
-- de réception sont exclues (décision n°4).

-- Q5 (complément) : délai moyen et % de retard par État
SELECT c.customer_state AS etat,
       COUNT(*) AS nb_livrees,
       ROUND(AVG(DATE(o.order_delivered_customer_date) - DATE(o.order_purchase_timestamp)), 1) AS delai_moyen,
       ROUND(SUM(CASE WHEN DATE(o.order_delivered_customer_date) > DATE(o.order_estimated_delivery_date)
                      THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS pct_retard
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
GROUP BY etat
ORDER BY pct_retard DESC;

-- Interprétation (retard par État) :
-- Les États du Nord-Est ont le plus de retard : 21,41 % pour AL,
-- 17,43 % pour MA et 15,22 % pour SE.
-- São Paulo est l'un des États les plus fiables : seulement 4,49 % de retard,
-- et le délai le plus court du pays (8,7 jours en moyenne).
-- Rio de Janeiro, pourtant voisin de São Paulo, a 12,11 % de retard :
-- avec 12 350 commandes, c'est environ 1 500 clients touchés.
-- Les États du Nord (AM, AP, RO, AC) ont des délais longs mais peu de retards,
-- probablement car les dates promises y sont plus lointaines.
-- Prudence : certains États ont très peu de commandes (RR : 41).

-- Q6 : note moyenne des commandes à l'heure et en retard
SELECT CASE WHEN DATE(o.order_delivered_customer_date) > DATE(o.order_estimated_delivery_date)
            THEN 'en_retard'
            ELSE 'a_l_heure'
       END AS statut_livraison,
       COUNT(*)                      AS nb_commandes,
       ROUND(AVG(r.note_commande), 2) AS note_moyenne
FROM orders o
JOIN (
    SELECT order_id, AVG(review_score) AS note_commande
    FROM order_reviews
    GROUP BY order_id
) AS r ON o.order_id = r.order_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
GROUP BY statut_livraison;

-- Interprétation Q6 :
-- Les commandes livrées en retard reçoivent une note moyenne de 2,27/5,
-- contre 4,29/5 pour celles livrées à l'heure, soit 2 points de moins.
-- 6,77 % des commandes livrées arrivent en retard, surtout dans les États
-- du Nord-Est (jusqu'à 21,41 % en AL) et à Rio de Janeiro (12,11 %).
-- Les retards sont donc fortement associés à l'insatisfaction des clients.
-- Remarque : 153 commandes en retard sans avis ne sont pas comptées.

