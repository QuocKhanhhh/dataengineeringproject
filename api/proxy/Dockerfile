FROM nginxinc/nginx-unprivileged:1.27-alpine

USER root

RUN mkdir -p /vol/static \
    && chmod 755 /vol/static \
    && chown nginx:nginx /vol/static

USER nginx

COPY ./default.conf /etc/nginx/conf.d/default.conf
COPY ./uwsgi_params /etc/nginx/uwsgi_params

HEALTHCHECK --interval=30s --timeout=5s --retries=3 \
    CMD wget -qO- http://localhost:5000/ || exit 1