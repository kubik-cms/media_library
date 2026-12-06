FROM ruby:latest

# System libraries for the gem (vips, image tooling) and PostgreSQL client.
RUN apt-get update \
  && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    build-essential \
    git \
    curl \
    vim \
    rsync \
    libpq-dev \
    imagemagick \
    libmagickcore-dev \
    libmagickwand-dev \
    postgresql-client \
    ca-certificates \
    libvips \
    libvips-dev \
    libvips-tools \
    libwebp-dev \
    libavif-dev \
    libheif-dev \
  && rm -rf /var/lib/apt/lists/*

RUN gem install bundler

ENV BUNDLE_PATH=/usr/local/bundle
WORKDIR /kubik_media_library

# Gemspec uses git ls-files; mounted workspaces may be owned by another UID.
RUN git config --global --add safe.directory /kubik_media_library