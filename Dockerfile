# syntax=docker/dockerfile:1.21

FROM alpine:3.23.8

RUN apk add --no-cache 'abiword' 'abiword-plugin-openxml' 'busybox-extras'

ENV HOME=/tmp

COPY --chmod=755 convert.sh /www/cgi-bin/convert

EXPOSE 8080

CMD [ "httpd", "-f", "-p", "8080", "-h", "/www" ]
