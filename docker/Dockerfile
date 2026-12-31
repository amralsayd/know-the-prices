# Flutter 3.44.0 / Dart 3.12.0 / JDK 21, pinned by digest at build time via docker-compose.yml
ARG BASE_IMAGE
FROM ${BASE_IMAGE}
USER root
# Baked in, otherwise every throwaway build container downloads them again.
RUN yes | sdkmanager "ndk;28.2.13676358" "platforms;android-35" "cmake;3.22.1" >/dev/null
# Run as the host user so generated files are not root-owned.
ARG HOST_UID=1000
RUN if ! getent passwd "${HOST_UID}" >/dev/null; then useradd -m -u "${HOST_UID}" builder; fi \
 && H="$(getent passwd "${HOST_UID}" | cut -d: -f6)" \
 && mkdir -p /cache/pub /cache/gradle "$H" \
 && chown -R "${HOST_UID}" /cache "$H" "${ANDROID_HOME}" "$(dirname "$(dirname "$(readlink -f "$(command -v flutter)")")")"
ENV PUB_CACHE=/cache/pub GRADLE_USER_HOME=/cache/gradle
USER ${HOST_UID}
WORKDIR /app
