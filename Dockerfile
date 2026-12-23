FROM buildpack-deps:bookworm AS autotools
WORKDIR /src/ghostpdl
COPY ghostpdl/ ./
RUN NOCONFIGURE=1 sh ./autogen.sh

FROM emscripten/emsdk:4.0.13 AS sdk
WORKDIR /src

FROM sdk AS optimize
COPY optimize_with_binaryen.sh ./
COPY dist/gs.wasm dist/
RUN bash optimize_with_binaryen.sh

FROM scratch AS optimized
COPY --from=optimize /src/dist/gs.binaryen.wasm /

FROM sdk AS build
COPY --from=autotools /src/ghostpdl ./ghostpdl
COPY compile.sh ./
RUN bash compile.sh

FROM scratch AS artifacts
COPY --from=build /src/dist/ /
