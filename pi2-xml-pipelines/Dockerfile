# syntax=docker/dockerfile:1
# Builds dist/browser, dist/node and dist/types, without a local toolchain; the `assets` target exports
# the compiled Schematron rule sets and stylesheets alone, back into src/.
# Build context: this folder. xml-core comes in as two more build contexts: `xml-core`, its package and
# tools, and `xml-core-types`, the type declarations of its dist, already built (`npm install` builds it;
# xml-core's own .dockerignore leaves its dist out of the first). The bundles import xml-core at run
# time; only its type declarations are read here, and the `assets` target does not read them.
# build-tools/docker-dist.sh wraps:
#   docker build --build-context xml-core=../submodules/xml-core \
#       --build-context xml-core-types=../submodules/xml-core/dist/types \
#       --target dist-browser|dist-node|dist-all --output type=local,dest=dist .
#   docker build --build-context xml-core=../submodules/xml-core --target assets --output type=local,dest=. .
#
# Layers go from least to most often changed, and each one copies only what its step reads. The
# Schematron and stylesheet compilations, the type declarations and the two bundles are separate
# stages, run in parallel and cached on their own.

FROM node:24-alpine AS deps
WORKDIR /app/pi2-xml-pipelines
# xml-core's package, runtime dependencies and tools first: npm ci links the xml-core command, which
# resolves its dependencies from xml-core's own node_modules. Without the install scripts: they
# initialize the submodule and build xml-core's dist, already done outside the image.
COPY --from=xml-core package.json package-lock.json /app/submodules/xml-core/
RUN --mount=type=cache,target=/root/.npm npm --prefix /app/submodules/xml-core ci --omit=dev --ignore-scripts --no-audit --no-fund --prefer-offline
COPY --from=xml-core build-tools/ /app/submodules/xml-core/build-tools/
COPY --from=xml-core types/ /app/submodules/xml-core/types/
COPY package.json package-lock.json ./
RUN --mount=type=cache,target=/root/.npm npm ci --ignore-scripts --no-audit --no-fund --prefer-offline

# The Schematron rule sets and the stylesheets compile in parallel, each stage on its own files only.
FROM deps AS schematrons
COPY --parents src/**/*.sch ./
RUN npx xml-core compile-schematrons

FROM deps AS stylesheets
COPY --parents src/**/*.xsl ./
RUN npx xml-core compile-stylesheets

# The compiled files alone, so that exporting them leaves the sources untouched.
FROM scratch AS assets
COPY --from=schematrons --parents /app/pi2-xml-pipelines/./src/**/*.sch.xsl /
COPY --from=schematrons --parents /app/pi2-xml-pipelines/./src/**/*.sef.json /
COPY --from=schematrons --parents /app/pi2-xml-pipelines/./src/**/*.rules.json /
COPY --from=stylesheets --parents /app/pi2-xml-pipelines/./src/**/*.sef.json /

FROM deps AS sources
COPY --from=xml-core-types . /app/submodules/xml-core/dist/types/
COPY tsconfig.json ./
COPY src/ src/
COPY --from=schematrons /app/pi2-xml-pipelines/src/ src/
COPY --from=stylesheets /app/pi2-xml-pipelines/src/ src/

FROM sources AS types
COPY tsconfig.types.json ./
RUN npm run build:types

FROM sources AS bundle-browser
COPY webpack.browser.cjs ./
RUN npm run build:_browser

FROM sources AS bundle-node
COPY webpack.node.cjs ./
RUN npm run build:_node

FROM scratch AS dist-browser
COPY --from=bundle-browser /app/pi2-xml-pipelines/dist/browser /browser
COPY --from=types /app/pi2-xml-pipelines/dist/types /types

FROM scratch AS dist-node
COPY --from=bundle-node /app/pi2-xml-pipelines/dist/node /node
COPY --from=types /app/pi2-xml-pipelines/dist/types /types

FROM scratch AS dist-all
COPY --from=bundle-browser /app/pi2-xml-pipelines/dist/browser /browser
COPY --from=bundle-node /app/pi2-xml-pipelines/dist/node /node
COPY --from=types /app/pi2-xml-pipelines/dist/types /types
