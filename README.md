# Plateforme Expérimentale Kubernetes (k3d)

Environnement local léger permettant de déployer une application multi-pods et une base de données PostgreSQL sur **k3d** (k3s dans Docker).

## Structure du projet

```text
.
├── config.env      # Configuration du cluster, des ressources et de la BDD
├── setup.sh        # Installation initiale (cluster + base de données + 1er déploiement)
├── update.sh       # Build de l'image locale et mise à jour des pods
└── app/            # Code source et Dockerfile de l'application
```

---

## 1. Installation initiale (`setup.sh`)

À lancer **une seule fois** pour installer les prérequis (`k3d`, `kubectl`), créer le cluster, déployer PostgreSQL et lancer l'application :

```bash
chmod +x setup.sh update.sh
./setup.sh
```

L'application est ensuite accessible sur **`http://localhost:8080`** (ou le port défini dans `HOST_PORT`).

---

## 2. Mettre à jour l'application (`update.sh`)

À lancer à chaque modification du code dans `./app/` ou d'un paramètre dans `config.env` (nombre de pods, CPU/RAM, image) :

```bash
./update.sh
```

* **Avec code local (`BUILD_LOCAL="true"`) :** compile le `Dockerfile` dans `APP_DIR`, génère un tag unique, importe l'image dans `k3d` et remplace les pods sans coupure.
* **Avec image externe (`BUILD_LOCAL="false"`) :** déploie directement l'image indiquée dans `APP_IMAGE`.

---

## 3. Configuration (`config.env`)

Toutes les variables sont centralisées dans `config.env` :

| Section | Variable | Rôle |
| :--- | :--- | :--- |
| **Cluster** | `CLUSTER_NAME` / `HOST_PORT` | Nom du cluster k3d et port local d'accès web (`8080`). |
| **App (Source)** | `BUILD_LOCAL` | `true` = build le dossier `APP_DIR` \| `false` = utilise `APP_IMAGE`. |
| | `APP_DIR` / `APP_IMAGE` | Dossier du `Dockerfile` local ou nom d'une image Docker existante. |
| | `APP_PORT` | Port exposé par le conteneur de l'application (`80`). |
| **App (Ressources)** | `APP_REPLICAS` | Nombre de pods de l'application à déployer en parallèle. |
| | `APP_CPU_LIMIT` / `APP_MEM_LIMIT` | Plafond par pod (ex: `200m` = 0.2 vCPU, `128Mi` = 128 Mo RAM). |
| **Base de données** | `DB_NAME` / `DB_PORT` | Nom du service Kubernetes (utilisé comme `DB_HOST`) et port (`5432`). |
| | `DB_USER` / `DB_PASSWORD` / `DB_DATABASE` | Identifiants injectés automatiquement via un `Secret` Kubernetes. |
| | `DB_CPU_LIMIT` / `DB_MEM_LIMIT` | Limites CPU et RAM du pod PostgreSQL. |

---

## Commandes utiles

* **Voir l'état des pods :** `kubectl get pods`
* **Voir la consommation CPU/RAM :** `kubectl top pods`
* **Supprimer le cluster :** `k3d cluster delete dev-cluster`
