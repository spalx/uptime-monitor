FROM busybox:1.37.0-musl AS busybox

FROM twinproduction/gatus:v5.38.0
COPY --from=busybox /bin/busybox /busybox
