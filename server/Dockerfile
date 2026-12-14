# بناء السيرفر من جذر المشروع:
#   docker build -f server/Dockerfile -t qaada-server .
FROM dart:stable AS build
WORKDIR /app
COPY packages/qaada_core /app/packages/qaada_core
COPY server /app/server
WORKDIR /app/server
RUN dart pub get
RUN dart compile exe bin/server.dart -o /app/qaada_server

FROM debian:bookworm-slim
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates \
    && rm -rf /var/lib/apt/lists/*
COPY --from=build /app/qaada_server /usr/local/bin/qaada_server
# مجلد بيانات قابل للكتابة للمستخدم nobody: بلا هذا، الحفظ على
# الملف كان يفشل بصمت لأن مجلد العمل / ما يتكتبش فيه.
RUN mkdir -p /app/data && chown nobody:nogroup /app/data
WORKDIR /app
ENV HOST=0.0.0.0
ENV PORT=8080
ENV QAADA_STATE_FILE=/app/data/loup_rooms.json
EXPOSE 8080
USER nobody
CMD ["qaada_server"]
