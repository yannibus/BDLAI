# BDLAI — Des bons de livraison à la donnée CRM, automatiquement

Démonstrateur Salesforce qui transforme une pile de **bons de livraison** (PDF ou images) en **Comptes** et **Points de livraison** structurés, en quelques secondes, grâce à un Prompt Template Einstein.

L'utilisateur dépose un lot de documents dans un Lightning Web Component. Chaque fichier est uploadé comme `ContentVersion`, analysé par le modèle (extraction du destinataire, du SIRET, de l'adresse et du contact), restitué sous forme de fiche éditable avec une carte de localisation, puis matérialisé en un clic : le **Compte** et le **Point de livraison** sont créés (ou réutilisés s'ils existent déjà), et le document source reste rattaché.

> ⚠️ **Cadre du projet**
>
> Ce dépôt est un **démonstrateur / proof-of-concept**, pas un produit prêt pour la production. Il vise à :
>
> - illustrer l'**extraction structurée** de documents via les Prompt Templates Einstein (`ConnectApi.EinsteinLLM`) ;
> - montrer un workflow terrain **« déposer → vérifier → créer »** pensé pour le traitement par lot ;
> - servir de **base de mise à l'échelle** pour des cas similaires (factures, bons de commande, formulaires scannés…).
>
> Avant tout usage productif : bulkifier les opérations, gérer les quotas Einstein, renforcer la couverture de tests Apex, durcir la gestion d'erreurs et adapter le prompt à la qualité de document cible.

---

## Ce que fait la démo

1. **On dépose** — glisser-déposer d'un lot de bons de livraison (PDF, JPG, PNG), plusieurs à la fois.
2. **L'IA lit** — chaque document est analysé automatiquement : raison sociale, SIRET, nom du site, adresse, contact, téléphone.
3. **On valide** — chaque bon devient une fiche éditable, avec l'adresse déjà géolocalisée sur une carte. L'utilisateur corrige si besoin.
4. **Salesforce range** — un clic crée le Compte et le Point de livraison. Déduplication automatique (par SIRET / nom pour le compte, par adresse normalisée pour le point). Le document d'origine est rattaché.

---

## Architecture

**Lightning Web Components**
- `bdlDropZone` — zone de dépôt drag & drop (PDF + images), multi-fichiers.
- `bdlCapture` — orchestrateur : upload, appel d'analyse, gestion des cartes et du traitement par lot.
- `bdlDeliveryCard` — fiche éditable d'un bon extrait, avec double verdict (compte / point) et carte native.
- `bdlDeliveryPointMap` — carte de localisation sur la fiche Point de livraison (géocodage à partir de l'adresse).

**Apex**
- `BDL_DeliveryProcessor` — orchestration : upload `ContentVersion`, appel du Prompt Template, création/déduplication Compte + Point de livraison, rattachement du document.
- `BDL_PromptJsonParser` — parsing robuste de la réponse JSON du modèle.
- `BDL_AddressNormalizer` — normalisation d'adresse pour la déduplication des points de livraison.

**Métadonnées**
- Objet custom `Delivery_Point__c` (adresse, logistique, lookup master-detail vers Account).
- Champ `Account.SIRET__c` (clé de déduplication).
- Prompt Template Einstein `DeliveryNote`.
- Permission set `BDL_DeliveryPoint_Access` (accès objets, champs et classes Apex).
- Flexipages : page d'enregistrement Point de livraison (sections + carte) et Home Sales (widget de capture).

---

## Déploiement

Prérequis : une org Salesforce avec **Einstein / Prompt Templates** activé, Salesforce CLI (`sf` v2).

```bash
# 1. Authentifier l'org cible
sf org login web -a MonOrg

# 2. Déployer le metadata
sf project deploy start -d force-app -o MonOrg

# 3. Assigner le permission set
sf org assign permset -n BDL_DeliveryPoint_Access -o MonOrg
```

Le Prompt Template `DeliveryNote` doit être vérifié / activé côté org après déploiement.

**Activer la page d'enregistrement** : dans Lightning App Builder, ouvrir *Delivery Point Record Page* → **Activation** → *Assign as Org Default* (Desktop + Phone).

---

## Données de test

Le dossier [`sample-data/`](sample-data/) fournit :
- `generate_bdl.py` — générateur de bons de livraison fictifs (mise en page type transporteur, vraies adresses françaises pour un géocodage fiable) ;
- `output/` — un jeu de bons prêts à l'emploi en **PDF et PNG** ;
- `scenarios.md` — scénarios de démonstration (dont la déduplication).

Toutes les données sont **fictives**.

---

## Présentation

Une présentation HTML autoportée (un seul fichier, ouvrable dans n'importe quel navigateur) est disponible : [`docs/presentation-bdlai/index.html`](docs/presentation-bdlai/index.html).

---

## Licence

Démonstrateur fourni à titre d'exemple, sans garantie. Réutilisez-le librement comme base pour vos propres POC.
