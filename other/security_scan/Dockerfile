FROM ghcr.io/dbca-wa/docker-apps-dev:ubuntu2604_base_latest as builder_base_ubuntu2604
MAINTAINER asi@dbca.wa.gov.au
ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=Australia/Perth

RUN apt-get clean
RUN apt-get update
RUN apt-get upgrade -y
RUN apt-get install --no-install-recommends -y curl wget git gcc binutils skopeo libproj-dev tzdata 
RUN apt-get install --no-install-recommends -y bzip2 unzip python3 ca-certificates vim gnumeric

RUN groupadd -g 5000 oim 
RUN useradd -g 5000 -u 5000 oim -s /bin/bash -d /app

RUN mkdir /app 
COPY assets /app/assets
COPY scan_image.sh /app/
RUN chmod 755 /app/scan_image.sh
RUN chown -R oim:oim /app 

RUN wget -qO- https://get.anchore.io/syft | sh -s -- -b /usr/local/bin
RUN wget -qO- https://raw.githubusercontent.com/anchore/grype/main/install.sh | sh -s -- -b /usr/local/bin
RUN curl -o /usr/local/bin/umoci -fsSL  https://github.com/opencontainers/umoci/releases/download/v0.6.0/umoci.linux.amd64
RUN chmod 755 /usr/local/bin/umoci 

RUN export CRANE_VERSION=$(curl -s https://api.github.com/repos/google/go-containerregistry/releases/latest | grep '"tag_name"' | cut -d'"' -f4) ; curl -sL "https://github.com/google/go-containerregistry/releases/download/${CRANE_VERSION}/go-containerregistry_Linux_x86_64.tar.gz" | tar -xz crane ; mv crane /usr/local/bin/ ; crane version

RUN cd /tmp/ ; export GITLEAKS_VERSION=$(curl -s "https://api.github.com/repos/gitleaks/gitleaks/releases/latest" | grep -Po '"tag_name": "v\K[0-9.]+') ; wget -qO gitleaks.tar.gz "https://github.com/gitleaks/gitleaks/releases/latest/download/gitleaks_${GITLEAKS_VERSION}_linux_x64.tar.gz" ; tar xf gitleaks.tar.gz -C /usr/local/bin gitleaks ; rm gitleaks.tar.gz ; gitleaks version

USER oim
