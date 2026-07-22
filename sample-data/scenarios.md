# BDLAI — Scénarios de démo (jeux de test)

Transporteur fictif émetteur : **Transports Armor Logistique** (anonymisé).
SIRET fictifs (format 14 chiffres valide), adresses françaises réelles et géocodables.

| # | Fichier | Destinataire (Account) | SIRET | Site (Delivery Point) | Adresse | Cas de dédup attendu |
|---|---|---|---|---|---|---|
| 1 | BL-2026-04812 | Brossard Distribution | 39215800100025 | Entrepôt Rennes-Sud | 3 Rue de la Rigourdière, 35510 Cesson-Sévigné | Nouveau compte + nouveau point |
| 2 | BL-2026-04813 | Brossard Distribution | 39215800100025 | Plateforme Nantes | 8 Boulevard de Doulon, 44300 Nantes | Compte existant, nouveau point |
| 3 | BL-2026-04901 | Brossard Distribution | 39215800100025 | Entrepôt Rennes-Sud | 3 r. de la Rigourdière, 35510 CESSON SEVIGNE | Compte + point existants (variante orthographe → pas de doublon) |
| 4 | BL-2026-04915 | Menuiseries de l'Ouest | 44017122000038 | Atelier Vannes | 12 Rue du Commerce, 56000 Vannes | Nouveau compte + nouveau point |
| 5 | BL-2026-04930 | Cavaillé Primeurs | 51288099700017 | MIN de Rungis | 1 Rue de Perpignan, 94150 Rungis | Nouveau compte + nouveau point |

## Ordre de démo conseillé
1. **BL-2026-04812** → montre la création (nouveau compte Brossard + son 1er point).
2. **BL-2026-04813** → même compte (SIRET identique), nouveau site → 1:N démontré.
3. **BL-2026-04901** → même site que #1 mais adresse écrite différemment (« r. » vs « Rue », ville en majuscules) → l'IA + normalisation reconnaissent le point existant, **aucun doublon créé**, le fichier est juste rattaché.
4. **BL-2026-04915** et **BL-2026-04930** → deux autres comptes, pour du volume (batch).

Chaque fichier est fourni en **PDF** et en **PNG** (même contenu) pour tester les deux formats d'entrée.
