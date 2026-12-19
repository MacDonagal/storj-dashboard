# storj-dashboard

Dashboard des revenus des nodes Storj du homelab SpaceCorp : une page HTML statique servie par nginx, qui relaie en lecture seule l'API locale de chaque node.

## Ce qu'il affiche
- Gain du mois en cours (à date), projection de fin de mois, mois dernier
- Total payé depuis le début, retenue (held amount) non restituée, meilleur mois
- Gains bruts par mois et par node (paystubs des satellites), avec infobulle et vue tableau
- Par node : en ligne / QUIC, disque, détail stockage / egress / repair du mois, version

## Déploiement (Docker / Arcane)
1. Par défaut, seul le node 1 est affiché : aucun `.env` n'est nécessaire.
   Pour ajouter le node 2 quand il sera actif, copier `.env.example` en `.env` et décommenter `ENABLED_NODES` et `NODE2_URL`.
2. Lancer (ou redémarrer après un changement de `.env`) :
   ```bash
   docker compose up -d
   ```
3. Ouvrir `http://<hôte>:8099`.

Rafraîchissement automatique toutes les 10 minutes.

## Mise à jour sur le serveur (recommandé)
Le dossier de la stack est un clone du repo :
```bash
/opt/stacks/storj-dashboard/tools/update.sh
```
`git pull`, remise des droits 755/644, conteneur recréé, test HTTP 200 (logs affichés en cas d'échec). Le `.env` du serveur n'est pas versionné et n'est jamais touché.

## Mise à jour depuis le PC (alternative, sans git sur le serveur)
```powershell
.\tools\deploy.ps1 -Target <user>@192.168.0.150
```
Copie les fichiers (jamais le `.env` du serveur) dans `/opt/stacks/storj-dashboard`, remet les droits, recrée le conteneur et vérifie que la page répond en HTTP 200. Une clé SSH évite de taper deux fois le mot de passe.

## Unités de l'API
- `/api/sno/estimated-payout` : montants en **cents** de dollar
- `/api/heldamount/paystubs/...` et `/held-history` : montants en **micro-dollars**
