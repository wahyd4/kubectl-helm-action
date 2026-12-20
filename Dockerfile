FROM alpine:3.23@sha256:469c9ea410b9215eaee7976ba6c0639039b444be8e5d638f7abbada189971eb2

ARG TARGETARCH
RUN apk add --no-cache bash ca-certificates curl gettext git jq openssh \
    && case "$TARGETARCH" in \
        amd64) \
            helm_sha=0403a88ae20913d11b10a2467b50087721fea7581736da6b9d3992f5357fe54b; \
            kubectl_sha=8f92535a14b567adbda5b48f8192105ad42f53027d9b5f9edb869451809917e6 ;; \
        arm64) \
            helm_sha=8cf8f66ecbc252ac8f7f06cca68aba88508ddfde3a6a34feb1678ad1694b4f88; \
            kubectl_sha=5b00a68918f73c03b370264504ba5d378b39493d3267130b69f29cab0e019569 ;; \
        *) echo "Unsupported runner architecture: $TARGETARCH" >&2; exit 1 ;; \
    esac \
    && helm_version=v4.3.1 kubectl_version=v1.35.12 \
    && curl -fsSL --retry 3 "https://get.helm.sh/helm-$helm_version-linux-$TARGETARCH.tar.gz" -o /tmp/helm.tar.gz \
    && curl -fsSL --retry 3 "https://dl.k8s.io/release/$kubectl_version/bin/linux/$TARGETARCH/kubectl" -o /tmp/kubectl \
    && printf '%s  %s\n' "$helm_sha" /tmp/helm.tar.gz "$kubectl_sha" /tmp/kubectl | sha256sum -c - \
    && tar -xzf /tmp/helm.tar.gz -C /tmp "linux-$TARGETARCH/helm" \
    && install -m 0755 "/tmp/linux-$TARGETARCH/helm" /usr/local/bin/helm \
    && install -m 0755 /tmp/kubectl /usr/local/bin/kubectl \
    && rm -rf /tmp/helm.tar.gz /tmp/kubectl "/tmp/linux-$TARGETARCH" \
    && helm version --short \
    && kubectl version --client

WORKDIR /app
COPY run.sh .
ENTRYPOINT ["/app/run.sh"]
