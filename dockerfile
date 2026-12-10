FROM eclipse-temurin:21-jdk

WORKDIR /workspace

# Copy Maven wrapper / pom first to improve layer caching a bit
COPY app/pom.xml app/pom.xml

# Copy sources
COPY app/src app/src

# Build (includes tests). If you want faster container builds, candidates can later switch to -DskipTests.
RUN cd app && ./mvnw -q test package || (mvn -q test package)

# Run the fat jar
WORKDIR /app
RUN cp /workspace/app/target/*.jar /app/app.jar

EXPOSE 8080
ENTRYPOINT ["java","-jar","/app/app.jar"]
