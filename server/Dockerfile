FROM docker.io/library/dart:stable AS build
WORKDIR /app
COPY pubspec.yaml pubspec.lock ./
RUN dart pub get
COPY bin ./bin
COPY lib ./lib
RUN dart compile exe bin/server.dart -o /app/server

FROM docker.io/library/debian:stable-slim
RUN apt-get update && apt-get install -y --no-install-recommends libsqlite3-0 sqlite3 ca-certificates \
    && ln -s "$(find /usr/lib -name 'libsqlite3.so.0' | head -n1)" /usr/lib/libsqlite3.so \
    && rm -rf /var/lib/apt/lists/* \
    && useradd --system --uid 10001 --home /data app && mkdir /data && chown app /data
COPY --from=build /app/server /usr/local/bin/server
COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
ENV PORT=8080 HOST=0.0.0.0 DB_PATH=/data/portulingo.db
VOLUME /data
EXPOSE 8080
# Starts as root only to chown /data; the server itself runs as "app".
ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]
CMD ["/usr/local/bin/server"]
