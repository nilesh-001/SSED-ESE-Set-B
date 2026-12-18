FROM maven:3.9-eclipse-temurin-17 AS build
WORKDIR /api
COPY pom.xml .
COPY maven-settings.xml /tmp/maven-settings.xml
COPY src src
RUN --mount=type=cache,target=/root/.m2 mvn -s /tmp/maven-settings.xml -B -ntp package

FROM eclipse-temurin:17-jre-jammy
WORKDIR /app
COPY --from=build /api/target/food-api-1.0.0.jar app.jar
USER 10001
EXPOSE 8080
ENTRYPOINT ["java","-XX:MaxRAMPercentage=60","-jar","app.jar"]
