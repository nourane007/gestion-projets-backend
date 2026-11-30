pipeline {
    agent any

    tools {
        jdk 'JAVA_HOME'
        maven 'M2_HOME'
    }

    environment {
        // Registre Docker privé (registry:2 avec authentification, lancé sur la machine Jenkins)
        REGISTRY = 'localhost:5000'
    }

    stages {

        stage('Checkout') {
            steps {
                git branch: 'main', url: 'https://github.com/nourane007/gestion-projets-backend.git'
            }
        }

        stage('Build & Test Maven') {
            steps {
                // Compilation, exécution des tests unitaires et création du jar dans target/
                sh 'mvn clean package'
            }
        }

        stage('Docker Build') {
            steps {
                sh 'docker build -t backend-app:latest .'
            }
        }

        stage('Docker Push') {
            steps {
                // Authentification avec les Credentials Jenkins « docker-registry-creds » (Username with password)
                withCredentials([usernamePassword(credentialsId: 'docker-registry-creds',
                                                  usernameVariable: 'REGISTRY_USER',
                                                  passwordVariable: 'REGISTRY_PASSWORD')]) {
                    sh '''
                        echo "$REGISTRY_PASSWORD" | docker login "$REGISTRY" -u "$REGISTRY_USER" --password-stdin
                        docker tag backend-app:latest "$REGISTRY/backend-app:latest"
                        docker push "$REGISTRY/backend-app:latest"
                    '''
                }
            }
        }

        stage('Déploiement MySQL') {
            steps {
                sh '''
                    # Réseau Docker commun : le backend joint MySQL par le nom « mysql »
                    docker network inspect devops-net >/dev/null 2>&1 || docker network create devops-net

                    # Lancement du conteneur mysql (ou redémarrage s'il existe déjà)
                    if [ -z "$(docker ps -aq -f 'name=^mysql$')" ]; then
                        docker run -d --name mysql --network devops-net \
                            -e MYSQL_ROOT_PASSWORD=root \
                            -e MYSQL_DATABASE=test_db \
                            -v mysql-data:/var/lib/mysql \
                            mysql:8.4
                    else
                        docker start mysql
                    fi

                    echo "Attente du démarrage de MySQL..."
                    timeout 180 sh -c 'until docker exec mysql mysqladmin ping -h 127.0.0.1 --silent 2>/dev/null; do sleep 3; done'
                    echo "MySQL est prêt."
                '''
            }
        }

        stage('Déploiement backend-app') {
            steps {
                withCredentials([usernamePassword(credentialsId: 'docker-registry-creds',
                                                  usernameVariable: 'REGISTRY_USER',
                                                  passwordVariable: 'REGISTRY_PASSWORD')]) {
                    sh '''
                        # 1. Arrêt et suppression de l'ancien conteneur backend-app s'il existe
                        if [ -n "$(docker ps -aq -f 'name=^backend-app$')" ]; then
                            docker stop backend-app
                            docker rm backend-app
                        fi

                        # 2. Récupération de l'image publiée dans le registre privé
                        echo "$REGISTRY_PASSWORD" | docker login "$REGISTRY" -u "$REGISTRY_USER" --password-stdin
                        docker pull "$REGISTRY/backend-app:latest"

                        # 3. Lancement du nouveau conteneur (port 8089 sur la machine, car Jenkins occupe déjà 8080)
                        docker run -d --name backend-app --network devops-net -p 8089:8080 \
                            -e SPRING_DATASOURCE_URL="jdbc:mysql://mysql:3306/test_db?createDatabaseIfNotExist=true&allowPublicKeyRetrieval=true&useSSL=false" \
                            -e SPRING_DATASOURCE_USERNAME=root \
                            -e SPRING_DATASOURCE_PASSWORD=root \
                            "$REGISTRY/backend-app:latest"
                    '''
                }
            }
        }

        stage('Vérification') {
            steps {
                sh '''
                    echo "Attente du démarrage du backend..."
                    if ! timeout 180 sh -c 'until docker logs backend-app 2>&1 | grep -q "Started BackendApplication"; do sleep 5; done'; then
                        docker ps -a
                        docker logs backend-app
                        echo "ERREUR : le backend n'a pas démarré."
                        exit 1
                    fi

                    docker ps
                    docker logs backend-app
                '''
            }
        }
    }

    post {
        always {
            sh 'docker logout "$REGISTRY" || true'
        }
        success {
            echo 'Pipeline CD terminé : mysql et backend-app sont déployés.'
        }
        failure {
            echo 'Échec du pipeline : consulter la Console Output.'
        }
    }
}
