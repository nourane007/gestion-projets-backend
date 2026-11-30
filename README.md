# Gestion des projets – Backend Spring Boot (DevOps)

Backend Spring Boot (Java 17, Spring Data JPA, MySQL) livré et déployé automatiquement par un pipeline Jenkins CI/CD.

## Pipeline Jenkins

```
Git → Jenkins → Build & Test Maven → Docker Build → Docker Push → Déploiement MySQL → Déploiement backend-app → Vérification
```

| Étape | Rôle | Commande principale |
|---|---|---|
| Checkout | Récupère le code depuis GitHub | `git branch: 'main', url: ...` |
| Build & Test Maven | Compile, exécute les tests (base H2 en mémoire) et crée le jar | `mvn clean package` |
| Docker Build | Construit l'image à partir du `Dockerfile` | `docker build -t backend-app:latest .` |
| Docker Push | Se connecte au registre privé avec les Credentials Jenkins et publie l'image | `docker login`, `docker tag`, `docker push` |
| Déploiement MySQL | Lance le conteneur `mysql` sur le réseau `devops-net` et attend qu'il soit prêt | `docker run -d --name mysql ... mysql:8.4` |
| Déploiement backend-app | Supprime l'ancien conteneur, récupère l'image publiée, lance le nouveau conteneur | `docker stop/rm`, `docker pull`, `docker run -d --name backend-app ...` |
| Vérification | Attend le message de démarrage puis affiche l'état et les logs | `docker ps`, `docker logs backend-app` |

## Prérequis sur la machine Jenkins (WSL Ubuntu)

**1. Docker, accessible à l'utilisateur `jenkins`**

```bash
sudo apt update && sudo apt install -y docker.io
sudo service docker start
sudo usermod -aG docker jenkins
sudo usermod -aG docker $USER
sudo service jenkins restart
```

**2. Registre Docker privé avec authentification** (`localhost:5000`, utilisateur `devops`)

```bash
mkdir -p ~/registry/auth ~/registry/data
docker run --rm --entrypoint htpasswd httpd:2 -Bbn devops devops123 > ~/registry/auth/htpasswd
docker run -d --name registry --restart=always -p 5000:5000 \
  -v ~/registry/auth:/auth -v ~/registry/data:/var/lib/registry \
  -e REGISTRY_AUTH=htpasswd \
  -e REGISTRY_AUTH_HTPASSWD_REALM="Registry Realm" \
  -e REGISTRY_AUTH_HTPASSWD_PATH=/auth/htpasswd \
  registry:2
```

**3. Credentials Jenkins**

*Administrer Jenkins → Credentials → System → Global credentials → Add Credentials* :
- Kind : `Username with password`
- Username : `devops` / Password : `devops123`
- ID : `docker-registry-creds`

## Accès à l'application

- API : http://localhost:8089/projet/all (port 8089, car Jenkins utilise déjà 8080)
- Images publiées dans le registre : `curl -u devops:devops123 http://localhost:5000/v2/_catalog`

## Structure

```
├── src/
├── pom.xml
├── Dockerfile
├── Jenkinsfile
└── README.md
```
