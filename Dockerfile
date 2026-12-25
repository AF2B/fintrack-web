# The site is built before the image, by "make image": the design system is a
# private repository, and its credential must never get near a layer.
FROM nginxinc/nginx-unprivileged:1.31.7-alpine-slim@sha256:a8cb0f33d51fa107c96fd2bd3a71aaf564ec131e9d2bdf8700944f0ed8b170d7

# The settings are written to /tmp, so that the rest of the disk can be read only.
ENV NGINX_ENTRYPOINT_LOCAL_RESOLVERS=1 \
    NGINX_ENVSUBST_OUTPUT_DIR=/tmp \
    GATEWAY_ADDRESS=gateway:8080

COPY nginx/nginx.conf /etc/nginx/nginx.conf
COPY nginx/site.conf.template /etc/nginx/templates/site.conf.template
COPY dist /usr/share/nginx/html

EXPOSE 8080
