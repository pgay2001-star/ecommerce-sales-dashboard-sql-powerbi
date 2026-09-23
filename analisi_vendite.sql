-- =====================================================================
-- PROGETTO: Dashboard Vendite E-commerce (Online Retail II)
-- Tabella caricata con tutte le colonne come STRING (dati grezzi).
-- La vista 'vendite_pulite' fa pulizia + conversione dei tipi.
-- Nomi colonna: Invoice, StockCode, Description, Quantity, InvoiceDate,
-- Price, `Customer ID`, Country
-- =====================================================================

-- 1. VISTA DATI PULITI E TIPIZZATI
-- SAFE_CAST restituisce NULL invece di errore se il valore non è convertibile,
-- così scartiamo le righe sporche invece di far fallire la query.
CREATE OR REPLACE VIEW `progetto.vendite_pulite` AS
SELECT
  Invoice,
  StockCode,
  Description,
  -- Quantity arriva come testo: la convertiamo in numero intero
  SAFE_CAST(Quantity AS INT64) AS Quantity,
  -- InvoiceDate arriva come testo "01/12/2010 08:26" (giorno/mese/anno ore:minuti):
  -- lo trasformiamo in un vero valore data/ora leggibile da SQL
  SAFE.PARSE_DATETIME('%d/%m/%Y %H:%M', InvoiceDate) AS InvoiceDate,
  -- Price usa la virgola come separatore decimale (es. "2,55"):
  -- la sostituiamo con un punto prima di convertirla in numero decimale
  SAFE_CAST(REPLACE(Price, ',', '.') AS FLOAT64) AS Price,
  -- Customer ID arriva come testo: lo convertiamo in numero intero e rinominiamo senza spazio
  SAFE_CAST(`Customer ID` AS INT64) AS CustomerID,
  Country
FROM `progetto.online_retail`
WHERE SAFE_CAST(Quantity AS INT64) > 0                                  -- scarta quantità zero/negative (resi, aggiustamenti)
  AND SAFE_CAST(REPLACE(Price, ',', '.') AS FLOAT64) > 0                -- scarta prezzi zero/negativi
  AND `Customer ID` IS NOT NULL                                          -- scarta ordini senza cliente identificato
  AND TRIM(`Customer ID`) != ''                                          -- scarta anche i casi di ID cliente vuoto come stringa
  AND NOT STARTS_WITH(Invoice, 'C')                                      -- esclude le fatture di cancellazione (iniziano con "C")
  AND StockCode NOT IN ('POST', 'D', 'DOT', 'M', 'C2', 'BANK CHARGES', 'PADS', 'CRUK', 'S', 'AMAZONFEE');
  -- ^ esclude righe che non sono prodotti veri: spedizioni, sconti, commissioni bancarie, correzioni manuali

-- Formato data confermato dall'anteprima tabella: DD/MM/YYYY HH:MM
-- (es. 01/12/2010 08:26 = 1 dicembre 2010). Se qualche riga avesse un
-- formato diverso, PARSE_DATETIME restituirà NULL solo per quella riga
-- grazie a SAFE, senza far fallire l'intera query.

-- 2. FATTURATO MENSILE (per il grafico a linee della dashboard)
-- 'mese_ordine' è una data vera, da usare in Power BI per ordinare correttamente l'asse X (altrimenti 'mese' viene ordinato come testo).
SELECT
  FORMAT_DATE('%Y-%m', DATE(InvoiceDate)) AS mese,                      -- data → testo "2011-03", per l'etichetta leggibile
  DATE_TRUNC(DATE(InvoiceDate), MONTH) AS mese_ordine,                  -- data → primo giorno del mese, solo per ordinare
  ROUND(SUM(Quantity * Price), 2) AS fatturato,                         -- quantità × prezzo riga per riga, poi somma = fatturato
  COUNT(DISTINCT Invoice) AS numero_ordini                              -- conta le fatture distinte (un ordine = una fattura)
FROM `progetto.vendite_pulite`
GROUP BY mese, mese_ordine                                              -- calcola i totali separatamente per ciascun mese
ORDER BY mese_ordine;

-- 3. TOP 10 PRODOTTI PER FATTURATO
SELECT
  StockCode,
  ANY_VALUE(Description) AS descrizione,                                -- prende una descrizione a caso tra quelle disponibili per quel codice
  ROUND(SUM(Quantity * Price), 2) AS fatturato,
  SUM(Quantity) AS unita_vendute
FROM `progetto.vendite_pulite`
GROUP BY StockCode
ORDER BY fatturato DESC                                                 -- dal fatturato più alto al più basso
LIMIT 10;                                                                -- tiene solo le prime 10 righe

-- 4. FATTURATO E CLIENTI PER PAESE (per mappa o grafico a barre)
SELECT
  Country,
  ROUND(SUM(Quantity * Price), 2) AS fatturato,
  COUNT(DISTINCT CustomerID) AS clienti_unici,
  COUNT(DISTINCT Invoice) AS numero_ordini
FROM `progetto.vendite_pulite`
GROUP BY Country
ORDER BY fatturato DESC;

-- 5. SEGMENTAZIONE CLIENTI (RFM semplificata: Recency, Frequency, Monetary)
-- WITH ... AS crea tabelle temporanee ("CTE"), utili per calcolare passo
-- dopo passo invece di scrivere tutto in un'unica query enorme.
WITH ultima_data AS (
  -- data più recente in tutto il dataset: il nostro "punto di riferimento oggi"
  SELECT MAX(DATE(InvoiceDate)) AS data_max FROM `progetto.vendite_pulite`
),
rfm AS (
  SELECT
    CustomerID,
    -- Recency: giorni passati dall'ultimo acquisto del cliente a oggi (data_max)
    DATE_DIFF((SELECT data_max FROM ultima_data), MAX(DATE(InvoiceDate)), DAY) AS recency_giorni,
    -- Frequency: numero di ordini distinti fatti dal cliente
    COUNT(DISTINCT Invoice) AS frequency_ordini,
    -- Monetary: totale spesa dal cliente
    ROUND(SUM(Quantity * Price), 2) AS monetary_fatturato
  FROM `progetto.vendite_pulite`
  GROUP BY CustomerID
)
SELECT
  *,
  -- CASE WHEN = "se... allora...": controlla le condizioni in ordine e
  -- assegna la prima etichetta la cui condizione è vera
  CASE
    WHEN recency_giorni <= 30 AND frequency_ordini >= 5 THEN 'Cliente Top'
    WHEN recency_giorni <= 90 AND frequency_ordini >= 2 THEN 'Cliente Attivo'
    WHEN recency_giorni > 180 THEN 'Cliente a Rischio'
    ELSE 'Cliente Occasionale'
  END AS segmento
FROM rfm
ORDER BY monetary_fatturato DESC;

-- 6. KPI RIASSUNTIVI (per le card in alto nella dashboard)
-- Nessun GROUP BY: il risultato è un'unica riga con i totali su tutto il dataset.
SELECT
  ROUND(SUM(Quantity * Price), 2) AS fatturato_totale,
  COUNT(DISTINCT Invoice) AS numero_ordini_totali,
  COUNT(DISTINCT CustomerID) AS clienti_unici_totali,
  ROUND(SUM(Quantity * Price) / COUNT(DISTINCT Invoice), 2) AS valore_medio_ordine
FROM `progetto.vendite_pulite`;
