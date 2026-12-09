# WebOps 서버 이미지: Spring Boot(Java 17) + 검사 실행기(Node.js + Playwright Chromium + Lighthouse)
# 만들기: docker compose -f deploy/docker-compose.yml up -d --build   (자세한 건 deploy/README.md)
# x86(amd64)·ARM(arm64, Oracle Ampere) 모두 됨

# ---------- 1단계: 서버 jar 만들기 ----------
FROM maven:3.9-eclipse-temurin-17 AS build
WORKDIR /src/server
COPY server/pom.xml ./
RUN mvn -q -B dependency:go-offline
COPY server/src ./src
RUN mvn -q -B -DskipTests package && cp target/webops-server-*.jar /src/webops.jar

# ---------- 2단계: 실행 이미지 ----------
# 실행기의 playwright 버전(runner/package-lock.json)과 같은 태그여야 브라우저가 맞음
FROM mcr.microsoft.com/playwright:v1.65.1-noble

# Java 17 실행 환경 + 한글 글꼴(검사한 사이트의 위치 캡처에 한글이 네모로 나오지 않게)
RUN apt-get update \
 && apt-get install -y --no-install-recommends openjdk-17-jre-headless fonts-noto-cjk \
 && rm -rf /var/lib/apt/lists/*

ENV PLAYWRIGHT_BROWSERS_PATH=/ms-playwright \
    PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1 \
    SPRING_PROFILES_ACTIVE=public \
    JAVA_TOOL_OPTIONS="-Xmx1g -XX:+UseSerialGC"

WORKDIR /app/runner
COPY runner/package.json runner/package-lock.json ./
RUN npm ci --omit=dev --no-audit --no-fund
COPY runner/src ./src

WORKDIR /app/server
COPY --from=build /src/webops.jar ./webops.jar

# 검사 기록 DB(/app/data)와 결과·캡처·PDF(/app/runner/output)는 볼륨에 둠
RUN mkdir -p /app/data /app/runner/output && chown -R pwuser:pwuser /app
USER pwuser

EXPOSE 8080
CMD ["java", "-jar", "webops.jar"]
