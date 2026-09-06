FROM alpine:3.20
RUN apk add --no-cache lftp
COPY entrypoint.sh /entrypoint.sh
ENTRYPOINT ["sh", "/entrypoint.sh"]
