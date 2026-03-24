FROM ubuntu:22.04

ENV DEBIAN_FRONTEND=noninteractive

# Build dependencies + jq for GitHub API JSON parsing
RUN apt-get update && apt-get install -y --no-install-recommends \
        binutils gcc zlib1g-dev libstdc++-11-dev ca-certificates curl jq \
    && rm -rf /var/lib/apt/lists/*

# Binaryen – latest release at image build time
RUN BINARYEN_VERSION=$(curl -fsSL \
        "https://api.github.com/repos/WebAssembly/binaryen/releases/latest" \
        | jq -r '.tag_name') \
    && echo "Installing Binaryen ${BINARYEN_VERSION}" \
    && curl -fL \
        "https://github.com/WebAssembly/binaryen/releases/download/${BINARYEN_VERSION}/binaryen-${BINARYEN_VERSION}-x86_64-linux.tar.gz" \
        -o /tmp/binaryen.tar.gz \
    && tar -xzf /tmp/binaryen.tar.gz -C /usr/local --strip-components=1 \
    && rm /tmp/binaryen.tar.gz

# GraalVM JDK 25 EA – latest build at image build time
# Fetches the asset download URL directly to avoid filename construction issues.
RUN GRAALVM_URL=$(curl -fsSL \
        "https://api.github.com/repos/graalvm/oracle-graalvm-ea-builds/releases?per_page=100" \
        | jq -r '[.[] | select(.tag_name | startswith("jdk-25"))][0].assets[] | select(.name | test("linux-x64_bin\\.tar\\.gz$")) | .browser_download_url') \
    && echo "Installing GraalVM from ${GRAALVM_URL}" \
    && curl -fL "${GRAALVM_URL}" -o /tmp/graalvm.tar.gz \
    && mkdir -p /opt/graalvm \
    && tar -xzf /tmp/graalvm.tar.gz -C /opt/graalvm --strip-components=1 \
    && rm /tmp/graalvm.tar.gz \
    && /opt/graalvm/bin/java -version

ENV JAVA_HOME=/opt/graalvm
ENV PATH=$JAVA_HOME/bin:$PATH

WORKDIR /work

COPY compile-wasm.sh /usr/local/bin/compile-wasm
RUN chmod +x /usr/local/bin/compile-wasm

EXPOSE 8000
ENTRYPOINT ["/usr/local/bin/compile-wasm"]
