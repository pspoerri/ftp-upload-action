FROM alpine:3.24
RUN apk add --no-cache lftp
COPY entrypoint.sh /entrypoint.sh
ENTRYPOINT ["sh", "/entrypoint.sh"]
