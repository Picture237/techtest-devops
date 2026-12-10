# syntax=docker/dockerfile:1

# ---------- Build stage: package the executable jar with the Maven wrapper ----------
FROM eclipse-temurin:21-jdk AS build
WORKDIR /workspace/app

# The original file copied only pom.xml and src, so ./mvnw did not exist in the
# image and the fallback `mvn` is not installed either: the build always failed.
COPY app/mvnw app/pom.xml ./
COPY app/.mvn .mvn
COPY app/src src

# Unit tests already ran in the CI "build-test" job on the same commit, so they
# are skipped here. The cache mount keeps ~/.m2 between local builds.
RUN --mount=type=cache,target=/root/.m2 \
    sh ./mvnw -B -ntp package -DskipTests \
 && cp target/hello-*.jar /workspace/app.jar

# ---------- Runtime stage: JRE only, non-root ----------
FROM eclipse-temurin:21-jre

RUN groupadd --system --gid 10001 app \
 && useradd --system --uid 10001 --gid app --no-create-home --shell /usr/sbin/nologin app

WORKDIR /app
# Owned by root and only readable by the app user: the process cannot modify its own binary.
COPY --from=build /workspace/app.jar /app/app.jar

# Commit the image was built from, read by Spring and exposed on /actuator/info.
ARG GIT_COMMIT=unknown
ENV GIT_COMMIT=${GIT_COMMIT}

USER app
EXPOSE 8080
ENTRYPOINT ["java", "-XX:MaxRAMPercentage=75.0", "-jar", "/app/app.jar"]
