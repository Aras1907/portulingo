FROM dart:stable AS build
WORKDIR /app
COPY pubspec.yaml pubspec.lock ./
RUN dart pub get
COPY bin ./bin
COPY lib ./lib
RUN dart compile exe bin/server.dart -o /app/server

FROM debian:stable-slim
RUN apt-get update && apt-get install -y --no-install-recommends libsqlite3-0 ca-certificates \
    && rm -rf /var/lib/apt/lists/* \
    && useradd --system --uid 10001 --home /data app && mkdir /data && chown app /data
COPY --from=build /app/server /usr/local/bin/server
USER app
ENV PORT=8080 HOST=0.0.0.0 DB_PATH=/data/portulingo.db
VOLUME /data
EXPOSE 8080
CMD ["/usr/local/bin/server"]
