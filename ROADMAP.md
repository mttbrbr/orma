# Orma — Roadmap

App di corsa personale, minimale, in bianco e nero. Android + iOS, niente
account né cloud obbligatorio: i dati restano sul telefono.

Regola fissa: **un aggiornamento non deve mai far perdere corse** (stessa
chiave di firma, migrazioni del database con copia di sicurezza prima di
ogni cambio di schema, backup su file).

## Fatto

| # | Funzione | Note |
|---|----------|------|
| 0 | Sicurezza dei dati | Chiave di firma fissa, copia `orma-pre-vN.db` prima di ogni migrazione, backup/ripristino (unione) da Impostazioni → Dati. Corretto un bug che cancellava i punti GPS a fine corsa. |
| 1 | Riepilogo settimana/mese | In testa allo storico: questa settimana, la scorsa, il mese, grafico delle ultime 12 settimane. |
| 2 | Record personali | Migliori 1k, 5k, 10k, mezza, maratona e corsa più lunga; calcolati anche sulle corse vecchie; annuncio a voce del nuovo record in corsa. |
| 3 | Dislivello | Quota MSL, salita/discesa con isteresi, profilo altimetrico. |
| 3b | Fascia cardio Bluetooth | Qualsiasi fascia standard (Polar, Coospo, Garmin…): battito in corsa e a voce, media/max, zone, grafico. *Da provare con una fascia vera.* |
| 4 | Stesso percorso | Riconosce le corse sullo stesso giro, la più veloce, il confronto. |
| 5 | Obiettivo e ritmo | Obiettivo di distanza o tempo con barra di avanzamento, ritmo da tenere con avvisi, frequenza degli avvisi vocali configurabile. |
| 6 | Ripetute | Riscaldamento, N × lavoro/recupero (a distanza o a tempo), defaticamento; voce, vibrazione, tabella dei giri. |
| 7 | Diario e scarpe | Sforzo percepito 1–10, nota, scarpe con km percorsi e avviso di sostituzione. |
| 8 | Immagine da condividere | PNG 1080×1350 in bianco e nero con traccia e numeri. |
| 9 | Importazione | GPX, TCX e FIT (Strava, Garmin, Coros…), più file insieme, doppioni saltati. |
| 10 | Home di Android | Widget "questa settimana" con pulsante CORRI e scorciatoia "Inizia corsa" sull'icona. |
| 11 | Sincronizzazione NocoDB | Ognuno collega il proprio NocoDB (indirizzo, token, base, tabella); una riga per corsa, aggiornata senza doppioni; solo telefono → NocoDB. |

## Prossime idee

In ordine di priorità proposto.

### In corsa
- [ ] **Sfida con te stesso** — sullo stesso percorso la voce dice "sei 12 s avanti" rispetto alla tua volta migliore; "fantasma" sulla mappa.
- [ ] **Segui un percorso** — carichi un GPX da seguire, avviso a voce e vibrazione se esci di strada.
- [ ] **"Torna indietro adesso"** — per le andate e ritorno: avviso a metà della distanza scelta.
- [x] **Cadenza** — passi al minuto dal sensore del telefono (solo Android).
- [ ] **Metronomo** — vocale, sulla cadenza scelta.

### Allenamento e analisi
- [ ] **Previsione tempi di gara** — 5k, 10k, mezza, maratona stimati dai record e loro andamento.
- [ ] **Carico di allenamento** — confronto dei km recenti con quelli delle settimane prima, avviso se aumenti troppo in fretta.
- [ ] **Meteo della corsa** — temperatura, vento e pioggia salvati per ogni corsa (Open-Meteo, gratuito, senza account).
- [ ] **Calendario e mappa di tutte le corse** — griglia dell'anno e percorsi sovrapposti.
- [ ] **Riepilogo dell'anno** — immagine in bianco e nero a dicembre.

### Collegamenti
- [ ] **Health Connect** (Android) — corse anche in Google Fit e nelle app salute.
- [ ] **Caricamento su Strava**.

### Rimandato
- [ ] **Widget per iPhone** — serve un Mac per compilarlo.
- [ ] **Sincronizzazione NocoDB in due direzioni** — oggi le modifiche fatte su NocoDB non tornano nell'app.
