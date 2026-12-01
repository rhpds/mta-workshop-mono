# Spring Pet Clinic on UBI — clones upstream during build (no local .build/ needed).
# Output image: ${QUAY_HOST}/mta/spring-petclinic:<tag>

FROM registry.access.redhat.com/ubi9/openjdk-21:latest AS build
USER root
RUN microdnf install -y gzip tar git && microdnf clean all
USER 185
WORKDIR /home/default/app
RUN git clone --depth 1 https://github.com/spring-projects/spring-petclinic.git .
RUN ./mvnw -B -q package -DskipTests && cp target/spring-petclinic-*.jar target/app.jar

FROM registry.access.redhat.com/ubi9/openjdk-21-runtime:latest
COPY --from=build /home/default/app/target/app.jar /deployments/app.jar
EXPOSE 8080
CMD ["java", "-jar", "/deployments/app.jar"]
