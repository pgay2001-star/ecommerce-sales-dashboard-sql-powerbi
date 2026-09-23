# Dashboard Analisi Vendite E-commerce — SQL (BigQuery) \& Power BI

## Obiettivo

Analizzare le transazioni di un e-commerce per individuare trend di fatturato, prodotti più venduti, distribuzione geografica delle vendite e segmentare i clienti in base al loro comportamento d'acquisto.

## Dataset

[**Online Retail II**](https://archive.ics.uci.edu/dataset/502/online+retail+ii) — UCI Machine Learning Repository (licenza CC BY 4.0).
Transazioni reali di un e-commerce UK-based, non-store, specializzato in articoli regalo, tra il 2009 e il 2011. \~540.000 righe grezze, ridotte a **397.885 righe pulite** dopo la fase di data cleaning.

## Strumenti

* **Google BigQuery** — storage e query SQL
* **Power BI Desktop** — dashboard interattiva

## Processo

1. **Data cleaning (SQL)**: rimozione di cancellazioni, quantità/prezzi non validi, clienti anonimi e codici non-prodotto (spedizioni, correzioni manuali), conversione tipi di dato da testo a numerico/data.
2. **Analisi (SQL)**: query aggregate per fatturato mensile, top 10 prodotti, fatturato per paese, KPI riassuntivi.
3. **Segmentazione clienti**: modello **RFM** (Recency, Frequency, Monetary) implementato in SQL con `CASE WHEN`, per classificare i clienti in 4 segmenti (Top, Attivo, Occasionale, A Rischio).
4. **Dashboard (Power BI)**: collegamento diretto a BigQuery, visualizzazione di KPI, trend temporale, top prodotti, distribuzione geografica e segmentazione clienti.

## Dashboard

Sono state realizzate due varianti della dashboard, che differiscono nella visualizzazione del fatturato per paese.

**Opzione 1 — Grafico a barre per paese:**
!\[Dashboard - versione a barre](dashboard\_opzione\_barre.jpg)

**Opzione 2 — Mappa a bolle per paese:**
!\[Dashboard - versione a mappa](dashboard\_opzione\_mappa.jpg)

## Insight principali

* Fatturato totale: **8,91 milioni di sterline** su **4.338 clienti** e **\~18.500 ordini**
* Forte crescita del fatturato tra agosto e novembre 2011 (+90% circa), probabilmente legata ad acquisti stagionali/wholesale in vista delle festività
* Il Regno Unito genera la quasi totalità del fatturato, con una lunga coda di paesi europei minori
* Il **18% dei clienti** (segmentazione RFM) risulta "a rischio abbandono" — non acquista da più di 180 giorni

## File in questo repository

* `analisi\_vendite.sql` — script SQL completo (pulizia dati + query di analisi)
* `dashboard\_opzione\_barre.jpg` — dashboard con grafico a barre per paese
* `dashboard\_opzione\_mappa.jpg` — dashboard con mappa a bolle per paese

