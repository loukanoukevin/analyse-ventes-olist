-- Vue des ventes : 1 ligne = 1 article vendu
-- Décisions appliquées : n°1 et n°3 (nom de catégorie avec COALESCE)
CREATE VIEW v_ventes AS
SELECT oi.order_id,
       oi.order_item_id,
       DATE(o.order_purchase_timestamp)  AS date_achat,
       c.customer_unique_id              AS client_id,
       c.customer_state                  AS etat,
       COALESCE(ct.product_category_name_english,
                p.product_category_name,
                'non_renseigne')         AS categorie,
       oi.price                          AS prix,
       oi.freight_value                  AS frais_port
FROM order_items oi
JOIN orders o     ON oi.order_id = o.order_id
JOIN customers c  ON o.customer_id = c.customer_id
JOIN products p   ON oi.product_id = p.product_id
LEFT JOIN category_translation ct ON p.product_category_name = ct.product_category_name;

-- Contrôle de v_ventes
SELECT COUNT(*)                 AS nb_articles,
       COUNT(DISTINCT order_id) AS nb_commandes,
       SUM(prix)                AS ca_total
FROM v_ventes;
-- Résultat : 112 650 articles, 98 666 commandes, 13 591 643,70 euros de CA
-- Identique aux requêtes de l'étape 4 (Q1)


-- Vue des commandes : 1 ligne = 1 commande
-- Décisions appliquées :
--   n°2 : une seule note par commande (moyenne de ses avis)
--   n°4 : délai et retard calculés seulement pour les commandes livrées avec date de réception
--   n°8 : les avis sont regroupés par commande avant la jointure (pas de double comptage)
CREATE VIEW v_commandes AS
SELECT o.order_id,
       c.customer_unique_id              AS client_id,
       c.customer_state                  AS etat,
       DATE(o.order_purchase_timestamp)  AS date_achat,
       o.order_status                    AS statut,
       CASE WHEN o.order_status = 'delivered'
             AND o.order_delivered_customer_date IS NOT NULL
            THEN DATE(o.order_delivered_customer_date) - DATE(o.order_purchase_timestamp)
       END                               AS delai_jours,
       CASE WHEN o.order_status = 'delivered'
             AND o.order_delivered_customer_date IS NOT NULL
            THEN CASE WHEN DATE(o.order_delivered_customer_date) > DATE(o.order_estimated_delivery_date)
                      THEN 1 ELSE 0 END
       END                               AS en_retard,
       r.note_commande                   AS note
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
LEFT JOIN (
    SELECT order_id, AVG(review_score) AS note_commande
    FROM order_reviews
    GROUP BY order_id
) AS r ON o.order_id = r.order_id;

-- Contrôle de v_commandes
SELECT COUNT(*)                   AS nb_commandes,
       COUNT(delai_jours)         AS nb_livrees,
       ROUND(AVG(delai_jours), 1) AS delai_moyen,
       SUM(en_retard)             AS nb_retard
FROM v_commandes;
-- Résultat : 99 441 commandes, 96 470 livrées, 12,5 jours de délai moyen, 6 534 retards
-- Identique aux requêtes de l'étape 4 (Q5)

-- Contrôle Q6 depuis v_commandes
SELECT en_retard,
       ROUND(AVG(note), 2) AS note_moyenne
FROM v_commandes
WHERE en_retard IS NOT NULL
GROUP BY en_retard;
-- Résultat : 4,29 pour les commandes à l'heure (0), 2,27 pour celles en retard (1)
-- Identique à la requête de l'étape 4 (Q6)


-- Vue des paiements : 1 ligne = 1 paiement
CREATE VIEW v_paiements AS
SELECT order_id,
       payment_sequential AS numero_paiement,
       payment_type       AS moyen_paiement,
       payment_value      AS montant
FROM order_payments;

-- Contrôle de v_paiements
SELECT COUNT(*) AS nb_paiements FROM v_paiements;
-- Résultat : 103 886 paiements, identique à la table order_payments


-- Vue calendrier : 1 ligne = 1 jour, de septembre 2016 à octobre 2018
-- Sert aux filtres par année et à la courbe mensuelle dans Power BI
CREATE VIEW v_calendrier AS
SELECT DATE(jour)               AS date,
       EXTRACT(YEAR FROM jour)  AS annee,
       EXTRACT(MONTH FROM jour) AS numero_mois,
       TO_CHAR(jour, 'YYYY-MM') AS annee_mois
FROM generate_series(DATE '2016-09-01', DATE '2018-10-31', INTERVAL '1 day') AS jour;

-- Contrôle de v_calendrier
SELECT COUNT(*) AS nb_jours, MIN(date) AS premier_jour, MAX(date) AS dernier_jour
FROM v_calendrier;
-- Résultat : 791 jours, du 2016-09-01 au 2018-10-31
-- Couvre toute la période des commandes (du 2016-09-04 au 2018-10-17)

-- Contrôle de la note moyenne globale (toutes les commandes notées)
SELECT ROUND(AVG(note), 2) AS note_moyenne_globale
FROM v_commandes;
-- Résultat : 4,09, identique à la mesure "Note moyenne" de Power BI
-- Plus basse que 4,29 (commandes à l'heure), car elle inclut aussi
-- les commandes en retard et les commandes non livrées