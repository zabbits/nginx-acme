ARG BASE=nginx:mainline

FROM ${BASE} AS builder
USER root

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      curl gnupg2 ca-certificates lsb-release debian-archive-keyring \
 && rm -rf /var/lib/apt/lists/*

RUN curl https://nginx.org/keys/nginx_signing.key | gpg --dearmor \
    | tee /usr/share/keyrings/nginx-archive-keyring.gpg >/dev/null

RUN echo "deb [signed-by=/usr/share/keyrings/nginx-archive-keyring.gpg] \
https://nginx.org/packages/mainline/debian $(lsb_release -cs) nginx" \
    > /etc/apt/sources.list.d/nginx.list

RUN printf "Package: *\nPin: origin nginx.org\nPin: release o=nginx\nPin-Priority: 900\n" \
  > /etc/apt/preferences.d/99nginx

RUN apt-get update \
 && apt-get install -y --no-install-recommends nginx-module-acme \
 && rm -rf /var/lib/apt/lists/* \
 && mod_path="$(nginx -V 2>&1 | sed -n 's/.*--modules-path=\([^ ]*\).*/\1/p')" \
 && mkdir -p /out \
 && cp -v "${mod_path}/ngx_http_acme_module.so" /out/

FROM ${BASE}
USER root

RUN mkdir -p /etc/nginx/modules
COPY --from=builder /out/ngx_http_acme_module.so /etc/nginx/modules/ngx_http_acme_module.so
RUN sed -i '1iload_module modules/ngx_http_acme_module.so;\n' /etc/nginx/nginx.conf
