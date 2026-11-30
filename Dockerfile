FROM eclipse-temurin:17-jre

WORKDIR /app

# Jar produit par l'étape « Build & Test Maven » (mvn clean package)
COPY target/*.jar app.jar

EXPOSE 8080

ENTRYPOINT ["java", "-jar", "app.jar"]
